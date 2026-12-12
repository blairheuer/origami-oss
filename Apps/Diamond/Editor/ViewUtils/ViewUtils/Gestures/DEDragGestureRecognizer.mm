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

#import "DEDragGestureRecognizer.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>

@implementation DEDragGestureRecognizer {
  CGPoint _beginLocation;
  CGPoint _translation;
  CGPoint _previousTranslation;
  CGPoint _velocity;
  NSTimeInterval _lastMovementTime;
  BOOL _waiting;

  NSTimer *_beginGestureTimer;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (!self) {
    return nil;
  }

  _beginAfterPressDuration = 1.0;
  _beginAfterMinimumMovement = 0;

  _translation = CGPointZero;
  _previousTranslation = CGPointZero;
  _velocity = CGPointZero;

  self.delaysPrimaryMouseButtonEvents = YES;

  return self;
}

- (CGPoint)translationInView:(NSView *)view
{
  return _translation;
}

- (CGPoint)previousTranslationInView:(NSView *)view
{
  return _previousTranslation;
}

- (void)setTranslation:(CGPoint)translation inView:(NSView *)view
{
  _velocity = CGPointZero;
  _translation = translation;
  _previousTranslation = translation;
}

- (BOOL)_translate:(CGPoint)translation withEvent:(NSEvent *)event
{
  const NSTimeInterval timeDiff = event.timestamp - _lastMovementTime;

  if (!CGPointEqualToPoint(translation, CGPointZero) && timeDiff > 0) {
    _previousTranslation = _translation;
    _translation = translation;
    _velocity.x = translation.x / timeDiff;
    _velocity.y = translation.y / timeDiff;
    _lastMovementTime = event.timestamp;
    return YES;
  } else {
    return NO;
  }
}

- (void)reset
{
  _translation = CGPointZero;
  _velocity = CGPointZero;

  [self _cancelWaiting];
  [super reset];
}

- (CGPoint)velocityInView:(NSView *)view
{
  return _velocity;
}

- (void)_cancelWaiting
{
  if (_waiting) {
    _waiting = NO;
    [_beginGestureTimer invalidate];
    _beginGestureTimer = nil;
  }
}

- (void)_beginGesture
{
  _waiting = NO;
  if (self.state == NSGestureRecognizerStatePossible) {
    if (self.view) {
      self.state = NSGestureRecognizerStateBegan;
    } else {
      self.state = NSGestureRecognizerStateFailed;
    }
  }
}

- (CGPoint)beginLocationInView:(NSView *)view
{
  return [self _location:_beginLocation inView:view];
}

- (CGPoint)locationInView:(NSView *)view
{
  CGPoint currentLocation = _beginLocation + _translation;
  return [self _location:currentLocation inView:view];
}

- (CGPoint)_location:(CGPoint)location inView:(NSView *)view
{
  return [self.view convertPoint:location toView:view];
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  // Start timer for automatically beginning after minimum duration, if one specified.
  if (!_waiting && _beginAfterPressDuration > 0 && self.state == NSGestureRecognizerStatePossible) {
    _beginLocation = [self.view convertPoint:event.locationInWindow fromView:nil];
    _waiting = YES;
    _beginGestureTimer = [NSTimer timerWithTimeInterval:_beginAfterPressDuration
                                                 target:self
                                               selector:@selector(_beginGesture)
                                               userInfo:nil
                                                repeats:NO];
    [NSRunLoop.currentRunLoop addTimer:_beginGestureTimer forMode:NSRunLoopCommonModes];
  }
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  const CGPoint currentLocation = [self.view convertPoint:event.locationInWindow fromView:nil];
  const CGPoint translation = currentLocation - _beginLocation;

  if (self.state == NSGestureRecognizerStatePossible) {
    // Check if we have moved enough to consider the drag to have begun.
    const CGFloat distance = CGPointDistance(currentLocation, _beginLocation);
    if (distance >= _beginAfterMinimumMovement) {
      _lastMovementTime = event.timestamp;
      [self setTranslation:translation inView:self.view];
      self.state = NSGestureRecognizerStateBegan;
    }
  } else if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    if ([self _translate:translation withEvent:event]) {
      self.state = NSGestureRecognizerStateChanged;
    }
  } else {
    DEReportMustFix(@"Unconsidered state: %@", self);
  }
}

- (void)magnifyWithEvent:(NSEvent *)event
{
  // Fail the gesture to allow magnify events to propagate to the scroll view
  if (self.state != NSGestureRecognizerStateFailed) {
    self.state = NSGestureRecognizerStateFailed;
  }
  [super magnifyWithEvent:event];
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    CGPoint translation = [self translationForEvent:event];
    [self _translate:translation withEvent:event];
    self.state = NSGestureRecognizerStateEnded;
  } else {
    self.state = NSGestureRecognizerStateFailed;
    [self _cancelWaiting];
  }
}

- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)preventedGestureRecognizer
{
  return YES;
}

- (CGPoint)translationForEvent:(NSEvent *)event
{
  return CGPointMake(event.deltaX, event.deltaY);
}

@end
