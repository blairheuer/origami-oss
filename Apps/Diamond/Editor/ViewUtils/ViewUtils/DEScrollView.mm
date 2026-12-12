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

#import "DEScrollView.h"

#import <objc/runtime.h>

#import <ViewUtils/DEGestureLogging.h>
#import <diamond/utils/math.h>

static const NSScrollerStyle DEPreferredScrollerStyle = NSScrollerStyleOverlay;

static NSScrollerStyle preferredScrollerStyle(id self, SEL _cmd)
{
  return DEPreferredScrollerStyle;
}

static IMP orig_setScrollerStyle = nil;
static void setScrollerStyle(id self, SEL _cmd, NSScrollerStyle style)
{
  // Call old implementation but always with overlay style.
  void (*oldImp)(id self, SEL _cmd, NSScrollerStyle style) = (void (*)(id, SEL, NSScrollerStyle))orig_setScrollerStyle;
  oldImp(self, _cmd, DEPreferredScrollerStyle);
}

@implementation DEScrollView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  _scrollEnabled = YES;
  return self;
}

+ (void)disableLegacyScrollStyle
{
  Method preferredScrollerStyleMethod = class_getClassMethod([NSScroller class], @selector(preferredScrollerStyle));
  method_setImplementation(preferredScrollerStyleMethod, (IMP)preferredScrollerStyle);

  Method setScrollerStyleMethod = class_getInstanceMethod([NSScrollView class], @selector(setScrollerStyle:));
  orig_setScrollerStyle = method_setImplementation(setScrollerStyleMethod, (IMP)setScrollerStyle);
}

- (void)scrollToPosition:(CGPoint)position
{
  [self.contentView scrollToPoint:position];
  [self reflectScrolledClipView:self.contentView];
}

#pragma mark - Gesture Logging (Debug)

/**
 * Logs magnification events to help debug zoom issues.
 * Captures event phase, magnification value, and gesture recognizer state.
 */
- (void)magnifyWithEvent:(NSEvent *)event
{
  [self
    logGesture:
      [NSString
        stringWithFormat:
          @"magnifyWithEvent: phase=%ld, magnification=%f, allowsMagnification=%d, documentView=%@, gestureRecognizers=%@",
          (long)event.phase,
          event.magnification,
          self.allowsMagnification,
          self.documentView.className,
          self.gestureRecognizers]];
  [super magnifyWithEvent:event];
}

- (void)setMagnification:(CGFloat)magnification
{
  [self logGesture:[NSString stringWithFormat:@"setMagnification: %f -> %f", self.magnification, magnification]];
  [super setMagnification:magnification];
}

- (void)setMagnification:(CGFloat)magnification centeredAtPoint:(NSPoint)point
{
  [self
    logGesture:[NSString
                 stringWithFormat:@"setMagnification:centeredAtPoint %f at (%f, %f)", magnification, point.x, point.y]];
  [super setMagnification:magnification centeredAtPoint:point];
}

- (void)logGesture:(NSString *)text
{
  DELogGestureForView(self, text, nil);
}

- (void)scrollWheel:(NSEvent *)theEvent
{
  if (!_scrollEnabled) {
    return;
  }
  if (self.allowsMagnification && theEvent.modifierFlags & NSEventModifierFlagCommand) {
    const BOOL supportsMomentum =
      (([theEvent momentumPhase] != NSEventPhaseNone) || [theEvent phase] != NSEventPhaseNone);
    CGFloat step = supportsMomentum ? 0.05 : 0.2;

    CGFloat magnification = self.magnification;
    if (!diamond::math::FloatIsZero(theEvent.scrollingDeltaY)) {
      step = theEvent.scrollingDeltaY < 0 ? step : -step;
      step = _invertedZoomDirection ? -step : step;
      magnification *= (1. + step);
    }

    NSPoint point = [self.documentView convertPoint:[theEvent locationInWindow] fromView:nil];
    [self setMagnification:magnification centeredAtPoint:point];
    [[NSNotificationCenter defaultCenter] postNotificationName:NSScrollViewDidEndLiveMagnifyNotification object:self];
  } else {
    [super scrollWheel:theEvent];
  }
}

@end
