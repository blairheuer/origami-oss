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

#import <DEView/DEViewDebug.h>

#import "DEView.h"

#import <algorithm>

#import <Utils/DSetterDefines.h>
#import <diamond/utils/math.h>

// Adds a blue focus ring around the DEView that's the first responder.
// Makes it easier to debug where the responder chain is going to start
#define DEViewDebugFirstResponder 0

@interface DEView ()
@end

@implementation DEView {
  NSTrackingArea *_trackingArea;
  NSInteger _viewTag;
  CGFloat _lastScaleFactor;
}

// backgroundColor and clipsToBounds are private in NSView.
// All we are doing is making it available for us to use.
@dynamic backgroundColor;
@dynamic clipsToBounds;

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;

  // Note: macOS 14 changed the default for this from YES to NO but we want the old default.
  self.clipsToBounds = YES;

  _userInteractionEnabled = YES;

  return self;
}

- (BOOL)isFlipped
{
  return YES;
}

- (void)setNeedsLayout
{
  [self setNeedsLayout:YES];
}

- (void)setNeedsDisplay
{
  [self setNeedsDisplay:YES];
}

- (void)setTag:(NSInteger)tag
{
  _viewTag = tag;
}

- (NSInteger)tag
{
  return _viewTag;
}

- (void)setAlpha:(CGFloat)alpha
{
  self.alphaValue = alpha;
}

- (CGFloat)alpha
{
  return self.alphaValue;
}

- (void)setUserInteractionEnabled:(BOOL)userInteractionEnabled
{
  DSetterReturnIfSameValue(_userInteractionEnabled, userInteractionEnabled);
  _userInteractionEnabled = userInteractionEnabled;
  if (!_userInteractionEnabled) {
    [self _invalidateTrackingArea];
  }
}

#pragma mark - Hover

- (void)setWantsMouseMovedEvents:(BOOL)wantsMouseMovedEvents
{
  DSetterReturnIfSameValue(_wantsMouseMovedEvents, wantsMouseMovedEvents);

  _wantsMouseMovedEvents = wantsMouseMovedEvents;

  [self _invalidateTrackingArea];
  [self setNeedsLayout];
}

- (void)setMouseEventTrackingMode:(DEViewTrackingMode)mouseEventTrackingMode
{
  DSetterReturnIfSameValue(_mouseEventTrackingMode, mouseEventTrackingMode);

  _mouseEventTrackingMode = mouseEventTrackingMode;

  [self _invalidateTrackingArea];
  [self setNeedsLayout];
}

- (void)setWantsCursorUpdateEvents:(BOOL)wantsCursorUpdateEvents
{
  DSetterReturnIfSameValue(_wantsCursorUpdateEvents, wantsCursorUpdateEvents);
  _wantsCursorUpdateEvents = wantsCursorUpdateEvents;
  [self _invalidateTrackingArea];
  [self setNeedsLayout];
}

- (NSTrackingArea *)_rebuildTrackingArea
{
  // Caution! There is an option NSTrackingInVisibleRect which should take care of bounds
  // changes for us, but it is a broken API that does not work. For example, if you have
  // 1000 patch views inside a scrollview they will *all* get the mouse events when the
  // mouse is anywhere inside the scrollview.
  NSTrackingAreaOptions options = 0;
  if (_wantsMouseMovedEvents) {
    options |= NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved;
  }
  if (_wantsCursorUpdateEvents) {
    options |= NSTrackingCursorUpdate;
  }
  options |= (_mouseEventTrackingMode == DEViewTrackingModeActiveApp) ? NSTrackingActiveInActiveApp
                                                                      : NSTrackingActiveInKeyWindow;
  return [[NSTrackingArea alloc] initWithRect:self.boundsForTrackingArea options:options owner:self userInfo:nil];
}

- (void)_invalidateTrackingArea
{
  if (_trackingArea) {
    [self removeTrackingArea:_trackingArea];
    _trackingArea = nil;
  }
}

- (void)removeFromSuperview
{
  [super removeFromSuperview];

  // If we are moving to a new super view, make sure that we invalidate our
  // tracking area to make sure that we will recreate it when added to a new one.
  [self _invalidateTrackingArea];
}

#if DEViewDebugFirstResponder
- (BOOL)becomeFirstResponder
{
  BOOL result = [super becomeFirstResponder];
  if (result) {
    self.layer.borderWidth = 2;
    self.layer.borderColor = [NSColor keyboardFocusIndicatorColor].CGColor;
  }
  return result;
}

- (BOOL)resignFirstResponder
{
  BOOL result = [super resignFirstResponder];
  if (result) {
    self.layer.borderWidth = 0;
  }
  return result;
}

#endif

- (void)layout
{
  if (_trackingArea && !CGRectEqualToRect(_trackingArea.rect, self.boundsForTrackingArea)) {
    [self _invalidateTrackingArea];
  }
  if (_userInteractionEnabled && !_trackingArea && (_wantsMouseMovedEvents || _wantsCursorUpdateEvents)) {
    _trackingArea = [self _rebuildTrackingArea];
    [self addTrackingArea:_trackingArea];
  }

  [super layout];

  DEViewDebugFlashOnLayout(self);
}

- (CGRect)boundsForTrackingArea
{
  return self.bounds;
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return _userInteractionEnabled ? [super hitTest:aPoint] : nil;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return NO;
}

/**
 NOTE: This used to be done in -updateLayer, but if you call -setNeedsLayout: from -updateLayer it sometimes
 tickles a bug where layout will stop getting called. Nasty.
 */
- (void)viewDidChangeBackingProperties
{
  [super viewDidChangeBackingProperties];
  if (self.wantsLayoutOnBackingScaleFactorChange) {
    const CGFloat scaleFactor = std::max(self.window.backingScaleFactor, 1.0);
    if (!diamond::math::FloatsEqual(_lastScaleFactor, scaleFactor)) {
      _lastScaleFactor = scaleFactor;
      [self setNeedsLayout:YES];
    }
  }
}

@end

NS_ASSUME_NONNULL_BEGIN

@interface NSResponder (DEDebugging)

- (NSArray<id> *)responderChain;

@end

@implementation NSResponder (DEDebugging)

- (NSArray<id> *)responderChain
{
  if (NSArray *tail = [self.nextResponder responderChain]) {
    return [@[ self ] arrayByAddingObjectsFromArray:tail];
  } else {
    return @[ self ];
  }
}

@end

NS_ASSUME_NONNULL_END
