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

#import "DESimpleClickGestureRecognizer.h"

#import <EditorUtils/DEGestureUtils.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>

@implementation DESimpleClickGestureRecognizer {
  CGPoint _initialWindowLocation;
  CGPoint _windowLocation;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  _initialWindowLocation = event.locationInWindow;
  _windowLocation = _initialWindowLocation;
  self.state = NSGestureRecognizerStatePossible;
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  _windowLocation = event.locationInWindow;
  if (CGPointDistance(_windowLocation, _initialWindowLocation) > self.allowableMovement) {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  _windowLocation = event.locationInWindow;
  // If we haven't already failed and we are still within our range then this gesture has been recognized
  if (self.state != NSGestureRecognizerStateFailed &&
      CGPointDistance(_windowLocation, _initialWindowLocation) < self.allowableMovement) {
    self.state = NSGestureRecognizerStateRecognized;
  }
}

- (NSPoint)locationInView:(NSView *)view
{
  return view ? [view convertPoint:_windowLocation fromView:nil] : _windowLocation;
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

- (CGFloat)allowableMovement
{
  return allowedMovementForValidGesture();
}

@end
