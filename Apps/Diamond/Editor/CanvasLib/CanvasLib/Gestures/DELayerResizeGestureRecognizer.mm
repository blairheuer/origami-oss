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

#import "DELayerResizeGestureRecognizer.h"

#import <Carbon/Carbon.h>
#import <EditorLib/DELayout.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>

@implementation DELayerResizeGestureRecognizer {
  CGPoint _currentWindowPoint;
  CGPoint _initialWindowPoint;
  CGPoint _direction;
  BOOL _framesValid;
  CGRect _currentFrame;
  CGRect _currentAspectRatioFrame;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (!self) {
    return nil;
  }

  _currentWindowPoint = CGPointZero;
  _zoomScale = 1.;

  return self;
}

- (void)reset
{
  [super reset];
  _currentWindowPoint = CGPointZero;
  _initialWindowPoint = CGPointZero;
  _sizeOffset = CGSizeZero;
  _maintainAspectRatio = NO;
  [self invalidateCurrentFrames];
}

#pragma mark - Current Frame Methods

- (CGRect)currentFrame
{
  if (!_framesValid) {
    [self calculateCurrentFrames];
  }
  return _currentFrame;
}

- (CGRect)currentAspectRatioFrame
{
  if (!_framesValid) {
    [self calculateCurrentFrames];
  }
  return _currentAspectRatioFrame;
}

- (void)invalidateCurrentFrames
{
  _framesValid = NO;
}

- (void)calculateCurrentFrames
{
  // Calculate which point we should 'anchor' this frame when resizing
  // If we start resizing from the bottom we want the frame to anchor to the top center {0.5, 0}
  // If we start resizing from the bottom-right we want the frame to anchor to the top-left {0,0}
  // We don't need to flip the Y anchor with (1 - anchor) as window coordinates have a bottom-left origin
  CGPoint pointToAnchor = {1 - (_direction.x + 0.5 * (1 - _direction.x)), (_direction.y + 0.5 * (1 - _direction.y))};

  CGSize sizeOffset = CGPointDifference(_currentWindowPoint, _initialWindowPoint);
  // Ensure that no matter our direction, moving down or right increases size and up or left
  // decreaaes it
  sizeOffset = (CGSize) {
    sizeOffset.width * _direction.x,
    sizeOffset.height * -_direction.y // Multiply by -1 to convert from silly mac coordinate system
  };
  sizeOffset = {
    .width = sizeOffset.width / _zoomScale,
    .height = sizeOffset.height / _zoomScale,
  };

  CGSize newSize = CGSizeAdd(_initialFrame.size, sizeOffset);

  CGRect newFrame = (CGRect) {_initialFrame.origin -
                                (CGPoint) {sizeOffset.width * pointToAnchor.x, sizeOffset.height * pointToAnchor.y},
                              newSize};

  // Handle horiz / vertical only handles by resetting the axis that's not being modified
  if (_direction.x == 0.0) {
    // Reset X axis
    newFrame.origin.x = _initialFrame.origin.x;
    newFrame.size.width = _initialFrame.size.width;
  } else if (_direction.y == 0.0) {
    // Reset Y axis
    newFrame.origin.y = _initialFrame.origin.y;
    newFrame.size.height = _initialFrame.size.height;
  }

  _currentFrame = CGRectStandardize(newFrame);

  CGFloat widthRatio = NSWidth(newFrame) / NSWidth(_initialFrame);
  CGFloat heightRatio = NSHeight(newFrame) / NSHeight(_initialFrame);

  CGFloat ratio;
  if (_direction.x == 0.0) {
    ratio = heightRatio;
  } else if (_direction.y == 0.0) {
    ratio = widthRatio;
  } else {
    ratio = MIN(widthRatio, heightRatio);
  }

  CGSize newRectSize = (CGSize) {NSWidth(_initialFrame) * ratio, NSHeight(_initialFrame) * ratio};

  // We want to make sure the smaller rect hugs the opposite corner than the one we are resizing from so the opposite
  // corner stays anchored during resizing
  CGPoint newRectOrigin = (CGPoint) {
    NSMinX(newFrame) - ((pointToAnchor.x * (NSWidth(newFrame) - newRectSize.width)) * _direction.x),
    NSMinY(newFrame) - ((pointToAnchor.y * (NSHeight(newFrame) - newRectSize.height)) * -_direction.y),
  };

  // If we are resizing just horizontally or vertically we want to keep the frame centered on the fixed axis
  // This is the same resizing behavior that Keynote uses when aspect resizing on one axis
  if (_direction.x == 0.0) {
    // Reset X axis
    newRectOrigin.x -= (newRectSize.width - newFrame.size.width) / 2;
  } else if (_direction.y == 0.0) {
    // Reset Y axis
    newRectOrigin.y -= (newRectSize.height - newFrame.size.height) / 2;
  }
  newFrame = (CGRect) {newRectOrigin, newRectSize};
  _currentAspectRatioFrame = CGRectStandardize(newFrame);
  _framesValid = YES;
}

#pragma mark - Interaction Events

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  _initialWindowPoint = event.locationInWindow;
  _currentWindowPoint = event.locationInWindow;
  _sizeOffset = CGSizeZero;
  _maintainAspectRatio = [self shiftDownInEvent:event];
  [self invalidateCurrentFrames];
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  _currentWindowPoint = event.locationInWindow;
  _sizeOffset =
    CGSizeMake(_currentWindowPoint.x - _initialWindowPoint.x, _currentWindowPoint.y - _initialWindowPoint.y);
  [self invalidateCurrentFrames];
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  _currentWindowPoint = event.locationInWindow;
  _sizeOffset =
    CGSizeMake(_currentWindowPoint.x - _initialWindowPoint.x, _currentWindowPoint.y - _initialWindowPoint.y);
  [self invalidateCurrentFrames];
}

- (BOOL)shiftDownInEvent:(NSEvent *)event
{
  NSEventModifierFlags flags = event.modifierFlags;
  return (flags & NSEventModifierFlagShift) != 0;
}

- (void)flagsChanged:(NSEvent *)event
{
  // Notify when modifier flags change so we can handle different resizing functionality based on modifier keys
  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    _maintainAspectRatio = [self shiftDownInEvent:event];
    [self invalidateCurrentFrames];
  }
}

- (void)keyUp:(NSEvent *)event
{
  [super keyUp:event];
  if ([event keyCode] == kVK_Escape) {
    self.enabled = NO;
    dispatch_async(dispatch_get_main_queue(), ^{
      self.enabled = YES;
    });
  }
}

@end
