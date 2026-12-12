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

#import "DESimpleMouseDownGestureRecognizer.h"

#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DESimpleClickGestureRecognizer.h>

@implementation DESimpleMouseDownGestureRecognizer {
  CGPoint _windowLocation;
}

- (void)mouseDown:(NSEvent *)event
{
  _windowLocation = event.locationInWindow;

  // Set state before calling super so the logging in DELoggableGestureRecognizer captures the correct state
  if (self.state == NSGestureRecognizerStatePossible) {
    self.state = NSGestureRecognizerStateBegan;
  }

  [super mouseDown:event];
}

- (void)mouseDragged:(NSEvent *)event
{
  _windowLocation = event.locationInWindow;
  [super mouseDragged:event];
}

- (void)mouseUp:(NSEvent *)event
{
  _windowLocation = event.locationInWindow;

  if (self.state == NSGestureRecognizerStateBegan || self.state == NSGestureRecognizerStateChanged) {
    self.state = NSGestureRecognizerStateRecognized;
  }

  [super mouseUp:event];
}

- (NSPoint)locationInView:(NSView *)view
{
  return view ? [view convertPoint:_windowLocation fromView:nil] : _windowLocation;
}

/**
 * Handles magnification (pinch-to-zoom) events.
 *
 * When the user performs a magnify gesture (e.g., trackpad pinch), this recognizer
 * must immediately fail to allow the magnify event to propagate to the DEScrollView.
 * Without this, the recognizer can remain in NSGestureRecognizerStatePossible and block
 * the scroll view's magnifyEvent: from being called, causing the zoom to get "stuck".
 *
 * This fix addresses the zoom bug where zooming would intermittently get stuck
 * when interacting with patch ports (DEPatchPortView).
 */
- (void)magnifyWithEvent:(NSEvent *)event
{
  // Fail the gesture to allow magnify events to propagate to the scroll view
  if (self.state != NSGestureRecognizerStateFailed) {
    self.state = NSGestureRecognizerStateFailed;
  }

  [super magnifyWithEvent:event];
}

- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)preventedGestureRecognizer
{
  BOOL prevented = [preventedGestureRecognizer isKindOfClass:[DESimpleMouseDownGestureRecognizer class]] ||
    [preventedGestureRecognizer isKindOfClass:[DESimpleClickGestureRecognizer class]];
  [self
    log:[NSString stringWithFormat:@"canPreventGestureRecognizer: %@ - %@", @(prevented), preventedGestureRecognizer]];
  return prevented;
}

@end
