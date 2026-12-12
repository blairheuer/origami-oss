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

#import "DEButton.h"

@implementation DEButton {
  BOOL _mouseTracking;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  [self addTrackingArea:[[NSTrackingArea alloc]
                          initWithRect:CGRectZero
                               options:(NSTrackingActiveAlways | NSTrackingInVisibleRect |
                                        NSTrackingMouseEnteredAndExited | NSTrackingEnabledDuringMouseDrag)
                                 owner:self
                              userInfo:nil]];

  return self;
}

#pragma mark - Event Handling

- (BOOL)acceptsFirstResponder
{
  return self.enabled;
}

/**
 Clicking inside the control makes the app active and we get a mouse-down.
 */
- (BOOL)acceptsFirstMouse:(NSEvent *)event
{
  return self.enabled;
}

/**
 If keys are pressed when using the mouse we need to discard them.
 This is done by pretending we've handled them.
 https://developer.apple.com/library/content/documentation/Cocoa/Conceptual/EventOverview/HandlingMouseEvents/HandlingMouseEvents.html

 For arrow keys we can call -performKeyEquivalents: from -keyDown: and there are NSResponder selectors we can implement.
 But for spacebar, there isn't a corresponding selector. So we have to handle it manually.
 */
- (void)keyDown:(NSEvent *)event
{
  if (!self.enabled) {
    [super keyDown:event];
    return;
  }

  if (!_mouseTracking) {
    if ([[event charactersIgnoringModifiers] isEqualToString:@" "]) {
      [self sendActionsForControlEvent:DEControlEventKeyDown];
    } else {
      [self interpretKeyEvents:@[ event ]];
    }
  }
}

/**
 NSResponder's implementation forwards methods up the responder chain if the receiver doesn't handle them. If they're
 not handled, it beeps.

 The docs for NSTextInputClient specify that it's ok to have implementations of this that do not forward up the chain.
 For buttons we're not forwarding unhandled methods up the chain, we're only beeping.

 If, for example, the button is first responder and the user hits the "Enter" key, we don't want -insertNewLine: sent
 up the responder chain. In the case of the Inspector, one of the view controllers steals keyboard focus on
 -insertNewLine:
 */
- (void)doCommandBySelector:(SEL)selector
{
  if ([self respondsToSelector:selector]) {
    [super doCommandBySelector:selector];
  } else {
    NSBeep();
  }
}

- (void)cancelOperation:(id)sender
{
  [self.window makeFirstResponder:nil];
}

- (void)keyUp:(NSEvent *)event
{
  if (!self.enabled) {
    [super keyDown:event];
    return;
  }

  if (!_mouseTracking) {
    NSString *key = [event charactersIgnoringModifiers];
    if ([key isEqualToString:@" "]) {
      [self sendActionsForControlEvent:DEControlEventKeyUp];
    }
  }
}

- (void)insertTab:(id)sender
{
  [self.window selectNextKeyView:self];
}

- (void)insertBacktab:(id)sender
{
  [self.window selectPreviousKeyView:self];
}

- (void)mouseDown:(NSEvent *)event
{
  if (!self.enabled) {
    [super mouseDown:event];
    return;
  }
  _mouseTracking = YES;
  self.highlighted = !self.highlighted;
  [self sendActionsForControlEvent:DEControlEventMouseDown];
}

// If we're disabled we still reset state, we may have been disabled after a mouseDown event
- (void)mouseUp:(NSEvent *)event
{
  BOOL highlighted = self.highlighted;
  self.highlighted = NO;

  if (!self.enabled) {
    [super mouseUp:event];
    return;
  }

  if (highlighted) {
    [self sendActionsForControlEvent:DEControlEventMouseUpInside];
  } else {
    [self sendActionsForControlEvent:DEControlEventMouseUpOutside];
  }
  _mouseTracking = NO;
}

- (void)mouseEntered:(NSEvent *)event
{
  if (!self.enabled) {
    [super mouseEntered:event];
    return;
  }

  _mouseHover = YES;
  if (_mouseTracking) {
    self.highlighted = YES;
  }
  [self setNeedsDisplay:YES];
}

// We still reset state if disabled or no
- (void)mouseExited:(NSEvent *)event
{
  _mouseHover = NO;
  if (_mouseTracking) {
    self.highlighted = NO;
  }
  [self setNeedsDisplay:YES];

  if (!self.enabled) {
    [super mouseExited:event];
  }
}

#pragma mark - Misc

- (void)cancelMouseTracking
{
  _mouseHover = NO;
  _mouseTracking = NO;
}

@end
