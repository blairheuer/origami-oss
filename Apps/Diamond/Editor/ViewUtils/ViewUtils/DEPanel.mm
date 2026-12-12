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

#import "DEPanel.h"

#import <diamond/utils/math.h>

static const CGFloat kDEPanelPopoverNudgeAmountY = 12.5;
static const CGFloat kDEPanelPopoverNudgeAmountX = kDEPanelPopoverNudgeAmountY + 1;

@implementation DEPanel {
  CGPoint _hostingWindowCenter;
  BOOL _skipNextClose;
}

- (instancetype)initWithContentViewController:(NSViewController *)contentViewController
{
  self = [DEPanel windowWithContentViewController:contentViewController];
  if (!self) {
    return nil;
  }

  self.movableByWindowBackground = YES;
  self.titleVisibility = NSWindowTitleHidden;
  self.titlebarAppearsTransparent = YES;
  self.styleMask |= NSWindowStyleMaskFullSizeContentView;

  [self standardWindowButton:NSWindowCloseButton].hidden = YES;
  [self standardWindowButton:NSWindowMiniaturizeButton].hidden = YES;
  [self standardWindowButton:NSWindowZoomButton].hidden = YES;

  const auto notificationCenter = [NSNotificationCenter defaultCenter];
  [notificationCenter addObserver:self
                         selector:@selector(willResign)
                             name:NSApplicationWillResignActiveNotification
                           object:nil];
  [notificationCenter addObserver:self
                         selector:@selector(closeIfNeededWhenInactive)
                             name:NSApplicationDidResignActiveNotification
                           object:nil];
  [notificationCenter addObserver:self
                         selector:@selector(closeIfNeeded)
                             name:NSWindowDidResignKeyNotification
                           object:self];

  return self;
}

- (void)showCenteredInView:(NSView *)view
{
  CGPoint center = CGPointMake(CGRectGetMidX(view.window.frame), CGRectGetMidY(view.window.frame));
  CGSize size = self.contentViewController.preferredContentSize;
  if (diamond::math::FloatIsZero(size.width) || diamond::math::FloatIsZero(size.height)) {
    size = self.frame.size;
  }
  CGPoint origin = CGPointMake(center.x - (size.width / 2.0), center.y - (size.height / 2.0));
  [self _showInFrame:CGRectMake(origin.x, origin.y, size.width, size.height)];
}

- (void)showReplacingPopoverWithBottomArrow:(NSPopover *)popover
{
  NSRect frame = popover.contentViewController.view.window.frame;
  frame.origin.x += kDEPanelPopoverNudgeAmountX;
  frame.origin.y -= kDEPanelPopoverNudgeAmountY;
  [self _showInFrame:frame];
}

- (void)_showInFrame:(NSRect)frame
{
  [NSApp.keyWindow resignKeyWindow];

  [self setFrame:frame display:YES];
  [self makeKeyAndOrderFront:self];
}

- (void)closeIfNeededWhenInactive
{
  if (self.hidesOnDeactivate) {
    [self closeIfNeeded];
  }
}

- (void)willResign
{
  if (!self.hidesOnDeactivate) {
    _skipNextClose = YES;
  }
}

- (void)closeIfNeeded
{
  if (self->_skipNextClose) {
    self->_skipNextClose = NO;
    return;
  }
  if (!self.attachedSheet && ![NSApp.keyWindow isKindOfClass:NSClassFromString(@"_WKInspectorWindow")]) {
    [self close];
  }
}

@end
