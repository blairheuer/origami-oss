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

#import "DEMiddleClickDraggingGestureRecognizer.h"

#import <Utils/CGGeometry+DAdditions.h>

@implementation DEMiddleClickDraggingGestureRecognizer {
  id _middleMouseEventTap;

  BOOL _middleClickDown;
  CGPoint _velocity;

  CGPoint _translation;
  CGPoint _previousPointInWindow;
  NSTimeInterval _lastMovementTime;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (!self) {
    return nil;
  }

  auto __weak weakSelf = self;
  _middleMouseEventTap =
    [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskOtherMouseDown | NSEventMaskOtherMouseUp
                                          handler:^NSEvent *(NSEvent *e) {
                                            auto strongSelf = weakSelf;
                                            if (!strongSelf || !strongSelf.view) {
                                              return e;
                                            }

                                            strongSelf->_middleClickDown = e.type == NSEventTypeOtherMouseDown;

                                            if (strongSelf->_middleClickDown) {
                                              strongSelf->_velocity = CGPointZero;
                                              strongSelf->_translation = CGPointZero;
                                              strongSelf->_lastMovementTime = e.timestamp;
                                              strongSelf->_previousPointInWindow = [e locationInWindow];
                                              strongSelf.state = NSGestureRecognizerStateBegan;
                                            } else if (strongSelf.state == NSGestureRecognizerStateBegan ||
                                                       strongSelf.state == NSGestureRecognizerStateChanged) {
                                              strongSelf->_previousPointInWindow = [e locationInWindow];
                                              strongSelf.state = NSGestureRecognizerStateEnded;
                                            } else {
                                              strongSelf.state = NSGestureRecognizerStateFailed;
                                            }

                                            return e;
                                          }];

  return self;
}

- (void)dealloc
{
  [NSEvent removeMonitor:_middleMouseEventTap];
}

- (void)reset
{
  [super reset];
  _middleClickDown = NO;
}

- (BOOL)_translate:(CGPoint)delta withEvent:(NSEvent *)event
{
  const NSTimeInterval timeDiff = event.timestamp - _lastMovementTime;

  if (!CGPointEqualToPoint(delta, CGPointZero) && timeDiff > 0) {
    _translation.x += delta.x;
    _translation.y += delta.y;
    _velocity.x = delta.x / timeDiff;
    _velocity.y = delta.y / timeDiff;
    return YES;
  } else {
    return NO;
  }
}

- (NSPoint)locationInView:(NSView *)view
{
  return view ? [view convertPoint:_previousPointInWindow fromView:nil] : _previousPointInWindow;
}

- (NSPoint)translationInView:(NSView *)view
{
  return _translation;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  if (self.state == NSGestureRecognizerStatePossible) {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (void)rightMouseDown:(NSEvent *)event
{
  [super rightMouseDown:event];
  if (self.state == NSGestureRecognizerStatePossible) {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (void)otherMouseDragged:(NSEvent *)e
{
  [super otherMouseDragged:e];
  CGPoint location = [e locationInWindow];
  CGPoint translation = location - _previousPointInWindow;

  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    if ([self _translate:translation withEvent:e]) {
      _lastMovementTime = e.timestamp;
      _previousPointInWindow = location;
      self.state = NSGestureRecognizerStateChanged;
    }
  }
  _previousPointInWindow = location;
}

@end
