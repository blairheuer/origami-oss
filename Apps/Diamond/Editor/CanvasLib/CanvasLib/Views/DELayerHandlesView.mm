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

#import "DELayerHandlesView.h"

#import <array>

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DEStyle.h>
#import <EditorUtils/CALayer+SetupContents.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>

#import "DECanvasEditingLayerInfo.h"
#import "DELayerHandle.h"
#import "DELayerHandleView.h"
#import "DELayerResizeGestureRecognizer.h"
#import "DELayerRotateGestureRecognizer.h"

/*

 +-------------------+
 |0        1        2|
 |                   |
 |                   |
 |                   |
 |                   |
 |3             4 (8)|
 |                   |
 |                   |
 |                   |
 |5        6        7|
 +-------------------+

 The 8th handle is for the add interaction handle, located on the middle of the edge handle.

 Our layer won't be rotated and will be the bounding rect that fits the transformed rect
 Inside we will add a border that's rotated and transformed and then each of the handles
 will be positioned based on the rotation, but not scaled down

 */

static const CGPoint directions[] = {
  {-1, -1},
  {0, -1},
  {1, -1},
  {-1, 0},
  {1, 0},
  {-1, 1},
  {0, 1},
  {1, 1},
  {1, 0},
};

constexpr size_t kNumHandles = 9;

static const CGFloat kBorderWidth = 2;
static const CGSize kHandleSize = {10, 10};
static const CGSize kAddInteractionHandleSize = {16, 16};

@interface DELayerHandlesView () <NSGestureRecognizerDelegate>
@property (nonatomic, assign) DELayerHandle interactiveHandle;
@end

@implementation DELayerHandlesView {
  std::array<DELayerHandleView *, kNumHandles> _handles;
  std::array<DELayerResizeGestureRecognizer *, kNumHandles> _resizeRecognizers;
  std::array<DELayerRotateGestureRecognizer *, kNumHandles> _rotateRecognizers;

  NSClickGestureRecognizer *_addInteractionRecognizer;

  CALayer *_border;
  BOOL _useInteractionHandle;
  BOOL _needsActiveAppearanceUpdated;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  return [self initWithFrame:frameRect useInteractionHandle:NO];
}

- (instancetype)initWithFrame:(NSRect)frameRect useInteractionHandle:(BOOL)useInteractionHandle
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.userInteractionEnabled = YES;
  self.clipsToBounds = NO;
  _useInteractionHandle = useInteractionHandle;
  _zoomLevel = 1.;

  _interactiveHandle = DELayerHandleAny;

  _border = [CALayer new];
  [_border de_disableActions];
  _border.borderWidth = kBorderWidth;
  [self.layer addSublayer:_border];

  for (size_t i = 0; i < _handles.size(); ++i) {
    _handles[i] = [[DELayerHandleView alloc] initWithFrame:CGRectZero];
    _handles[i].cursorIndex = static_cast<DELayerHandle>(i);

    if (_useInteractionHandle && i == DELayerHandleAddInteraction) {
      // Interaction
      _addInteractionRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(_addInteractionClicked:)];
      [_handles[i] addGestureRecognizer:_addInteractionRecognizer];
    } else {
      // Resize
      _resizeRecognizers[i] = [[DELayerResizeGestureRecognizer alloc] initWithTarget:self action:@selector(resized:)];
      _resizeRecognizers[i].delaysPrimaryMouseButtonEvents = YES;
      _resizeRecognizers[i].delegate = self;
      [_handles[i] addGestureRecognizer:_resizeRecognizers[i]];

      // Rotate
      _rotateRecognizers[i] = [[DELayerRotateGestureRecognizer alloc] initWithTarget:self action:@selector(rotated:)];
      _rotateRecognizers[i].delaysPrimaryMouseButtonEvents = YES;
      _rotateRecognizers[i].delegate = self;
      [_handles[i] addGestureRecognizer:_rotateRecognizers[i]];
    }

    [self addSubview:_handles[i]];
  }

  // Update appearance of handles after creating them.
  [self _invalidateActiveAppearance];

  return self;
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  const CGPoint ourPoint = [self convertPoint:aPoint fromView:self.superview];
  // Iterate through top to bottom
  const size_t handleCount = _handles.size();
  for (size_t i = 0; i < handleCount; ++i) {
    auto *const handle = _handles[handleCount - i - 1];
    if (handle.enabled && [handle hitTest:ourPoint]) {
      return handle;
    }
  }
  return nil;
}

#pragma mark - Properties

- (void)setInteractiveHandle:(DELayerHandle)interactiveHandle
{
  DSetterReturnIfSameValue(_interactiveHandle, interactiveHandle);
  _interactiveHandle = interactiveHandle;
  [self _invalidateActiveAppearance];
  [self setNeedsLayout];
}

- (void)setActive:(BOOL)active
{
  DSetterReturnIfSameValue(_active, active);
  _active = active;
  [self _invalidateActiveAppearance];
  [self setNeedsLayout];
}

- (void)setBorderColor:(NSColor *)borderColor
{
  DSetterReturnIfEqualObjects(_borderColor, borderColor);
  _borderColor = borderColor;
  [self _invalidateActiveAppearance];
}

- (void)setBeingDragged:(BOOL)beingDragged
{
  DSetterReturnIfSameValue(_beingDragged, beingDragged);
  _beingDragged = beingDragged;
  [self _invalidateActiveAppearance];
  [self setNeedsLayout];
}

- (void)setEditingText:(BOOL)editingText
{
  DSetterReturnIfSameValue(_editingText, editingText);
  _editingText = editingText;
  [self _invalidateActiveAppearance];
  [self setNeedsLayout];
}

- (void)setWidthSizable:(BOOL)widthSizable
{
  DSetterReturnIfSameValue(_widthSizable, widthSizable);
  _widthSizable = widthSizable;
  [self setNeedsLayout];
}

- (void)setHeightSizable:(BOOL)heightSizable
{
  DSetterReturnIfSameValue(_heightSizable, heightSizable);
  _heightSizable = heightSizable;
  [self setNeedsLayout];
}

- (void)setBoundingRectInfo:(DECanvasEditingLayerInfo *)boundingRectInfo
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_boundingRectInfo,
                                                                                        boundingRectInfo);
  _boundingRectInfo = [boundingRectInfo copy];
  [self setNeedsLayout];
}

- (void)setZoomLevel:(CGFloat)zoomLevel
{
  DSetterReturnIfSameValue(_zoomLevel, zoomLevel);
  _zoomLevel = zoomLevel;
  [self setNeedsLayout];
}

#pragma mark - Gestures

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  // TODO: go through host somehow
  NSEventModifierFlags flags = [NSApp currentEvent].modifierFlags;
  BOOL command = (flags & NSEventModifierFlagCommand) != 0;

  if ([gestureRecognizer isKindOfClass:[DELayerRotateGestureRecognizer class]]) {
    return command && [self.delegate handlesView:self shouldEnableAction:DELayerHandleActionRotate];
  } else if ([gestureRecognizer isKindOfClass:[DELayerResizeGestureRecognizer class]]) {
    return !command;
  }
  return YES;
}

- (void)resized:(DELayerResizeGestureRecognizer *)r
{
  if (r.state == NSGestureRecognizerStateBegan) {
    self.interactiveHandle = ((DELayerHandleView *)r.view).cursorIndex;
    r.initialFrame = [self convertRect:self.bounds toView:nil];
  } else if (r.state == NSGestureRecognizerStateEnded) {
    self.interactiveHandle = DELayerHandleAny;
  }
  [self.delegate handlesView:self resize:r.currentFrame gesture:r];
}

- (void)rotated:(DELayerRotateGestureRecognizer *)r
{
  if (r.state == NSGestureRecognizerStateBegan) {
    self.interactiveHandle = ((DELayerHandleView *)r.view).cursorIndex;
    r.initialFrame = self.frame;
  } else if (r.state == NSGestureRecognizerStateChanged) {
  } else if (r.state == NSGestureRecognizerStateEnded) {
    self.interactiveHandle = DELayerHandleAny;
  }
  [self.delegate handlesView:self rotate:r.currentRotation gesture:r];
}

- (void)_addInteractionClicked:(NSClickGestureRecognizer *)r
{
  [self.delegate handlesView:self addInteractionClicked:r];
}

- (void)layout
{
  [super layout];

  if (_needsActiveAppearanceUpdated) {
    [self _updateActiveAppearance];
    _needsActiveAppearanceUpdated = NO;
  }

  const CGPoint center = (CGPoint) {
    .x = self.bounds.origin.x + (_boundingRectInfo.transformedBoundingRect.size.width * _zoomLevel / 2),
    .y = self.bounds.origin.y + (_boundingRectInfo.transformedBoundingRect.size.height * _zoomLevel / 2),
  };
  const CGSize normalizedSize = (CGSize) {
    .width = _boundingRectInfo.transformedNormalizedBoundingRect.size.width * _boundingRectInfo.scale.x * _zoomLevel,
    .height = _boundingRectInfo.transformedNormalizedBoundingRect.size.height * _boundingRectInfo.scale.y * _zoomLevel,
  };
  const CGRect normalizedRect = (CGRect) {
    .origin = (CGPoint) {center.x - (normalizedSize.width / 2), center.y - (normalizedSize.height / 2)},
    .size = normalizedSize,
  };
  const CGFloat angle = _boundingRectInfo.zRotationInRadians;

  _border.transform = CATransform3DIdentity;
  _border.frame = DEEdgeInsetsInsetRect(normalizedRect, DEEdgeInsetsMakeWithSameInset(-kBorderWidth));
  _border.transform = CATransform3DMakeRotation(angle, 0, 0, 1);
  // Enumerate and layout all our handles
  for (NSUInteger handleIdx = DELayerHandleTopLeft; handleIdx < DELayerHandleAny; handleIdx++) {
    const DELayerHandle handle = static_cast<DELayerHandle>(handleIdx);
    DELayerHandleView *const handleView = _handles[handle];
    // Check if this handle is enabled on this axis
    const BOOL axisEnabled = (_widthSizable && _heightSizable) ||
      (layerHandleIsOnHorizontalAxis(handle) && _widthSizable) ||
      (layerHandleIsOnVerticalAxis(handle) && _heightSizable);

    const BOOL showHandle = _active && axisEnabled && [self.delegate handlesView:self shouldDisplayHandle:handle];
    handleView.hidden = !showHandle;
    handleView.enabled = showHandle;

    // Find the rotated point for this handle
    const CGPoint p = [_boundingRectInfo boundingRectPositionForHandle:handle rect:normalizedRect];
    CGSize handleSize = kHandleSize;
    if (layerHandleIsOnHorizontalAxis(handle)) {
      handleSize = {kHandleSize.width, self.computedSize.height};
    } else if (layerHandleIsOnVerticalAxis(handle)) {
      handleSize = {self.computedSize.width, kHandleSize.height};
    } else if (_useInteractionHandle && handle == DELayerHandleAddInteraction) {
      handleSize = kAddInteractionHandleSize;
    }
    handleView.frame = (CGRect) {{p.x - handleSize.width / 2, p.y - handleSize.height / 2}, handleSize};

    if (layerHandleIsOnEdge(handle)) {
      // rotate only if is an edge handle
      handleView.frameRotation = angle * 180.0 / M_PI;

      // find handle on which to set the origin
      CGRect correctedFrame = handleView.frame;

      DELayerHandle originHandle;
      CGFloat offsetX = 0;
      CGFloat offsetY = 0;

      // We want to ensure that the handles maintain their rotation and lie along the bounding box exactly,
      // even as the layer rotates. originHandle determines which corner the that the edge handle origin will
      // be constrained to. The offsetX and offsetY make sure that the middle of the short edge of the edge
      // handle frame lies exactly on the corner of the bounding box.
      if (handle == DELayerHandleTopCenter) {
        originHandle = DELayerHandleTopLeft;
        offsetX = -1 * handleSize.height / 2 * sin(angle);
        offsetY = handleSize.height / 2 * cos(angle);
      } else if (handle == DELayerHandleMidLeft) {
        originHandle = DELayerHandleTopLeft;
        offsetX = handleSize.width / 2 * cos(angle);
        offsetY = handleSize.width / 2 * sin(angle);
      } else if (handle == DELayerHandleMidRight) {
        originHandle = DELayerHandleTopRight;
        offsetX = handleSize.width / 2 * cos(angle);
        offsetY = handleSize.width / 2 * sin(angle);
      } else if (handle == DELayerHandleBottomCenter) {
        originHandle = DELayerHandleBottomLeft;
        offsetX = -1 * handleSize.height / 2 * sin(angle);
        offsetY = handleSize.height / 2 * cos(angle);
      } else {
        originHandle = handle;
        DEReportMustFix(@"Handle is not on the horizontal or vertical axes");
      }
      const CGPoint newOrigin = [_boundingRectInfo boundingRectPositionForHandle:originHandle rect:normalizedRect];
      correctedFrame.origin.x = newOrigin.x - offsetX;
      correctedFrame.origin.y = newOrigin.y - offsetY;
      handleView.frame = correctedFrame;
    }

    const CGPoint localCenter = [handleView.layer convertPoint:center fromLayer:self.layer];
    _rotateRecognizers[handle].centerPoint = localCenter;
    _resizeRecognizers[handle].direction = directions[handle];
  }
}

- (void)_invalidateActiveAppearance
{
  _needsActiveAppearanceUpdated = YES;
  [self setNeedsLayout];
}

- (void)_updateActiveAppearance
{
  _border.hidden = _editingText;

  // Use an "invisible image" when we do not want to show instead of hiding to preserve interactions.
  NSImage *const invisibleHandleImage = [self.class bundleImageNamed:@"InvisibleHandle"];
  NSImage *handleImage = nil;
  NSImage *interactionImage = nil;
  if (!_active || _interactiveHandle != DELayerHandleAny || _beingDragged || _editingText) {
    handleImage = invisibleHandleImage;
    interactionImage = invisibleHandleImage;
  } else {
    handleImage = [self.class bundleImageNamed:@"Handle"];
    interactionImage = [self.class bundleImageNamed:@"AddInteraction"];
  }
  for (const auto &handle : _handles) {
    if (layerHandleIsOnEdge(handle.cursorIndex)) {
      handle.image = invisibleHandleImage;
    } else if (_useInteractionHandle && handle.cursorIndex == DELayerHandleAddInteraction) {
      handle.image = interactionImage;
    } else {
      handle.image = handleImage;
    }
  }
  if (_hideOnDrag && _beingDragged) {
    _border.borderColor = [NSColor clearColor].CGColor;
  } else {
    _border.borderColor = (_borderColor ?: [NSColor fbeCanvasLayerBorderColor]).CGColor;
  }
}

- (CGSize)computedSize
{
  return _boundingRectInfo.transformedNormalizedBoundingRect.size;
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return self.computedSize;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
