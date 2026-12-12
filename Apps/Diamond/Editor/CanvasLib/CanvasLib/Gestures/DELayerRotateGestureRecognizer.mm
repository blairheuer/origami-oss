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

#import "DELayerRotateGestureRecognizer.h"

#import <EditorLib/DELayout.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>

@implementation DELayerRotateGestureRecognizer {
  CGPoint _currentWindowPoint;
  CGPoint _initialWindowPoint;
  CGPoint _layerCenterPoint;
  CGFloat _originalMouseRotation;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (!self) {
    return nil;
  }

  _currentWindowPoint = CGPointZero;

  return self;
}

- (void)reset
{
  [super reset];
  _currentWindowPoint = CGPointZero;
  _initialWindowPoint = CGPointZero;
  _originalMouseRotation = 0;
  _layerCenterPoint = CGPointZero;
}

- (CGFloat)currentRotation
{
  CGPoint newFromCenter = _currentWindowPoint - _layerCenterPoint;
  CGFloat newRotation = atan2(-newFromCenter.y, newFromCenter.x);

  return newRotation - _originalMouseRotation;
}

- (void)mouseDown:(NSEvent *)event
{
  _currentWindowPoint = [event locationInWindow];
  [super mouseDown:event];
}

- (NSPoint)locationInView:(NSView *)view
{
  return view ? [view convertPoint:_currentWindowPoint fromView:nil] : _currentWindowPoint;
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  CGPoint windowPoint = [event locationInWindow];
  if (self.state == NSGestureRecognizerStatePossible) {
    _initialWindowPoint = windowPoint;
    _currentWindowPoint = windowPoint;
    _layerCenterPoint = [self.view.layer convertPoint:self.centerPoint toLayer:nil];
    CGPoint origFromCenter = _initialWindowPoint - _layerCenterPoint;
    _originalMouseRotation = atan2(origFromCenter.y, origFromCenter.x);
    self.state = NSGestureRecognizerStateBegan;
  } else {
    _currentWindowPoint = windowPoint;
    self.state = NSGestureRecognizerStateChanged;
  }
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  CGPoint windowPoint = [event locationInWindow];
  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    _currentWindowPoint = windowPoint;
    self.state = NSGestureRecognizerStateEnded;
  }
}

@end
