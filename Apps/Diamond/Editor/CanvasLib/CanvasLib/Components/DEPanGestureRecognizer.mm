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

#import "DEPanGestureRecognizer.h"

#import <Carbon/Carbon.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEGestureLogging.h>
#import <perflogger/c_api/qpl.h>

// The minimum a user has to move across the canvas before a drag is registered.
// This is zoom-agnostic.
static const CGFloat dragThreshold = 6.;

@implementation DEPanGestureRecognizer

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (!self) {
    return nil;
  }

  _beginsOnMouseDown = NO;
  _zoom = 1.;

  return self;
}

- (void)setSpaceDown:(BOOL)spaceDown
{
  _spaceDown = spaceDown;
}

- (void)keyDown:(NSEvent *)event
{
  if ([event keyCode] == kVK_Escape) {
    self.state = NSGestureRecognizerStateCancelled;
  } else if ([event keyCode] == kVK_Space) {
    self.spaceDown = YES;
  }

  [super keyDown:event];
}

- (void)keyUp:(NSEvent *)event
{
  if ([event keyCode] == kVK_Space) {
    _spaceDown = NO;
  }

  [super keyUp:event];
}

/**
 * Sets state directly with logging, bypassing the threshold logic in setState:.
 * Used internally after threshold conditions have been evaluated.
 */
- (void)setActualState:(NSGestureRecognizerState)state
{
  [self log:[NSString
              stringWithFormat:@"setActualState: %@ to %@, spaceDown: %@", @(self.state), @(state), @(self.spaceDown)]];
  [super setState:state];
}

- (void)setState:(NSGestureRecognizerState)state
{
  _currentFrameBeginTime = QPLGetTimestamp();

  if (_beginsOnMouseDown && (state == NSGestureRecognizerStatePossible)) {
    if (CGRectContainsPoint(self.view.bounds, [self locationInView:self.view])) {
      [self setActualState:NSGestureRecognizerStateBegan];
      return;
    }
  }

  if (state == NSGestureRecognizerStateBegan) {
    _spaceDown = NO;

    if (!_beginsOnMouseDown) {
      const CGPoint translation = [self translationInView:self.view];
      // Normalize the translation based on zoom level.
      const CGFloat normalizedTranslation = _zoom * CGMagnitude(translation);
      if (normalizedTranslation < dragThreshold) {
        [self setActualState:NSGestureRecognizerStatePossible];
        return;
      }
    }
  }

  [self setActualState:state];
}

@end
