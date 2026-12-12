/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import "DELayerListLayerRowView.h"

#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYTextField.h>
#import <DebugCore/DebugCore.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DELoopCountView.h>
#import <EditorLib/DEPerformanceGaugeView.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>
#import <RendererBase/DRShapePaths.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DERightClickGestureRecognizer.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>
#import <diamond/utils/math.h>

#import "DEFlattenedLayerHierarchyModel.h"

NSString *const kDELayerRowFocusTitleContext = @"title";
static const CGFloat kMaxIconSize = 18.0f;

@implementation DELayerListLayerRowView

- (BOOL)isEmphasized
{
  return (self.delegate.currentFocus.responder == DEEditorResponderLayers);
}

- (NSBackgroundStyle)interiorBackgroundStyle
{
  if (self.isEmphasized && self.isSelected) {
    return NSBackgroundStyleEmphasized;
  } else {
    return NSBackgroundStyleNormal;
  }
}

- (void)drawSelectionInRect:(NSRect)dirtyRect
{
  if (!self.isEmphasized && self.isSelected) {
    CGPathRef roundedCornersPath = DEBezierPathForRoundedCornersInRectForRowSelectionState(
      CGRectMake(dirtyRect.origin.x + 4, dirtyRect.origin.y, dirtyRect.size.width - 8.0, dirtyRect.size.height),
      self.isPreviousRowSelected,
      self.isNextRowSelected,
      4.0);
    CGContextRef ctx = [NSGraphicsContext currentContext].CGContext;
    CGContextAddPath(ctx, roundedCornersPath);
    [[NSColor fbeSidebarShadowSelectionColor] setFill];
    CGContextFillPath(ctx);
    CGPathRelease(roundedCornersPath);
  } else {
    [super drawSelectionInRect:dirtyRect];
  }
}

@end

/*

 // These rows will have a series of components based on certain layer props
 Preview | [Masked] | Layer Title | Lock | [Eye] | Touch Menu

 */
@interface DELayerListLayerView () <NSTextFieldDelegate>
@end

@implementation DELayerListLayerView {
  DYImageView *_layerIconImageView;
  DYNode *_layerIconImageNode;

  NSImage *_iconImage;
  NSImage *_invertedIconImage;

  // Visible if this layer is masking other layers
  NSImageView *_maskIndicator;
  NSImageView *_maskIndicatorBackground;

  // Visible if this layer is being masked
  DYImageView *_maskedIndicator;
  DYNode *_maskedIndicatorNode;

  // The title of the layer
  DYTextField *_titleField;

  // Auxiliary info views
  DELoopCountView *_loopCountView;
  DYNode *_loopCountViewNode;
  DEPerformanceGaugeView *_performanceGaugeView;
  DYNode *_performanceGaugeViewNode;

  // An optional field to display the identifier if the option is enabled.
  DYLabel *_debugField;
  DYNode *_debugFieldNode;

  // Buttons to toggle locked/enabled status of the layer
  DYImageButton *_lockButton;
  DYNode *_lockButtonNode;
  DYImageButton *_eyeButton;
  DYNode *_eyeButtonNode;

  // The button to trigger the touch/interaction menu
  DYImageButton *_touchMenuButton;
  DYNode *_touchMenuButtonNode;

  // The patch (associated with the flattened layer or component) that will be displayed.
  DEPatchInstance *_patch;

  DYContainer *_root;
  DYContainerView *_layerInteractionToolbar;

  BOOL _hideInteractionToolbarForDragAndDrop;

  BOOL _selected;
  BOOL _beingDragged;

  DELayerListNextEditAction _nextEditAction;
}

@synthesize selected = _selected;
@synthesize beingDragged = _beingDragged;

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  _nextEditAction = DELayerListNextEditActionStop;

  // Set up our layout
  auto *const containerView = [DYView new];
  _root = [DYContainer newWithView:containerView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.horizontalSpacing = [DYSpacing Fixed:2];
  _root.paddings = [DYEdgeInsets Left:4];
  [self addSubview:containerView];

  _maskedIndicator = [[DYImageView alloc] initWithFrame:CGRectZero];
  _maskedIndicator.image = [self.class bundleImageNamed:@"LayerMaskToIcon"];
  _maskedIndicatorNode = [DYNode newWithView:_maskedIndicator];
  _maskedIndicatorNode.enable = NO;
  [_root addChild:_maskedIndicatorNode];

  {
    // Layer icon
    _layerIconImageView = [[DYImageView alloc] initWithFrame:CGRectZero];
    _layerIconImageView.imageScaling = NSImageScaleProportionallyDown;
    _layerIconImageNode = [DYNode newWithView:_layerIconImageView];
    [_root addChild:_layerIconImageNode];

    // We overlay these on-top of the layer icon, so they are not part of layout.
    _maskIndicatorBackground = [[NSImageView alloc] initWithFrame:CGRectZero];
    _maskIndicatorBackground.hidden = YES;
    _maskIndicatorBackground.image = [self.class bundleImageNamed:@"LayerIsMaskOnlyBackgroundLayer"];
    [_layerIconImageView addSubview:_maskIndicatorBackground];

    _maskIndicator = [[NSImageView alloc] initWithFrame:CGRectZero];
    _maskIndicator.hidden = YES;
    _maskIndicator.image = [self.class bundleImageNamed:@"LayerIsMaskOnly"];
    [_layerIconImageView addSubview:_maskIndicator];
  }

  // Debug info
  _debugField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _debugFieldNode = [DYNode newWithView:_debugField];
  _debugFieldNode.enable = NO;
  [_root addChild:_debugFieldNode];

  // Title
  _titleField = [DYTextField new];
  _titleField.font = [NSFont fbeLayerTitleFont];
  _titleField.delegate = self;
  _titleField.drawsBackground = NO;
  _titleField.bordered = NO;
  _titleField.editable = NO;
  _titleField.selectable = YES;
  _titleField.allowsEditingTextAttributes = NO;
  _titleField.allowsDefaultTighteningForTruncation = NO;
  _titleField.lineBreakMode = NSLineBreakByTruncatingTail;
  auto *const titleFieldNode = [DYNode newWithView:_titleField];
  titleFieldNode.size = [DYSize W:[DYDimension Grow] H:[DYDimension Fixed:16.]];
  [_root addChild:titleFieldNode];

  {
    // Set of interactions are together in a container.
    _layerInteractionToolbar = [DYContainerView new];
    _layerInteractionToolbar.root.direction = DYContainerDirectionHorizontal;
    _layerInteractionToolbar.root.alignment = DYAlignmentCenter;
    _layerInteractionToolbar.root.horizontalSpacing = [DYSpacing Fixed:4];
    [_root addChild:_layerInteractionToolbar.root];

    // Touch menu button
    _touchMenuButton = [DYImageButton buttonWithImage:[self.class bundleImageNamed:@"touch"]
                                               target:self
                                               action:@selector(_touchButtonClicked:)];
    [_touchMenuButton.image setTemplate:NO];
    _touchMenuButton.bordered = NO;
    _touchMenuButton.imagePosition = NSImageOnly;
    _touchMenuButtonNode = [DYNode newWithView:_touchMenuButton];
    [_layerInteractionToolbar.root addChild:_touchMenuButtonNode];

    // Lock button
    _lockButton = [DYImageButton buttonWithImage:[self.class bundleImageNamed:@"unlock"]
                                          target:self
                                          action:@selector(_toggleLocked:)];
    [_lockButton.image setTemplate:NO];
    _lockButton.alternateImage = [self.class bundleImageNamed:@"lock"];
    [_lockButton.alternateImage setTemplate:NO];
    _lockButton.bordered = NO;
    _lockButton.imagePosition = NSImageOnly;
    [_lockButton setButtonType:NSButtonTypeToggle];
    _lockButtonNode = [DYNode newWithView:_lockButton];
    [_layerInteractionToolbar.root addChild:_lockButtonNode];

    // Enable button
    _eyeButton = [DYImageButton buttonWithImage:[self.class bundleImageNamed:@"eyeOn"]
                                         target:self
                                         action:@selector(_toggleEnabled:)];
    [_eyeButton.image setTemplate:NO];
    _eyeButton.alternateImage = [self.class bundleImageNamed:@"eyeOff"];
    [_eyeButton.alternateImage setTemplate:NO];
    _eyeButton.bordered = NO;
    _eyeButton.imagePosition = NSImageOnly;
    _eyeButton.contentTintColor = [NSColor deUIBlack85];
    [_eyeButton setButtonType:NSButtonTypeToggle];
    _eyeButtonNode = [DYNode newWithView:_eyeButton];
    [_layerInteractionToolbar.root addChild:_eyeButtonNode];
  }

  // Loop count badge
  _layerLoopCount = 1;
  _loopCountView = [[DELoopCountView alloc] initWithFrame:NSZeroRect];
  _loopCountViewNode = [DYNode newWithView:_loopCountView];
  [_root addChild:_loopCountViewNode];

  // Performance guage
  _evaluationPercent = std::nullopt;
  _performanceGaugeView = [[DEPerformanceGaugeView alloc] initWithFrame:NSZeroRect];
  _performanceGaugeViewNode = [DYNode newWithView:_performanceGaugeView];
  [_root addChild:_performanceGaugeViewNode];

  self.layer.backgroundColor = [NSColor clearColor].CGColor;
  [self.layer setOpaque:NO];

  [self setWantsLayer:YES];

  return self;
}

- (void)layout
{
  [super layout];

  // Align the masked indicator to the bottom right of the layer icon.
  const CGSize maskIndicatorSize = _maskIndicator.image.size;
  _maskIndicator.frame = roundRectToPixelGrid(CGRectMake(-(maskIndicatorSize.width / 3.0),
                                                         -(maskIndicatorSize.height / 3.0),
                                                         maskIndicatorSize.width,
                                                         maskIndicatorSize.height),
                                              self.delegate.backingScaleFactor);
  _maskIndicatorBackground.frame = _maskIndicator.frame;

  [self _updateIconVisibility];

  const CGSize viewSize = self.bounds.size;
  // root.size.width.value (as well as height) can be nil, but that should still be fine here because nil should be 0 so this would create a CGSizeZero
  const CGSize rootSize = CGSizeMake([_root.size.width.value doubleValue], [_root.size.height.value doubleValue]);
  if (CGSizeEqualToSize(rootSize, viewSize)) {
    return;
  }
  _root.size = [DYSize fromCGSize:viewSize];
}

- (void)_updateIconVisibility
{
  // Update the icon visibility for the current mouse location.
  const CGPoint localMouseLocation = [self convertPoint:[self.window mouseLocationOutsideOfEventStream] fromView:nil];
  [self updateIconVisibilityForMouseInside:CGRectContainsPoint(self.bounds, localMouseLocation)];
}

- (void)viewDidMoveToSuperview
{
  [super viewDidMoveToSuperview];
  [self _updateForSelectionState];
}

- (void)setBackgroundStyle:(NSBackgroundStyle)backgroundStyle
{
  [DESafeCastToClass(_titleField.cell, NSTextFieldCell) setBackgroundStyle:backgroundStyle];
}

- (void)prepareForReuse
{
  [super prepareForReuse];

  [self updateIconVisibilityForMouseInside:NO];
  [self setLayerInteractionToolbarHiddenForDragAndDrop:NO];
  [self setBeingDragged:NO];
}

- (void)setFlattenedLayer:(DEFlattenedLayerHierarchyLayer *)flattenedLayer
{
  _flattenedLayer = flattenedLayer;

  _patch = flattenedLayer.patch;

  [self _updateIconImage];

  [self _updateForSelectionState];

  _lockButton.state = (_flattenedLayer.isLocked ? NSControlStateValueOn : NSControlStateValueOff);

  _maskedIndicatorNode.enable = _flattenedLayer.hasMask;
  const DYFloat marginLeft =
    floor((fmin(_iconImage.size.width, kMaxIconSize) - _maskedIndicator.image.size.width) / 2.0) + 3.0;
  _maskedIndicatorNode.margins = [DYEdgeInsets Left:marginLeft];

  _maskIndicator.hidden = !_flattenedLayer.isMask;
  _maskIndicatorBackground.hidden = !_flattenedLayer.isMask;

  [self setPresentingPopover:NO];
  [self setLayerInteractionToolbarHiddenForDragAndDrop:NO];
  [self setBeingDragged:NO];
  [self updateIconVisibilityForMouseInside:NO];

  [_root setNeedsLayout];
}

- (void)_updateIconImage
{
  _iconImage = [NSImage de_imageForPatchInstance:_patch
                                    systemLookup:self.delegate.systemLookup
                                       inContext:DEPreviewContextLayer
                                           scale:self.delegate.backingScaleFactor];

  _invertedIconImage = [NSImage de_imageForPatchInstance:_patch
                                            systemLookup:self.delegate.systemLookup
                                               inContext:DEPreviewContextLayerSelected
                                                   scale:self.delegate.backingScaleFactor];
}

- (BOOL)_drawInverted
{
  BOOL drawInverted = ((_selected && self.isEmphasized) || _beingDragged);
  // if we're in dark mode, we don't need to invert
  if ([NSApplication sharedApplication].appearance == [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]) {
    drawInverted = NO;
  }
  return drawInverted;
}

- (void)_updateForSelectionState
{
  if ([self _drawInverted] && (_invertedIconImage != nil)) {
    _layerIconImageView.image = _invertedIconImage;

    NSColor *interactionMenuButtonTintColor = [NSColor deUIWhite100];

    // We tint the mask indicator differently, since it has a transparent center.
    // The edge of the icon for the layer would show behind the transparent center, so we put an opaque layer behind the mask indicator to hide that.
    // This also allows us to tint the mask indicator correctly (as it normally doesn't have an alpha channel, which means it can't be tinted).
    _maskedIndicator.image = [_maskedIndicator.image replaceWithColor:interactionMenuButtonTintColor];
    _maskIndicator.image = [_maskIndicator.image replaceWithColor:interactionMenuButtonTintColor];
    _maskIndicatorBackground.image =
      [_maskIndicatorBackground.image replaceWithColor:[NSColor fbeSidebarSelectionColor]];

    _touchMenuButton.image = [_touchMenuButton.image replaceWithColor:interactionMenuButtonTintColor];

    _lockButton.image = [_lockButton.image replaceWithColor:interactionMenuButtonTintColor];
    _lockButton.alternateImage = [_lockButton.alternateImage replaceWithColor:interactionMenuButtonTintColor];

    _eyeButton.image = [_eyeButton.image replaceWithColor:interactionMenuButtonTintColor];
    _eyeButton.alternateImage = [_eyeButton.alternateImage replaceWithColor:interactionMenuButtonTintColor];
  } else {
    _layerIconImageView.image = _iconImage;

    NSColor *interactionMenuButtonTintColor = [NSColor deUIBlack85];

    _maskedIndicator.image = [_maskedIndicator.image replaceWithColor:interactionMenuButtonTintColor];
    _maskIndicator.image = [_maskIndicator.image replaceWithColor:interactionMenuButtonTintColor];
    _maskIndicatorBackground.image = [_maskIndicatorBackground.image replaceWithColor:[NSColor deUIWhite100]];

    _touchMenuButton.image = [_touchMenuButton.image replaceWithColor:interactionMenuButtonTintColor];

    _lockButton.image = [_lockButton.image replaceWithColor:interactionMenuButtonTintColor];
    _lockButton.alternateImage = [_lockButton.alternateImage replaceWithColor:interactionMenuButtonTintColor];

    _eyeButton.image = [_eyeButton.image replaceWithColor:interactionMenuButtonTintColor];
    _eyeButton.alternateImage = [_eyeButton.alternateImage replaceWithColor:interactionMenuButtonTintColor];
  }

  _layerIconImageNode.size =
    [DYSize W:[DYDimension Fixed:std::min(_layerIconImageView.image.size.width, kMaxIconSize)]
            H:[DYDimension Fixed:std::min(_layerIconImageView.image.size.height, kMaxIconSize)]];
  [self _updateTitle];
}

- (void)_updateTitle
{
  NSColor *titleTextColor = nil;
  if ([self _drawInverted]) {
    titleTextColor = [NSColor deUIWhite100];
  } else {
    titleTextColor = (_layerEnabled ? [NSColor deUIBlack85] : [NSColor deCoreGreyLight]);
  }

  NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.alignment = NSTextAlignmentLeft;
  paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
  paragraphStyle.tighteningFactorForTruncation = 0.0;
  NSString *title = _patch.name ?: @"";
  NSMutableAttributedString *titleAttributedString =
    [[NSMutableAttributedString alloc] initWithString:title
                                           attributes:@{
                                             NSForegroundColorAttributeName : titleTextColor,
                                             NSFontAttributeName : [NSFont fbeLayerTitleFont],
                                             NSParagraphStyleAttributeName : paragraphStyle,
                                           }];

  if (self.delegate.searchQuery.length != 0) {
    NSRange range = [title rangeOfString:self.delegate.searchQuery options:NSCaseInsensitiveSearch];
    [titleAttributedString addAttribute:NSBackgroundColorAttributeName
                                  value:[NSColor fbeSidebarTextHighlighColor]
                                  range:range];
  }

  _titleField.attributedStringValue = titleAttributedString;

  if (_flattenedLayer.showDebugInfo) {
    [_debugField
      setAttributedString:[[NSMutableAttributedString alloc] initWithString:debug::stringIdentifier(_patch.identifier)
                                                                 attributes:@{
                                                                   NSForegroundColorAttributeName : titleTextColor,
                                                                   NSFontAttributeName : [NSFont fbeLayerDebugFont],
                                                                   NSParagraphStyleAttributeName : paragraphStyle,
                                                                 }]];
    _debugFieldNode.enable = YES;
  } else {
    [_debugField setAttributedString:[NSAttributedString new]];
    _debugFieldNode.enable = NO;
  }
}

#pragma mark - Interaction

- (void)beginEditingTitle:(id)sender
{
  _titleField.editable = YES;
  [self.window makeFirstResponder:_titleField];

  [self _updateIconVisibility];
  [self setNeedsLayout];
}

- (void)updateIconVisibilityForMouseInside:(BOOL)inside
{
  // If there's a popover being presented as a result of this view, we keep the buttons visible until the popover is dismissed.
  // This prevents weird flickering of the icons.
  if (_presentingPopover) {
    _lockButtonNode.enable = YES;
    _eyeButtonNode.enable = YES;
    _touchMenuButtonNode.enable = YES;

    _layerInteractionToolbar.root.enable = YES;
    return;
  }

  if (inside) {
    // We only show the lock button and eye button if they're enabled or moused over.
    _lockButtonNode.enable = YES;
    _eyeButtonNode.enable = YES;
    _touchMenuButtonNode.enable = YES;

    _layerInteractionToolbar.root.enable = ![self _interactionToolbarShouldBeHidden];
  } else {
    _lockButtonNode.enable = _lockButton.state == NSControlStateValueOn;
    _eyeButtonNode.enable = _eyeButton.state == NSControlStateValueOn;
    _touchMenuButtonNode.enable = NO;

    if (CGRectIsEmpty(_layerInteractionToolbar.bounds)) {
      _layerInteractionToolbar.root.enable = YES;
    } else if ([self _interactionToolbarShouldBeHidden]) {
      _layerInteractionToolbar.root.enable = NO;
    } else {
      _layerInteractionToolbar.root.enable =
        ((_lockButton.state == NSControlStateValueOn) || (_eyeButton.state == NSControlStateValueOn));
    }
  }

  // Hide loop count when mouse inside, or not meant to be shown.
  _loopCountViewNode.enable = !inside && DEPreferences.showPatchLoopCounts && _layerLoopCount >= 2;

  // Hide performance gauge when mouse inside, or not meant to be shown.
  _performanceGaugeViewNode.enable = !inside && DEPreferences.showPatchPerformance &&
    [DEPerformanceGaugeView shouldShowWithPercent:_evaluationPercent.value_or(0.)];
}

- (void)setLayerInteractionToolbarHiddenForDragAndDrop:(BOOL)hidden
{
  _hideInteractionToolbarForDragAndDrop = hidden;
  [self setNeedsLayout:YES];
  [self layoutSubtreeIfNeeded];
}

- (BOOL)shouldEnterPatchGroupBasedOnMouseLocation:(NSPoint)point
{
  return CGRectContainsPoint(_layerIconImageView.frame, point);
}

#pragma mark - NSTextFieldDelegate

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  // End editing the title field when return is pressed.
  if (commandSelector == @selector(insertNewline:) || commandSelector == @selector(cancelOperation:) ||
      commandSelector == @selector(insertTab:) || commandSelector == @selector(insertBacktab:)) {
    if (commandSelector == @selector(insertTab:)) {
      _nextEditAction = DELayerListNextEditActionEditForward;
    } else if (commandSelector == @selector(insertBacktab:)) {
      _nextEditAction = DELayerListNextEditActionEditBackward;
    } else {
      _nextEditAction = DELayerListNextEditActionStop;
    }
    textView.editable = NO;
    [textView.window makeFirstResponder:nil];
    return YES;
  }

  return NO;
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  _titleField.editable = NO;

  auto nextEditAction = _nextEditAction;
  _nextEditAction = DELayerListNextEditActionStop;

  if (nextEditAction == DELayerListNextEditActionStop) {
    [_titleField.window makeFirstResponder:nil];
  }

  [_delegate layerListLayerView:self
                 didChangeTitle:_titleField.stringValue
                       forLayer:_patch.identifier
                 nextEditAction:nextEditAction];

  [self setNeedsLayout];
}

- (BOOL)_interactionToolbarShouldBeHidden
{
  if (_hideInteractionToolbarForDragAndDrop) {
    return YES;
  }

  const BOOL isEditingTitle =
    (_titleField.currentEditor != nil && _titleField.currentEditor == self.window.firstResponder);
  if (isEditingTitle) {
    return YES;
  }

  const BOOL isInExternalComponent = [_delegate isCurrentContainerExternalComponent];
  if (isInExternalComponent) {
    return YES;
  }

  // If the toolbar won't fit in the available space, then do not show it.
  // NOTE: We should compute the width that it needs here, but I couldn't figure that out,
  // so just hard coding a width that is what it should be (at least when this was written).
  const CGFloat interactionToolbarNeededWidth = 58.;
  const BOOL interactionToolbarIsTooBig =
    (interactionToolbarNeededWidth > (self.bounds.size.width - CGRectGetMinX(_titleField.frame)));
  if (interactionToolbarIsTooBig) {
    return YES;
  }

  return NO;
}

#pragma mark - Locking

- (void)_toggleLocked:(id)sender
{
  [_delegate layerListLayerView:self didSetLocked:!_flattenedLayer.isLocked forLayer:_patch.identifier];
}

#pragma mark - Enabling

- (void)_toggleEnabled:(id)sender
{
  [_delegate layerListLayerView:self didSetEnabled:!_layerEnabled forLayer:_patch.identifier];
}

- (void)setLayerEnabled:(BOOL)layerEnabled
{
  _layerEnabled = layerEnabled;

  _eyeButton.state = _layerEnabled ? NSControlStateValueOff : NSControlStateValueOn;
  _eyeButtonNode.enable = _eyeButton.state != NSControlStateValueOff;

  [self _updateForSelectionState];
  [self setNeedsLayout:YES];
}

#pragma mark - Touch Menu

- (void)_touchButtonClicked:(id)sender
{
  [_delegate layerListLayerViewDidClickTouchMenu:self
                                        forLayer:_patch.identifier
                            touchMenuButtonFrame:[_layerInteractionToolbar convertRect:_touchMenuButton.frame
                                                                                toView:self]];
}

- (void)setPresentingPopover:(BOOL)presentingPopover
{
  _presentingPopover = presentingPopover;

  [self setNeedsLayout:YES];
}

#pragma mark - Getters / Setters

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;

  [self _updateForSelectionState];

  [self setNeedsLayout];
}

- (void)setBeingDragged:(BOOL)beingDragged
{
  DSetterReturnIfSameValue(_beingDragged, beingDragged);
  _beingDragged = beingDragged;

  [self setLayerInteractionToolbarHiddenForDragAndDrop:beingDragged];

  [self _updateForSelectionState];

  [self setNeedsLayout];
}

- (BOOL)isEmphasized
{
  DELayerListLayerRowView *rowView = DESafeCastToClass(self.superview, DELayerListLayerRowView);
  return rowView.isEmphasized;
}

- (void)setEvaluationPercent:(std::optional<CGFloat>)evaluationPercent
{
  if (diamond::math::OptionalFloatsEqual(evaluationPercent, self.evaluationPercent)) {
    return;
  }

  _evaluationPercent = evaluationPercent;
  _performanceGaugeView.percent = _evaluationPercent.value_or(0.);

  [self setNeedsLayout];
}

- (void)setLayerLoopCount:(NSUInteger)layerLoopCount
{
  DSetterReturnIfSameValue(_layerLoopCount, layerLoopCount);

  _layerLoopCount = layerLoopCount;
  _loopCountView.loopCount = _layerLoopCount;

  [self setNeedsLayout];
}

@end
