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

#import "DECommentPatchView.h"

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECommentPatchViewLayout.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DELayerHandle.h>
#import <EditorLib/DELayerHandleView.h>
#import <EditorLib/DELayerResizeGestureRecognizer.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchViewLayout+Styling.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEStyle.h>
#import <EditorLib/DETextField.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DPair.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DERightClickGestureRecognizer.h>
#import <diamond/foundation/comment_colors.h>

#import "DEGraphComponentLayoutQueries.h"

static const CGFloat sideInset = 3;
static const CGFloat resizeHandleSize = 10;

@interface DECommentPatchView () <NSGestureRecognizerDelegate, NSTextFieldDelegate, DEPortValueObserver>

@property (nonatomic, readonly, assign) DEInteger selectedColor;
@property (nonatomic, readonly, strong) DEPortModel *colorPort;
@property (nonatomic, readonly, strong) DEPortModel *sizePort;

@property (nonatomic, readonly) DETextField *commentTextField;
@property (nonatomic, readonly, assign) BOOL mouseEnteredResizeView;

@end

@interface _DENativeCommentPatchTopBackgroundView : DEView
@property (nonatomic, copy) NSColor *color;
@end

@interface _DENativeCommentPatchBottomBackgroundView : DEView
@property (nonatomic, copy) NSColor *color;
@end

/*
 +------------------------------------------------------+
 |                                                      |
 |   Title Goes here                                    |
 |                                                      |
 |  +------------------------------------------------+  |
 |  |                                                |  |
 |  |                                                |  |
 |  |                                                |  |
 |  |                                                |  |
 |  |             Hole for patches here              |  |
 |  |                                                |  |
 |  |                                                |  |
 |  |                                                |  |
 |  |                                                |  |
 |  +------------------------------------------------+  |
 |                                                      |
 +------------------------------------------------------+

 Resize in all corners and edges
 */

@implementation DECommentPatchView {
  DELayerHandleView *_topLayerHandleView;
  DELayerHandleView *_bottomLayerHandleView;
  DELayerHandleView *_leftLayerHandleView;
  DELayerHandleView *_rightLayerHandleView;

  DELayerHandleView *_topLeftLayerHandleView;
  DELayerHandleView *_bottomLeftLayerHandleView;
  DELayerHandleView *_topRightLayerHandleView;
  DELayerHandleView *_bottomRightLayerHandleView;

  DELayerResizeGestureRecognizer *_topLayerResizeRecognizer;
  DELayerResizeGestureRecognizer *_bottomLayerResizeRecognizer;
  DELayerResizeGestureRecognizer *_leftLayerResizeRecognizer;
  DELayerResizeGestureRecognizer *_rightLayerResizeRecognizer;

  DELayerResizeGestureRecognizer *_topLeftLayerResizeRecognizer;
  DELayerResizeGestureRecognizer *_bottomLeftLayerResizeRecognizer;
  DELayerResizeGestureRecognizer *_topRightLayerResizeRecognizer;
  DELayerResizeGestureRecognizer *_bottomRightLayerResizeRecognizer;

  _DENativeCommentPatchTopBackgroundView *_topBackground;
  _DENativeCommentPatchBottomBackgroundView *_bottomBackground;

  // resizing
  DECommentResizeSource _commentResizeSource;
  BOOL _isResizing;
  CGPoint _resizingOrigin;
  CGPoint _resizingOriginDelta;
  CGSize _resizingSize;
}

- (void)setupViewsAndLayers
{
  [super setupViewsAndLayers];

  _commentTextField = [[DETextField alloc] initWithFrame:NSZeroRect];
  _commentTextField.delegate = self;

  _commentTextField.editingForegroundColor = [NSColor fbeGraphCommentEditingForegroundColor];
  _commentTextField.editingBackgroundColor = [NSColor fbeGraphCommentEditingBackgroundColor];
  _commentTextField.font = [DEPatchViewLayout commentTextFieldFont];
  _commentTextField.foregroundColor = [DEPatchViewLayout commentTextFieldTextColor];
  _commentTextField.alignment = [DEPatchViewLayout commentTextFieldAlignment];
  _commentTextField.lineBreakMode = [DEPatchViewLayout commentTextFieldLineBreakMode];
  _commentTextField.drawsBackground = NO;
  _commentTextField.singleLineMode = NO;
  _commentTextField.bezeled = NO;
  _commentTextField.editingAppearance = NO;

  _topBackground = [_DENativeCommentPatchTopBackgroundView new];
  _bottomBackground = [_DENativeCommentPatchBottomBackgroundView new];

  [_topBackground addSubview:_commentTextField];
  [self addSubview:_topBackground];
  [self addSubview:_bottomBackground];

  // Edge handles
  _topLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_topLayerHandleView setCursorIndex:DELayerHandleTopCenter];
  _topLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                              action:@selector(resizedComment:)];
  _topLayerResizeRecognizer.direction = {0, -1};
  [_topLayerHandleView addGestureRecognizer:_topLayerResizeRecognizer];
  [self addSubview:_topLayerHandleView];

  _bottomLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_bottomLayerHandleView setCursorIndex:DELayerHandleBottomCenter];
  _bottomLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                                 action:@selector(resizedComment:)];
  _bottomLayerResizeRecognizer.direction = {0, 1};
  [_bottomLayerHandleView addGestureRecognizer:_bottomLayerResizeRecognizer];
  [self addSubview:_bottomLayerHandleView];

  _leftLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_leftLayerHandleView setCursorIndex:DELayerHandleMidLeft];
  _leftLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                               action:@selector(resizedComment:)];
  _leftLayerResizeRecognizer.direction = {-1, 0};
  [_leftLayerHandleView addGestureRecognizer:_leftLayerResizeRecognizer];
  [self addSubview:_leftLayerHandleView];

  _rightLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_rightLayerHandleView setCursorIndex:DELayerHandleMidRight];
  _rightLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                                action:@selector(resizedComment:)];
  _rightLayerResizeRecognizer.direction = {1, 0};
  [_rightLayerHandleView addGestureRecognizer:_rightLayerResizeRecognizer];
  [self addSubview:_rightLayerHandleView];

  // Corner handles
  _topLeftLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_topLeftLayerHandleView setCursorIndex:DELayerHandleTopLeft];
  _topLeftLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                                  action:@selector(resizedComment:)];
  _topLeftLayerResizeRecognizer.direction = {-1, -1};
  [_topLeftLayerHandleView addGestureRecognizer:_topLeftLayerResizeRecognizer];
  [self addSubview:_topLeftLayerHandleView];

  _bottomLeftLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_bottomLeftLayerHandleView setCursorIndex:DELayerHandleBottomLeft];
  _bottomLeftLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                                     action:@selector(resizedComment:)];
  _bottomLeftLayerResizeRecognizer.direction = {-1, 1};
  [_bottomLeftLayerHandleView addGestureRecognizer:_bottomLeftLayerResizeRecognizer];
  [self addSubview:_bottomLeftLayerHandleView];

  _topRightLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_topRightLayerHandleView setCursorIndex:DELayerHandleTopRight];
  _topRightLayerResizeRecognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self
                                                                                   action:@selector(resizedComment:)];
  _topRightLayerResizeRecognizer.direction = {1, -1};
  [_topRightLayerHandleView addGestureRecognizer:_topRightLayerResizeRecognizer];
  [self addSubview:_topRightLayerHandleView];

  _bottomRightLayerHandleView = [[DELayerHandleView alloc] initWithFrame:NSZeroRect];
  [_bottomRightLayerHandleView setCursorIndex:DELayerHandleBottomRight];
  _bottomRightLayerResizeRecognizer =
    [[DELayerResizeGestureRecognizer alloc] initWithTarget:self action:@selector(resizedComment:)];
  _bottomRightLayerResizeRecognizer.direction = {1, 1};
  [_bottomRightLayerHandleView addGestureRecognizer:_bottomRightLayerResizeRecognizer];
  [self addSubview:_bottomRightLayerHandleView];

  _mouseEnteredResizeView = NO;

  _commentResizeSource = DENone;
  _isResizing = NO;
  _resizingSize = CGSizeZero;
  _resizingOrigin = CGPointZero;
  _resizingOriginDelta = CGPointZero;
}

- (NSColor *)colorWithIndex:(NSInteger)index
{
  switch (index) {
    default:
    case diamond::engine::CommentColor::Gray:
      return deColorOr([DEColor backgroundAccentGray], [NSColor deGrayCommentColor]);
    case diamond::engine::CommentColor::Green:
      return deColorOr([DEColor backgroundAccentGreen], [NSColor deGreenCommentColor]);
    case diamond::engine::CommentColor::Blue:
      return deColorOr([DEColor backgroundAccentBlue], [NSColor deBlueCommentColor]);
    case diamond::engine::CommentColor::Red:
      return deColorOr([DEColor backgroundAccentRed], [NSColor deRedCommentColor]);
    case diamond::engine::CommentColor::Orange:
      return deColorOr([DEColor backgroundAccentOrange], [NSColor deOrangeCommentColor]);
    case diamond::engine::CommentColor::Yellow:
      return deColorOr([DEColor backgroundAccentYellow], [NSColor deYellowCommentColor]);
    case diamond::engine::CommentColor::Purple:
      return deColorOr([DEColor backgroundAccentPurple], [NSColor dePurpleCommentColor]);
    case diamond::engine::CommentColor::Brown:
      return [DEColor backgroundAccentBrown];
    case diamond::engine::CommentColor::Cyan:
      return [DEColor backgroundAccentCyan];
    case diamond::engine::CommentColor::Indigo:
      return [DEColor backgroundAccentIndigo];
    case diamond::engine::CommentColor::Mint:
      return [DEColor backgroundAccentMint];
    case diamond::engine::CommentColor::Pink:
      return [DEColor backgroundAccentPink];
    case diamond::engine::CommentColor::Teal:
      return [DEColor backgroundAccentTeal];
  }
}

- (void)setMagnification:(CGFloat)magnification
{
  DSetterReturnIfSameValue(self.magnification, magnification);
  [super setMagnification:magnification];

  _topLayerResizeRecognizer.zoomScale = magnification;
  _bottomLayerResizeRecognizer.zoomScale = magnification;
  _leftLayerResizeRecognizer.zoomScale = magnification;
  _rightLayerResizeRecognizer.zoomScale = magnification;

  _topLeftLayerResizeRecognizer.zoomScale = magnification;
  _bottomLeftLayerResizeRecognizer.zoomScale = magnification;
  _topRightLayerResizeRecognizer.zoomScale = magnification;
  _bottomRightLayerResizeRecognizer.zoomScale = magnification;
}

- (void)setIsStillBeingInserted:(BOOL)isStillBeingInserted
{
  DSetterReturnIfSameValue(self.isStillBeingInserted, isStillBeingInserted);
  [super setIsStillBeingInserted:isStillBeingInserted];
  const BOOL resizeViewsShouldRecieveEvents = !isStillBeingInserted;
  _topLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
  _bottomLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
  _leftLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
  _rightLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;

  _topLeftLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
  _bottomLeftLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
  _topRightLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
  _bottomRightLayerResizeRecognizer.enabled = resizeViewsShouldRecieveEvents;
}

#pragma mark - Color Menu

- (void)pickedMenuItem:(NSMenuItem *)item
{
  if (item.representedObject) {
    _selectedColor = (DEInteger)[item.representedObject integerValue];
    [self updatePatchColors];
  }
  DEUndoManager *undoManager = self.modelController.undoManager;
  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [self.portValuesManager writeValue:item.representedObject forPort:_colorPort.identifier];
  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
}

- (void)clickedAutoLayoutCommentMenuItem:(NSMenuItem *)item
{
  [self.delegate autoLayoutComment:self.patchID];
}

/// Generates a rounded rectangle of the given color to use for the menu item preview.
static NSImage *_previewImageForColor(NSColor *const color)
{
  // NOTE: We do not use system symbols because we cannot reliably color them to pass
  // into the menu item, so we just draw the rectangle manually as it is pretty simple.
  const CGFloat width = 18;
  const CGFloat radius = 2;
  return [NSImage imageWithSize:CGSizeMake(width, width)
                        flipped:NO
                 drawingHandler:^BOOL(NSRect dstRect) {
                   NSBezierPath *const path = [NSBezierPath bezierPathWithRoundedRect:dstRect
                                                                              xRadius:radius
                                                                              yRadius:radius];
                   [color set];
                   [path fill];
                   return YES;
                 }];
}

- (NSMenu *)getMenuForRightClick
{
  DEPortModel *const colorPort = [self.patch findInputPortWithTag:DECommentPortTagColor];
  NSMenu *const menu = [[NSMenu alloc] initWithTitle:@""];

  const NSInteger selectedIndex = static_cast<NSInteger>(_selectedColor);

  // Add the colors to the menu, in alphabetical order. They are in enum order, so we have to
  // sort them but keep what the enum value used to be to use that instead of the new index.
  NSMutableArray<DPair<NSString *, NSNumber *> *> *const colorOptionsMutable = [NSMutableArray new];
  [colorPort.editorData.enumOptions
    enumerateObjectsUsingBlock:^(NSString *_Nonnull colorName, NSUInteger idx, BOOL *_Nonnull stop) {
      [colorOptionsMutable addObject:[DPair newWithFirst:colorName second:@(idx)]];
    }];

  NSArray<DPair<NSString *, NSNumber *> *> *const colorOptions =
    [colorOptionsMutable sortedArrayUsingComparator:^NSComparisonResult(DPair<NSString *, NSNumber *> *const p1,
                                                                        DPair<NSString *, NSNumber *> *const p2) {
      return [p1.first localizedCaseInsensitiveCompare:p2.first];
    }];

  for (DPair<NSString *, NSNumber *> *const pair in colorOptions) {
    const NSInteger idx = pair.second.integerValue;
    NSColor *const color = [self colorWithIndex:idx];
    if (!color) {
      DEReportMustFix(@"Unable to find color for index: %ld", (long)idx);
      continue;
    }

    NSMenuItem *const mi = [menu addItemWithTitle:pair.first action:@selector(pickedMenuItem:) keyEquivalent:@""];
    mi.representedObject = [DEValue valueWithInteger:idx];
    mi.state = (idx == selectedIndex) ? NSControlStateValueOn : NSControlStateValueOff;
    mi.target = self;

    mi.image = _previewImageForColor(color);
  }

  // menu item for autolayout
  [menu addItem:[NSMenuItem separatorItem]];
  NSMenuItem *mi = [menu addItemWithTitle:@"Tidy Up"
                                   action:@selector(clickedAutoLayoutCommentMenuItem:)
                            keyEquivalent:@""];
  mi.target = self;
  [mi setKeyEquivalentModifierMask:NSEventModifierFlagControl];
  [mi setKeyEquivalent:@"t"];
  return menu;
}

- (void)updateLayer
{
  [super updateLayer];

  NSColor *const backgroundColor = [NSColor clearColor];
  self.backgroundLayer.backgroundColor = backgroundColor.CGColor;
  _topBackground.backgroundColor = backgroundColor;
  _bottomBackground.backgroundColor = backgroundColor;

  NSColor *const color = [self colorWithIndex:static_cast<NSInteger>(_selectedColor)];
  _topBackground.color = color;
  _bottomBackground.color = color;
}

- (void)mountPatch:(DEPatchInstance *)patch
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.patch, patch);
  [super mountPatch:patch];

  auto *const patchLayout = DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DECommentPatchViewLayout);
  _commentTextField.stringValue = patchLayout.title;

  _colorPort = [self.patch findInputPortWithTag:DECommentPortTagColor];
  _sizePort = [self.patch findInputPortWithTag:DECommentPortTagSize];
}

#pragma mark - Dimensions and Sizing

- (void)reconfigure
{
  auto *patchLayout = DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DECommentPatchViewLayout);
  if (!patchLayout) {
    DEReportMustFix(@"Comment Layout is nil, and shouldn't be.");
    return;
  }

  // When resizing, we want to override the patch layout with the origin and size for the resize.
  if (_isResizing) {
    patchLayout = [[patchLayout
      layoutWithOrigin:[self.delegate originInEditorPosition:CGPointMake(_resizingOrigin.x + _resizingOriginDelta.x,
                                                                         _resizingOrigin.y + _resizingOriginDelta.y)]]
      layoutWithSize:_resizingSize];
  }

  [self remeasureBoundaries:patchLayout];
  [self updateDimmed];
  [self updatePatchColors];
  [self toggleCommentEditable];

  [super reconfigure];
}

- (void)remeasureBoundaries:(DECommentPatchViewLayout *)patchLayout
{
  self.frame = patchLayout.frame;

  _topBackground.frame = {CGPointZero, [patchLayout commentTopBackgroundSize]};
  _commentTextField.frame = [patchLayout commentTextFieldFrame];
  _bottomBackground.frame = CGRectMake(0,
                                       CGRectGetHeight(_topBackground.frame),
                                       CGRectGetWidth(self.bounds),
                                       CGRectGetHeight(self.bounds) - CGRectGetHeight(_topBackground.frame));

  _topLayerHandleView.frame =
    CGRectMake(resizeHandleSize, 0, self.bounds.size.width - 2 * resizeHandleSize, resizeHandleSize);
  _bottomLayerHandleView.frame = CGRectMake(resizeHandleSize,
                                            self.bounds.size.height - resizeHandleSize,
                                            self.bounds.size.width - 2 * resizeHandleSize,
                                            resizeHandleSize);
  _leftLayerHandleView.frame =
    CGRectMake(0, resizeHandleSize, resizeHandleSize, self.bounds.size.height - 2 * resizeHandleSize);
  _rightLayerHandleView.frame = CGRectMake(self.bounds.size.width - resizeHandleSize,
                                           resizeHandleSize,
                                           resizeHandleSize,
                                           self.bounds.size.height - 2 * resizeHandleSize);

  _topLeftLayerHandleView.frame = CGRectMake(0, 0, resizeHandleSize, resizeHandleSize);
  _bottomLeftLayerHandleView.frame =
    CGRectMake(0, self.bounds.size.height - resizeHandleSize, resizeHandleSize, resizeHandleSize);
  _topRightLayerHandleView.frame =
    CGRectMake(self.bounds.size.width - resizeHandleSize, 0, resizeHandleSize, resizeHandleSize);
  _bottomRightLayerHandleView.frame = CGRectMake(self.bounds.size.width - resizeHandleSize,
                                                 self.bounds.size.height - resizeHandleSize,
                                                 resizeHandleSize,
                                                 resizeHandleSize);
}

- (void)setSize:(CGSize)size
{
  [self.portValuesManager writeValue:[DEValue valueWithFloatVec2:{size.width, size.height}]
                             forPort:self.sizePort.identifier];
}

- (void)addWidth:(CGFloat)width
{
  if (auto *const patchLayout =
        DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DECommentPatchViewLayout)) {
    [self.portValuesManager
      writeValue:[DEValue valueWithFloatVec2:{patchLayout.size.width + width, patchLayout.size.height}]
         forPort:self.sizePort.identifier];
  }
}

- (BOOL)rectIntersectsTopBackground:(CGRect)rect
{
  CGRect topBackgroundInGrid = CGRectMake(
    self.frame.origin.x, self.frame.origin.y, _topBackground.frame.size.width, _topBackground.frame.size.height);
  return CGRectIntersectsRect(rect, topBackgroundInGrid);
}

- (nullable NSMenu *)menuForEvent:(NSEvent *)event
{
  if (![self.delegate canEditCurrentContainer]) {
    return nil;
  }
  return [super menuForEvent:event];
}

#pragma mark - Gesture Recognizers

- (void)rightClickSelectionForPatch:(NSGestureRecognizer *)recognizer
{
  if (![self.delegate canEditCurrentContainer]) {
    return;
  }

  [super rightClickSelectionForPatch:recognizer];
}

- (void)doubleClick:(DEDoubleClickGestureRecognizer *)recognizer
{
  const CGPoint clickPoint = [recognizer locationInView:self];
  if (CGRectContainsPoint([_commentTextField frame], clickPoint)) {
    [self.delegate patchTitleBeganEditing:self.patchID];
  } else {
    [super doubleClick:recognizer];
  }
}

- (void)resizedComment:(DELayerResizeGestureRecognizer *)gesture
{
  if (![self.delegate canEditCurrentContainer]) {
    return;
  }
  auto *patchLayout = DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DECommentPatchViewLayout);
  if (gesture.state == NSGestureRecognizerStateBegan) {
    _isResizing = YES;
    _resizingOrigin = patchLayout.positionInGraph;
    _resizingOriginDelta = CGPointZero;
    _resizingSize = gesture.initialFrame.size;
    gesture.initialFrame = patchLayout.frame;
  } else if (gesture.state == NSGestureRecognizerStateChanged) {
    [self _commentIsResizingToFrame:gesture.currentFrame
                  fromOriginalFrame:gesture.initialFrame
                             source:_commentResizeSource];
  } else if (gesture.state == NSGestureRecognizerStateEnded) {
    // Persist the size change on the hidden size port.
    if (!CGSizeEqualToSize(_resizingSize, gesture.initialFrame.size)) {
      [self.portValuesManager writeValue:[DEValue valueWithFloatVec2:{_resizingSize.width, _resizingSize.height}]
                                 forPort:self.sizePort.identifier];
    }

    // Persist the position change.
    if (!CGPointEqualToPoint(_resizingOriginDelta, CGPointZero)) {
      [self.delegate repositionPatchWithDelta:_resizingOriginDelta forPatch:self.patch];
    }

    _commentResizeSource = DENone;
    _isResizing = NO;
    _resizingSize = CGSizeZero;
    _resizingOrigin = CGPointZero;
    _resizingOriginDelta = CGPointZero;
  }
}

- (void)_commentIsResizingToFrame:(const CGRect &)frame
                fromOriginalFrame:(const CGRect &)originalFrame
                           source:(const DECommentResizeSource)source
{
  const CGSize gridSize = [self incrementForResizingComment];
  const CGSize originalRoundedSize = roundSizeToGrid(originalFrame.size, gridSize);
  const CGSize roundedSize = roundSizeToGrid(frame.size, gridSize);
  const CGSize originalScaledSize = {originalRoundedSize.width / gridSize.width,
                                     originalRoundedSize.height / gridSize.height};
  CGSize scaledSize = {roundedSize.width / gridSize.width, roundedSize.height / gridSize.height};

  // workaround to support legacy incrementForResizing, we want height to be divisible by 2
  const int height = (int)scaledSize.height;
  if (height % 2 != 0) {
    scaledSize.height += 1;
  }

  _resizingSize = scaledSize;

  const CGSize sizeDelta = {originalScaledSize.width - scaledSize.width,
                            (originalScaledSize.height - scaledSize.height) / 2};
  if (scaledSize.width >= kDECommentMinSize.width && scaledSize.height >= kDECommentMinSize.height) {
    if (source == DETopLeftCorner) {
      _resizingOriginDelta = {sizeDelta.width, sizeDelta.height};
    } else if (source == DETopEdge || source == DETopRightCorner) {
      _resizingOriginDelta.y = sizeDelta.height;
    } else if (source == DELeftEdge || source == DEBottomLeftCorner) {
      _resizingOriginDelta.x = sizeDelta.width;
    }
  }

  [self setNeedsReconfiguration];
}

- (CGSize)incrementForResizingComment
{
  // This is a backwards-compatibility thing: comment height is in 1x deGrid instead of 2x
  return {DEGraphGrid.width, DEGraphGrid.height / 2};
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  NSString *text = [_commentTextField stringValue];
  [_commentTextField resignFirstResponder];
  [self.delegate patchTitleEndedEditing:self.patchID withText:text];
}

- (void)toggleCommentEditable
{
  BOOL editingComment = [self.focus editingPatchTitle:self.patchID] && self.focus.context == nil;
  _commentTextField.editingAppearance = editingComment;
  _commentTextField.editable = editingComment;
  if (editingComment) {
    [self.window makeFirstResponder:_commentTextField];
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:)) {
    NSEvent *event = NSApp.currentEvent;
    if ((event.modifierFlags & NSEventModifierFlagShift) == NSEventModifierFlagShift) {
      [textView insertNewlineIgnoringFieldEditor:self];
      return YES;
    }
  } else if (commandSelector == @selector(cancelOperation:)) {
    [textView.window makeFirstResponder:nil];
    return YES;
  }
  return NO;
}

// Adjusting height while adding content to the text field
- (void)controlTextDidChange:(NSNotification *)obj
{
  const CGFloat magicalAdjustmentToAvoidClipping = 5.;
  NSSize fittingSize = [_commentTextField
    sizeThatFits:NSMakeSize(_commentTextField.frame.size.width,
                            // The maximum height ensures it doesn't cover the bottom background
                            self.frame.size.height -
                              (2 * [DEStyle patchCommentPadding] + magicalAdjustmentToAvoidClipping))];
  if (fittingSize.height != _commentTextField.frame.size.height) {
    CGFloat const heightDelta = fittingSize.height - _commentTextField.frame.size.height;
    _topBackground.frame = CGRectMake(_topBackground.frame.origin.x,
                                      _topBackground.frame.origin.y,
                                      CGRectGetWidth(_topBackground.frame),
                                      CGRectGetHeight(_topBackground.frame) + heightDelta);
    _bottomBackground.frame = CGRectMake(_bottomBackground.frame.origin.x,
                                         _bottomBackground.frame.origin.y + heightDelta,
                                         CGRectGetWidth(_bottomBackground.frame),
                                         CGRectGetHeight(_bottomBackground.frame) - heightDelta);
    _commentTextField.frame = CGRectMake(_commentTextField.frame.origin.x,
                                         _commentTextField.frame.origin.y,
                                         CGRectGetWidth(_commentTextField.frame),
                                         fittingSize.height);
  }
}

#pragma mark - Mouse Events

- (NSView *)hitTest:(NSPoint)aPoint
{
  NSView *v = [super hitTest:aPoint];
  // Don't mess with hit testing during insertion
  if (self.isStillBeingInserted) {
    return v;
  }
  if (v == _bottomBackground) {
    return nil;
  } else {
    return v;
  }
}

- (void)passMouseoverToResizeLayer:(NSEvent *)event
{
  // Can't resize comment during insertion and we don't want to mess with other gestures
  if (self.isStillBeingInserted) {
    return;
  }
  const auto mouseLocation = [self convertPoint:[event locationInWindow] fromView:nil];
  if (CGRectContainsPoint(_topLeftLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DETopLeftCorner) {
      if (_mouseEnteredResizeView) {
        [_topLeftLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_topLeftLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DETopLeftCorner;
    }
  } else if (CGRectContainsPoint(_bottomLeftLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DEBottomLeftCorner) {
      if (_mouseEnteredResizeView) {
        [_bottomLeftLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_bottomLeftLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DEBottomLeftCorner;
    }
  } else if (CGRectContainsPoint(_topRightLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DETopRightCorner) {
      if (_mouseEnteredResizeView) {
        [_topRightLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_topRightLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DETopRightCorner;
    }
  } else if (CGRectContainsPoint(_bottomRightLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DEBottomRightCorner) {
      if (_mouseEnteredResizeView) {
        [_bottomRightLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_bottomRightLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DEBottomRightCorner;
    }
  } else if (CGRectContainsPoint(_topLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DETopEdge) {
      if (_mouseEnteredResizeView) {
        [_topLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_topLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DETopEdge;
    }
  } else if (CGRectContainsPoint(_bottomLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DEBottomEdge) {
      if (_mouseEnteredResizeView) {
        [_bottomLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_bottomLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DEBottomEdge;
    }
  } else if (CGRectContainsPoint(_leftLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DELeftEdge) {
      if (_mouseEnteredResizeView) {
        [_leftLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_leftLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DELeftEdge;
    }
  } else if (CGRectContainsPoint(_rightLayerHandleView.frame, mouseLocation)) {
    if (_commentResizeSource == DERightEdge) {
      if (_mouseEnteredResizeView) {
        [_rightLayerHandleView mouseMoved:event];
      } else {
        _mouseEnteredResizeView = YES;
        [_rightLayerHandleView mouseEntered:event];
      }
    }
    if (!_isResizing) {
      _commentResizeSource = DERightEdge;
    }
  } else {
    if (_mouseEnteredResizeView) {
      _mouseEnteredResizeView = NO;
      [_topLayerHandleView mouseExited:event];
      [_bottomLayerHandleView mouseExited:event];
      [_leftLayerHandleView mouseExited:event];
      [_rightLayerHandleView mouseExited:event];
      [_topLeftLayerHandleView mouseExited:event];
      [_bottomLeftLayerHandleView mouseExited:event];
      [_topRightLayerHandleView mouseExited:event];
      [_bottomRightLayerHandleView mouseExited:event];
    }
  }
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  [self passMouseoverToResizeLayer:event];
}

- (void)mouseMoved:(NSEvent *)event
{
  [super mouseMoved:event];
  [self passMouseoverToResizeLayer:event];
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  [self passMouseoverToResizeLayer:event];
}

- (void)dealloc
{
  [self.portValuesManager removeObserver:self forPort:_colorPort.identifier];
}

#pragma mark - Port Interactions

- (void)setPortValuesManager:(DEPortValuesManager *)portValuesManager
{
  if (self.portValuesManager != portValuesManager) {
    [super setPortValuesManager:portValuesManager];
    _selectedColor = [self.portValuesManager.portValues[@(_colorPort.identifier)] integerValue];

    [portValuesManager addObserver:self forPort:_colorPort.identifier];
  }
}

#pragma mark - DEPortValueObserver

- (void)portValuesManager:(DEPortValuesManager *)manager
       didChangePortValue:(DEValue *)value
        forPortIdentifier:(DEIdentifier)portId
{
  if (portId == _colorPort.identifier) {
    _selectedColor = [value integerValue];
    [self updatePatchColors];
  }
}

- (nullable DEComponentIndexPath *)nextEditingPortInForwardDirection:(BOOL)isForward
{
  // NO!
  return nil;
}

@end

#pragma mark - Special Background Layers

@implementation _DENativeCommentPatchTopBackgroundView

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(_color, color);

  _color = color;

  [self setNeedsDisplay];
}

- (void)drawRect:(NSRect)dirtyRect
{
  CGRect bounds = self.bounds;
  CGFloat patchRadius = [DEStyle patchCornerRadius];

  [_color setFill];

  [[NSBezierPath bezierPathWithRoundedRect:DEEdgeInsetsInsetRect(bounds, {.bottom = -patchRadius})
                                   xRadius:patchRadius
                                   yRadius:patchRadius] fill];
}

@end

@implementation _DENativeCommentPatchBottomBackgroundView

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(_color, color);

  _color = color;

  [self setNeedsDisplay];
}

- (void)drawRect:(NSRect)dirtyRect
{
  CGRect bounds = self.bounds;
  CGFloat patchRadius = [DEStyle patchCornerRadius];
  CGFloat innerRadius = patchRadius - sideInset;

  [_color setFill];

  NSBezierPath *outer = [NSBezierPath bezierPathWithRoundedRect:DEEdgeInsetsInsetRect(bounds, {.top = -patchRadius})
                                                        xRadius:patchRadius
                                                        yRadius:patchRadius];

  NSBezierPath *inner = [NSBezierPath bezierPathWithRoundedRect:DEEdgeInsetsInsetRect(bounds,
                                                                                      {
                                                                                        .left = sideInset,
                                                                                        .right = sideInset,
                                                                                        .bottom = sideInset,
                                                                                      })
                                                        xRadius:innerRadius
                                                        yRadius:innerRadius]
                          .bezierPathByReversingPath;

  [outer appendBezierPath:inner];

  [outer fill];
}

@end
