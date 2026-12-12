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

#import "DESpaceDraggingGestureRecognizer.h"

#import <Utils/CGGeometry+DAdditions.h>

@implementation DESpaceDraggingGestureRecognizer {
  id _spaceEventTap;

  BOOL _spaceDown;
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

  __weak __typeof__(self) weakSelf = self;
  _spaceEventTap = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown | NSEventMaskKeyUp
                                                         handler:^NSEvent *(NSEvent *e) {
                                                           __typeof__(self) strongSelf = weakSelf;
                                                           if (!strongSelf) {
                                                             return e;
                                                           }

                                                           BOOL isSpace =
                                                             [e.charactersIgnoringModifiers isEqualToString:@" "];
                                                           if (isSpace) {
                                                             [strongSelf setSpaceDown:(e.type == NSEventTypeKeyDown)];
                                                           }

                                                           return e;
                                                         }];

  return self;
}

- (void)setSpaceDown:(BOOL)spaceDown
{
  _spaceDown = spaceDown;
  [self log:[NSString stringWithFormat:@"setSpaceDown"]];
}

- (void)dealloc
{
  [NSEvent removeMonitor:_spaceEventTap];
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

- (NSPoint)translationInView:(NSView *)view
{
  // return [self.view convertPoint:_translation toView:view];
  return _translation;
}

- (void)mouseDown:(NSEvent *)e
{
  // If space is down, clicking the mouse should always begin the drag gesture.
  // If space is NOT down, fail immediately. This is critical for preventing
  // other gesture recognizers from being blocked indefinitely. Previously,
  // this recognizer would stay in NSGestureRecognizerStatePossible and never
  // fail, blocking events (including magnify events) from reaching the scroll view,
  // which caused the zoom to get stuck.
  if (self.view && _spaceDown) {
    self.state = NSGestureRecognizerStateBegan;
    _velocity = CGPointZero;
    _translation = CGPointZero;
    _lastMovementTime = e.timestamp;
    _previousPointInWindow = [e locationInWindow];
  } else if (self.state != NSGestureRecognizerStateFailed) {
    self.state = NSGestureRecognizerStateFailed;
  }

  [super mouseDown:e];
}

- (void)mouseDragged:(NSEvent *)e
{
  CGPoint location = [e locationInWindow];
  CGPoint translation = location - _previousPointInWindow;

  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    if ([self _translate:translation withEvent:e]) {
      _lastMovementTime = e.timestamp;
      self.state = NSGestureRecognizerStateChanged;
    }
  }
  _previousPointInWindow = location;

  [super mouseDragged:e];
}

- (void)mouseUp:(NSEvent *)e
{
  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    self.state = NSGestureRecognizerStateEnded;
  }
  [super mouseUp:e];
}

/**
 * Returns whether the gesture can currently be recognized (i.e., space bar is down).
 *
 * This allows callers to conditionally require other gesture recognizers to wait
 * for this recognizer to fail. If space is not down, there's no need to delay other
 * gestures, preventing them from being blocked indefinitely.
 *
 * @return YES if the space bar is currently pressed, NO otherwise.
 */
- (BOOL)gestureCanBeRecognized
{
  [self log:@"gestureCanBeRecognized"];
  return _spaceDown;
}

@end
