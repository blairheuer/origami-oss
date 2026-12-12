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

#import "DEValueScrubbingGestureRecognizer.h"

#import <Log/DLog.h>
#import <Utils/CGGeometry+DAdditions.h>

@implementation DEValueScrubbingGestureRecognizer {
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

  _minimumPressDuration = 0.18;
  _allowableMovement = (CGSize) {20, 20};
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

- (BOOL)_translate:(CGPoint)delta withEvent:(NSEvent *)event
{
  const NSTimeInterval timeDiff = event.timestamp - _lastMovementTime;

  if (!CGPointEqualToPoint(delta, CGPointZero) && timeDiff > 0) {
    _previousTranslation = _translation;
    _translation.x += delta.x;
    _translation.y += delta.y;
    _velocity.x = delta.x / timeDiff;
    _velocity.y = delta.y / timeDiff;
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
  _initialValue = nil;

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

- (CGPoint)locationInView:(NSView *)view
{
  return [super locationInView:view];
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  // Start counting up until we hit our necessary press time
  if (!_waiting && self.state == NSGestureRecognizerStatePossible) {
    _beginLocation = [self locationInView:self.view];
    _waiting = YES;
    _beginGestureTimer = [NSTimer timerWithTimeInterval:self.minimumPressDuration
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
  CGPoint translation = [self translationForEvent:event];

  if (self.state == NSGestureRecognizerStatePossible) {
    // We're waiting for the minimumPressDuration to elapse
    const CGPoint offsetFromBegin = [self locationInView:self.view] - _beginLocation;
    if (fabs(offsetFromBegin.x) > _allowableMovement.width || fabs(offsetFromBegin.y) > _allowableMovement.height) {
      self.state = NSGestureRecognizerStateFailed;
    } else {
      _lastMovementTime = event.timestamp;
      [self setTranslation:translation inView:self.view];
    }
  } else if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    // Duration has elapsed, we're free to interpret movement as panning
    if ([self _translate:translation withEvent:event]) {
      self.state = NSGestureRecognizerStateChanged;
    }
  }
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

- (void)dealloc
{
  [self _cancelWaiting];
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
