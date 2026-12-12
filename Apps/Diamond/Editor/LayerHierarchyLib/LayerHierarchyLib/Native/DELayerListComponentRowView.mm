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

#import "DELayerListComponentRowView.h"

#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DebugCore/DebugCore.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <RendererBase/DRShapePaths.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DERightClickGestureRecognizer.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

NSString *const kDEComponentRowFocusTitleContext = @"component_title";
static const CGFloat kMaxIconSize = 18.0f;
static const CGFloat kDERootViewHorizontalSpacing = 2.0f;
static const CGFloat kDERootViewLeftPadding = 4.0f;
static const CGFloat kDETextFieldNodeHeight = 16.0f;

@implementation DELayerListComponentRowView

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
 Preview | Layer Title | [Count]

 */
@interface DELayerListComponentView () <NSTextFieldDelegate>
@end

@implementation DELayerListComponentView {
  DYImageView *_layerIconImageView;
  DYNode *_layerIconImageNode;
  NSImage *_iconImage;
  NSImage *_invertedIconImage;
  DYContainer *_root;

  // The title of the layer
  DYTextField *_titleField;

  // The instance count of the document component.
  DYLabel *_instanceCountLabel;
  DYNode *_instanceCountLabelNode;

  // The patch (associated with the component) that will be displayed.
  DEPatchModel *_patch;

  BOOL _hideInteractionToolbarForDragAndDrop;

  BOOL _selected;
  BOOL _beingDragged;
  BOOL _isHovered;
}

@synthesize selected = _selected;
@synthesize beingDragged = _beingDragged;

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  auto *const containerView = [DYView new];
  _root = [DYContainer newWithView:containerView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.horizontalSpacing = [DYSpacing Fixed:kDERootViewHorizontalSpacing];
  _root.paddings = [DYEdgeInsets Left:kDERootViewLeftPadding];
  [self addSubview:containerView];

  _layerIconImageView = [[DYImageView alloc] initWithFrame:CGRectZero];
  _layerIconImageView.wantsLayer = YES;
  _layerIconImageView.layer.backgroundColor = [NSColor clearColor].CGColor;
  _layerIconImageView.layer.masksToBounds = NO;
  _layerIconImageView.imageScaling = NSImageScaleProportionallyDown;
  _layerIconImageNode = [DYNode newWithView:_layerIconImageView];
  [_root addChild:_layerIconImageNode];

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
  [_titleField setWantsLayer:YES];
  auto *const titleFieldNode = [DYNode newWithView:_titleField];
  titleFieldNode.size = [DYSize W:[DYDimension Grow] H:[DYDimension Fixed:kDETextFieldNodeHeight]];
  [_root addChild:titleFieldNode];

  _instanceCountLabel =
    [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc]
                                                initWithString:@""
                                                    attributes:@{
                                                      NSFontAttributeName : [NSFont fbeLayerTitleFont],
                                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                    }]];

  _instanceCountLabelNode = [DYNode newWithView:_instanceCountLabel];
  [_root addChild:_instanceCountLabelNode];

  self.layer.backgroundColor = [NSColor clearColor].CGColor;
  [self.layer setOpaque:NO];

  self.mouseEventTrackingMode = DEViewTrackingModeActiveApp;
  self.wantsMouseMovedEvents = YES;

  [self setWantsLayer:YES];

  return self;
}

- (void)layout
{
  [super layout];

  _root.size = [DYSize fromCGSize:self.bounds.size];
}

- (void)viewDidMoveToSuperview
{
  [super viewDidMoveToSuperview];
  [self _updateForSelectionState];
  [self setNeedsLayout];
}

- (void)setBackgroundStyle:(NSBackgroundStyle)backgroundStyle
{
  [DESafeCastToClass(_titleField.cell, NSTextFieldCell) setBackgroundStyle:backgroundStyle];
}

- (void)prepareForReuse
{
  [super prepareForReuse];

  [self setBeingDragged:NO];
}

- (void)setComponent:(DEComponent *)component
{
  _component = component;

  _patch = component;

  [self _updateIconImage];

  [self setNeedsLayout];
}

#pragma mark - Private methods

- (void)_updateIconImage
{
  NSString *name = @"icon_component";

  _iconImage = [NSImage de_cachedLayerIconNamed:name previewContext:DEPreviewContextLayer isFromSystem:NO];
  _iconImage = [_iconImage replaceWithColor:[NSColor fbeLocalComponentIconColor]];

  _invertedIconImage = [NSImage de_cachedLayerIconNamed:name
                                         previewContext:DEPreviewContextLayerSelected
                                           isFromSystem:NO];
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
  } else {
    _layerIconImageView.image = _iconImage;
  }

  _layerIconImageNode.size =
    [DYSize W:[DYDimension Fixed:std::min(_layerIconImageView.image.size.width, kMaxIconSize)]
            H:[DYDimension Fixed:std::min(_layerIconImageView.image.size.height, kMaxIconSize)]];

  [self _updateTitle];
  [self _updateInstanceCount];
  // Show instance count only when hovering
  _instanceCountLabelNode.enable = _isHovered;
}

- (void)_updateTitle
{
  NSColor *titleTextColor = nil;
  if ([self _drawInverted]) {
    titleTextColor = [NSColor deUIWhite100];
  } else {
    titleTextColor = [NSColor deUIBlack85];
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
}

- (void)_updateInstanceCount
{
  NSColor *instanceCountTextColor = nil;
  if ([self _drawInverted]) {
    instanceCountTextColor = [NSColor deUIWhite100];
  } else {
    instanceCountTextColor = [NSColor deTextSecondary];
  }

  [_instanceCountLabel
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:[NSString stringWithFormat:@"%lu", (unsigned long)_instanceCount]
                              attributes:@{
                                NSFontAttributeName : [NSFont fbeLayerTitleFont],
                                NSForegroundColorAttributeName : instanceCountTextColor,
                              }]];
}

#pragma mark - Interaction

- (void)beginEditingTitle:(id)sender
{
  _titleField.editable = YES;
  [self.window makeFirstResponder:_titleField];

  [self setNeedsLayout:YES];
}

- (BOOL)shouldEnterPatchGroupBasedOnMouseLocation:(NSPoint)point
{
  return CGRectContainsPoint(_layerIconImageView.frame, point);
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  _isHovered = YES;
  _instanceCountLabelNode.enable = YES;
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  _isHovered = NO;
  _instanceCountLabelNode.enable = NO;
}

#pragma mark - NSTextFieldDelegate

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  // End editing the title field when return is pressed.
  if (commandSelector == @selector(insertNewline:) || commandSelector == @selector(cancelOperation:) ||
      commandSelector == @selector(insertTab:)) {
    _titleField.editable = NO;
    [textView.window makeFirstResponder:nil];
    return YES;
  }

  return NO;
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  _titleField.editable = NO;
  [_titleField.window makeFirstResponder:nil];
  [_delegate layerListComponentView:self didChangeTitle:_titleField.stringValue forLayer:_patch.identifier];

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

  [self _updateForSelectionState];

  [self setNeedsLayout];
}

- (BOOL)isEmphasized
{
  DELayerListComponentRowView *rowView = DESafeCastToClass(self.superview, DELayerListComponentRowView);
  return rowView.isEmphasized;
}

- (void)setInstanceCount:(NSUInteger)instanceCount
{
  DSetterReturnIfSameValue(_instanceCount, instanceCount);

  _instanceCount = instanceCount;

  [self _updateInstanceCount];

  [self setNeedsLayout];
}

@end
