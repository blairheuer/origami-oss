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

#import "DEConnectionDraggingGestureRecognizer.h"

#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DSetterDefines.h>
#import <perflogger/c_api/qpl.h>

@implementation DEConnectionDraggingGestureRecognizer {
  CGPoint _translation;
  CGPoint _previousPointInWindow;
  NSTimeInterval _lastMovementTime;
  CGPoint _beginLocation;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  return self;
}

- (void)setAllowEscapeToCancelGesture:(BOOL)allowEscapeToCancelGesture
{
  DSetterReturnIfSameValue(_allowEscapeToCancelGesture, allowEscapeToCancelGesture);
  _allowEscapeToCancelGesture = allowEscapeToCancelGesture;
  self.delaysKeyEvents = !allowEscapeToCancelGesture;
}

- (CGPoint)translation
{
  return _translation;
}

- (BOOL)_translate:(CGPoint)delta withEvent:(NSEvent *)event
{
  const NSTimeInterval timeDiff = event.timestamp - _lastMovementTime;

  if (!CGPointEqualToPoint(delta, CGPointZero) && timeDiff > 0) {
    _translation.x += delta.x;
    _translation.y += delta.y;
    return YES;
  } else {
    return NO;
  }
}

- (void)setState:(NSGestureRecognizerState)state
{
  _currentFrameBeginTime = QPLGetTimestamp();
  [super setState:state];
}

- (void)reset
{
  [super reset];
  _translation = CGPointZero;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  _previousPointInWindow = [event locationInWindow];
  _beginLocation = [self.view convertPoint:event.locationInWindow fromView:nil];
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  CGPoint location = [event locationInWindow];
  CGPoint translation = location - _previousPointInWindow;
  if (self.state == NSGestureRecognizerStatePossible) {
    _lastMovementTime = event.timestamp;
    _translation = translation;
    self.state = NSGestureRecognizerStateBegan;
  } else if ([self _translate:translation withEvent:event]) {
    self.state = NSGestureRecognizerStateChanged;
  }
  _previousPointInWindow = location;
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    self.state = NSGestureRecognizerStateEnded;
  } else {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (void)flagsChanged:(NSEvent *)event
{
  [super flagsChanged:event];
  if (self.state != NSGestureRecognizerStateEnded) {
    self.state = NSGestureRecognizerStateChanged;
  }
}

- (void)keyDown:(NSEvent *)event
{
  [super keyDown:event];
  if (!_allowEscapeToCancelGesture) {
    [super keyDown:event];
    return;
  }
  // If escape is pressed we should fail this gesture
  if (event.keyCode == 53 /* escape */) {
    self.state = NSGestureRecognizerStateCancelled;
  }
}

- (CGPoint)beginLocationInView:(NSView *)view
{
  return [self.view convertPoint:_beginLocation toView:view];
}

@end
