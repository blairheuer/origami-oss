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

#import "DEViewerOverlayView.h"

#import <Common/DRCursor.h>
#import <DesktopUIUtils/NSWindow+DEAdditions.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSTimer+DEWeakTarget.h>
#import <ViewUtils/DELayerUtils.h>
#import <pop/POP.h>

static const CGFloat kDETouchPointNormalOpacity = 0.7f;
static const CGFloat kDETouchPointPressedOpacity = 0.95f;

@interface DEViewerOverlayView ()

@property (nonatomic, assign) BOOL touchPointVisible;
@property (nonatomic, assign) CGPoint touchPoint;
@property (nonatomic, assign) BOOL touchDown;

@end

@implementation DEViewerOverlayView {
  // Show the input touch as a point on screen
  CALayer *_touchIndicator;
  CALayer *_touchIndicatorFill;

  BOOL _useTouchPoint;
  BOOL _touchPointVisible;
  CGPoint _touchPoint;
  BOOL _touchDown;

  BOOL _shouldAutoHideTouch;
  NSTimer *_autoHideTouchTimer;
  BOOL _mousePointerHidden;
  id _passthroughEventMonitor;
  BOOL _processingPassthroughSequence;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  self.wantsMouseMovedEvents = YES;
  self.mouseEventTrackingMode = DEViewTrackingModeActiveApp;

  CGFloat touchToScreenRatio = 7.1;

  _touchIndicator = [CALayer new];
  _touchIndicator.opacity = 0;
  [_touchIndicator de_disableActions];
  _touchIndicator.contents = [self.class bundleImageNamed:@"TouchPoint"];
  _touchIndicator.contentsGravity = kCAGravityCenter;
  _touchIndicator.minificationFilter = kCAFilterTrilinear;
  _touchIndicator.contentsScale = touchToScreenRatio;

  _touchIndicatorFill = [CALayer new];
  [_touchIndicatorFill de_disableActions];
  _touchIndicatorFill.contents = [self.class bundleImageNamed:@"TouchPointFill"];
  _touchIndicatorFill.contentsScale = touchToScreenRatio;
  _touchIndicatorFill.contentsGravity = kCAGravityCenter;
  _touchIndicatorFill.minificationFilter = kCAFilterTrilinear;

  [_touchIndicator addSublayer:_touchIndicatorFill];

  [self.layer addSublayer:_touchIndicator];

  return self;
}

- (void)dealloc
{
  if (_passthroughEventMonitor) {
    [NSEvent removeMonitor:_passthroughEventMonitor];
  }
}

- (void)viewDidMoveToWindow
{
  [super viewDidMoveToWindow];

  if (_passthroughEventMonitor) {
    [NSEvent removeMonitor:_passthroughEventMonitor];
    _passthroughEventMonitor = nil;
  }
  if (!self.window) {
    return;
  }

  const NSEventMask eventMask = NSEventMaskLeftMouseDown | NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp |
    NSEventMaskRightMouseDown | NSEventMaskRightMouseDragged | NSEventMaskRightMouseUp | NSEventMaskOtherMouseDown |
    NSEventMaskOtherMouseDragged | NSEventMaskOtherMouseUp;
  __weak auto weakSelf = self;
  _passthroughEventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:eventMask
                                                                   handler:^NSEvent *(NSEvent *event) {
                                                                     [weakSelf processPassthroughEvent:event];
                                                                     return event;
                                                                   }];
}

- (nullable NSView *)passthroughHitViewAtPoint:(NSPoint)point
{
  for (NSView *const nativeRootView in _mouseEventPassthroughView.subviews.reverseObjectEnumerator) {
    const NSPoint passthroughPoint = [nativeRootView.layer convertPoint:point fromLayer:self.layer];
    NSView *const passthroughHitView = [nativeRootView hitTest:passthroughPoint];
    if (passthroughHitView) {
      return passthroughHitView;
    }
  }
  return nil;
}

- (nullable NSView *)hitTest:(NSPoint)point
{
  NSView *const hitView = [super hitTest:point];
  if (hitView != self || !_mouseEventPassthroughView) {
    return hitView;
  }

  NSView *const passthroughHitView = [self passthroughHitViewAtPoint:point];
  return passthroughHitView ?: hitView;
}

- (void)processPassthroughEvent:(NSEvent *)event
{
  if (event.window != self.window || !self.allowTouchEvents) {
    return;
  }

  const NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
  const BOOL isDown = event.type == NSEventTypeLeftMouseDown || event.type == NSEventTypeRightMouseDown ||
    event.type == NSEventTypeOtherMouseDown;
  const BOOL isUp = event.type == NSEventTypeLeftMouseUp || event.type == NSEventTypeRightMouseUp ||
    event.type == NSEventTypeOtherMouseUp;
  NSView *const passthroughHitView = [self passthroughHitViewAtPoint:point];
  if (isDown) {
    _processingPassthroughSequence = passthroughHitView != nil;
  }
  if (!_processingPassthroughSequence) {
    return;
  }

  if (isDown) {
    self.touchPoint = point;
    self.touchDown = YES;
    self.touchPointVisible = YES;
    [self invalidateAutoHideTouch];
  } else if (isUp) {
    self.touchPoint = point;
    self.touchDown = NO;
    [self scheduleAutoHideTouch];
    _processingPassthroughSequence = NO;
  } else {
    self.touchPoint = point;
  }
}

- (void)setExpanded:(BOOL)expanded
{
  DSetterReturnIfSameValue(_expanded, expanded);

  _expanded = expanded;

  [self setNeedsLayout];
}

- (void)setUseTouchPoint:(BOOL)useTouchPoint
{
  DSetterReturnIfSameValue(_useTouchPoint, useTouchPoint);

  _useTouchPoint = useTouchPoint;

  [self _updateTouchPointShown];
}

- (void)setAutoHideTouchHint:(BOOL)autoHideTouchHint
{
  DSetterReturnIfSameValue(_autoHideTouchHint, autoHideTouchHint);

  _autoHideTouchHint = autoHideTouchHint;

  [self _updateTouchPointShown];
}

- (void)_updateTouchPointShown
{
  _shouldAutoHideTouch = _autoHideTouchHint && _useTouchPoint;

  // Update our current status
  if (_useTouchPoint) {
    if (_shouldAutoHideTouch) {
      [self scheduleAutoHideTouch];
    } else {
      [self invalidateAutoHideTouch];
    }
  }
}

- (void)setScaleTouchHintWithForce:(BOOL)scaleTouchHintWithForce
{
  DSetterReturnIfSameValue(_scaleTouchHintWithForce, scaleTouchHintWithForce);

  _scaleTouchHintWithForce = scaleTouchHintWithForce;

  [self setNeedsLayout];
}

- (void)setTouchPoint:(CGPoint)point
{
  _touchPoint = point;

  [self setNeedsLayout];
}

- (void)setTouchForce:(CGFloat)touchForce
{
  DSetterReturnIfSameValue(_touchForce, touchForce)

    _touchForce = touchForce;

  [self setNeedsLayout];
}

- (void)setTouchDown:(BOOL)touchDown
{
  DSetterReturnIfSameValue(_touchDown, touchDown);

  _touchDown = touchDown;

  [self setNeedsLayout];
}

- (void)setTouchTransform:(CATransform3D)touchTransform
{
  if (CATransform3DEqualToTransform(_touchTransform, touchTransform)) {
    return;
  }

  _touchTransform = touchTransform;

  [self setNeedsLayout];
}

- (void)setMousePointerInside:(BOOL)mousePointerInside
{
  DSetterReturnIfSameValue(_mousePointerInside, mousePointerInside);

  _mousePointerInside = mousePointerInside;

  // If we don't have a window or are showing the touch point we shouldn't try to hide the cursor
  if (!_expanded || !_useTouchPoint || !self.window) {
    // If we don't use a touch point then we should bail early
    if (_mousePointerHidden) {
      [DRCursor unhide:[DRCursor viewerTag]];
      _mousePointerHidden = NO;
    }
    return;
  }

  if (mousePointerInside && !_mousePointerHidden) {
    [DRCursor hide:[DRCursor viewerTag]];
    _mousePointerHidden = YES;

    // If we need to show our touch point then attempt to show it now. We get this call even if we
    // are not the active app, so only start showing when we are active, since we won't get other
    // events and this just results in the touch point showing on the edge and then auto hiding otherwise.
    if ([NSApp isActive]) {
      self.touchPoint = [self convertPoint:[NSApp currentEvent].locationInWindow fromView:nil];
      self.touchPointVisible = YES;
      [self scheduleAutoHideTouch];
    }
  } else if (!mousePointerInside && _mousePointerHidden) {
    [DRCursor unhide:[DRCursor viewerTag]];
    _mousePointerHidden = NO;
  }
}

#pragma mark - Mouse

- (BOOL)allowTouchEvents
{
  return self.expanded || self.window.isFullscreen;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event
{
  return YES;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  if (!self.allowTouchEvents) {
    return;
  }

  self.touchDown = YES;

  self.touchPointVisible = YES;
  [self invalidateAutoHideTouch];
}

- (void)mouseDragged:(NSEvent *)event
{
  [super mouseDragged:event];
  if (!self.allowTouchEvents) {
    return;
  }

  self.touchPoint = [self convertPoint:event.locationInWindow fromView:nil];
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  if (!self.allowTouchEvents) {
    return;
  }

  self.touchDown = NO;

  [self scheduleAutoHideTouch];
}

- (void)mouseMoved:(NSEvent *)event
{
  [super mouseMoved:event];
  if (!self.allowTouchEvents) {
    return;
  }

  self.touchPoint = [self convertPoint:event.locationInWindow fromView:nil];
  self.touchPointVisible = YES;

  [self scheduleAutoHideTouch];
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  if (!self.allowTouchEvents) {
    return;
  }

  self.touchPointVisible = _useTouchPoint;

  [self scheduleAutoHideTouch];
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  if (!self.allowTouchEvents) {
    return;
  }

  self.touchPointVisible = NO;
}

#pragma mark - Cursor Helpers

- (BOOL)touchPointCanBeVisible
{
  return (_expanded || self.window.isFullscreen) && _useTouchPoint;
}

- (void)setTouchPointVisible:(BOOL)touchPointVisible
{
  DSetterReturnIfSameValue(_touchPointVisible, touchPointVisible);

  if (!self.touchPointCanBeVisible) {
    _touchPointVisible = NO;
  } else {
    _touchPointVisible = touchPointVisible;
  }

  if (_touchPointVisible) {
    [self animateTouchOpacityTo:_touchDown ? kDETouchPointPressedOpacity : kDETouchPointNormalOpacity];
    [self scheduleAutoHideTouch];
  } else {
    [self animateTouchOpacityTo:0];
  }
}

- (void)invalidateTouchPointVisibility
{
  if (!self.touchPointCanBeVisible) {
    self.touchPointVisible = NO;
  }
}

- (void)scheduleAutoHideTouch
{
  [self invalidateAutoHideTouch];

  // See if we are allowed to hide this touch point
  if (!_shouldAutoHideTouch) {
    return;
  }
  _autoHideTouchTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                     weakTarget:self
                                                       selector:@selector(hideTouchTimerFired:)
                                                       userInfo:nil
                                                        repeats:NO];
}

- (void)invalidateAutoHideTouch
{
  [_autoHideTouchTimer invalidate];
}

- (void)hideTouchTimerFired:(NSTimer *)timer
{
  self.touchPointVisible = NO;
}

- (void)animateTouchOpacityTo:(CGFloat)value
{
  POPBasicAnimation *animation = [_touchIndicator pop_animationForKey:@"toggleCursorVisibility"];
  if (animation) {
    animation.toValue = @(value);
  } else {
    animation = [POPBasicAnimation animationWithPropertyNamed:@"alpha"];
    animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    animation.duration = 0.15;
    animation.fromValue = @(_touchIndicator.opacity);
    animation.toValue = @(value);
    animation.property = [POPAnimatableProperty propertyWithName:kPOPLayerOpacity];
    [_touchIndicator pop_addAnimation:animation forKey:@"toggleCursorVisibility"];
  }
}

#pragma mark - Layout

- (void)layout
{
  [super layout];

  // Make sure touch indicator scales along with the device screen
  CATransform3D touchForceTransform = _touchTransform;
  if (_scaleTouchHintWithForce) {
    CGFloat forceScale = MAX(1, _touchForce);
    touchForceTransform = CATransform3DScale(touchForceTransform, forceScale, forceScale, forceScale);
  }
  _touchIndicator.transform = touchForceTransform;

  // Hide the touch point if it's visible and shouldn't be
  [self invalidateTouchPointVisibility];

  _touchIndicatorFill.opacity = _touchDown ? kDETouchPointPressedOpacity : kDETouchPointNormalOpacity;
  _touchIndicator.position = [self convertPoint:_touchPoint fromView:self];
}

@end
