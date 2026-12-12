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

#import "DECanvasClickGestureRecognizer.h"

#import <EditorLib/DEPanGestureRecognizer.h>
#import <EditorUtils/DEGestureUtils.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>

// This value is based on empirical testing.
static const NSTimeInterval DECanvasClickGestureRecognizerClickTimeout = 0.33;

@implementation DECanvasClickGestureRecognizer {
  CGPoint _initialWindowLocation;
  CGPoint _windowLocation;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  _initialWindowLocation = event.locationInWindow;
  _windowLocation = _initialWindowLocation;
  self.state = NSGestureRecognizerStateBegan;

  // schedule a timeout, if the mouse is down for too long, cancel the gesture.
  [self performSelector:@selector(tooSlow:) withObject:nil afterDelay:DECanvasClickGestureRecognizerClickTimeout];
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  // Sometimes we get mouseDragged: without getting a mouseDown: because reset
  // is not called by AppKit soon enough (it calls it async)
  // This snippet begins recognizing in that case
  if (self.state == NSGestureRecognizerStatePossible) {
    _initialWindowLocation = event.locationInWindow;
    _windowLocation = _initialWindowLocation;
    self.state = NSGestureRecognizerStateBegan;
    return;
  }

  _windowLocation = event.locationInWindow;
  CGFloat distance = CGPointDistance(_windowLocation, _initialWindowLocation);
  if (distance > self.allowableMovement) {
    if (self.state == NSGestureRecognizerStateBegan) {
      self.state = NSGestureRecognizerStateFailed;
      [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(tooSlow:) object:nil];
    }
  }
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  if (self.state == NSGestureRecognizerStateBegan &&
      CGPointDistance(_windowLocation, _initialWindowLocation) < self.allowableMovement) {
    self.state = NSGestureRecognizerStateEnded;
  } else {
    // Sometimes we get a mouseUp: without a mouseDown: or mouseDragged: because reset
    // is not called by AppKit soon enougth (it calls it async)
    // This snippet completes the gesture in one go in that case.
    if (self.state == NSGestureRecognizerStatePossible) {
      _initialWindowLocation = event.locationInWindow;
      _windowLocation = _initialWindowLocation;
      self.state = NSGestureRecognizerStateBegan;
      self.state = NSGestureRecognizerStateEnded;
    } else {
      self.state = NSGestureRecognizerStateFailed;
    }
  }

  [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(tooSlow:) object:nil];
}

- (void)tooSlow:(id)sender
{
  if (self.state == NSGestureRecognizerStateBegan) {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (void)dealloc
{
  [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(tooSlow:) object:nil];
}

// Make sure that we don't stop double-clicks from firing
- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)preventedGestureRecognizer
{
  if ([preventedGestureRecognizer isKindOfClass:[NSClickGestureRecognizer class]]) {
    if (((NSClickGestureRecognizer *)preventedGestureRecognizer).numberOfClicksRequired > 1) {
      return NO;
    }
  } else if ([preventedGestureRecognizer isKindOfClass:[DEDoubleClickGestureRecognizer class]]) {
    return NO;
  }
  return YES;
}

- (BOOL)canBePreventedByGestureRecognizer:(NSGestureRecognizer *)preventingGestureRecognizer
{
  return ![preventingGestureRecognizer isKindOfClass:[DEPanGestureRecognizer class]];
}

- (void)reset
{
  [super reset];
  _initialWindowLocation = CGPointZero;
  _windowLocation = CGPointZero;
}

- (NSPoint)locationInView:(NSView *)view
{
  return view ? [view convertPoint:_windowLocation fromView:nil] : _windowLocation;
}

- (CGFloat)allowableMovement
{
  return allowedMovementForValidGesture();
}

@end
