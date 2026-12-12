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

#import "DEPatchGraphRightClickGestureRecognizer.h"

#import <Utils/NSEvent+DAdditions.h>

@implementation DEPatchGraphRightClickGestureRecognizer

- (void)rightMouseUp:(NSEvent *)event
{
  [super rightMouseUp:event];
  if (self.state == NSGestureRecognizerStatePossible) {
    self.state = NSGestureRecognizerStateRecognized;
  } else {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  // Allow control click to simulate right click for gestures
  if (self.state == NSGestureRecognizerStatePossible && event.controlIsDown) {
    self.state = NSGestureRecognizerStateRecognized;
  } else {
    self.state = NSGestureRecognizerStateFailed;
  }
}

- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)preventedGestureRecognizer
{
  return YES;
}

- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  return NO;
}

- (BOOL)shouldRequireFailureOfGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  return NO;
}

@end
