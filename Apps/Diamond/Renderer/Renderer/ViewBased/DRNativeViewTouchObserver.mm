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

#import "DRNativeViewTouchObserver.h"

#import <diamond/core/didentifier.h>

NS_ASSUME_NONNULL_BEGIN

#if TARGET_OS_IPHONE

@class DRNativeViewTouchGestureRecognizer;

@protocol DRNativeViewTouchGestureRecognizerDelegate <NSObject>

- (void)nativeViewTouchGestureRecognizer:(DRNativeViewTouchGestureRecognizer *)recognizer
                               didUpdate:(NSSet<UITouch *> *)touches
                                   phase:(DRNativeViewTouchPhase)phase;

@end

@interface DRNativeViewTouchGestureRecognizer : UIGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithTarget:(nullable id)target action:(nullable SEL)action NS_UNAVAILABLE;
D_INIT_WITH_CODER_UNAVAILABLE
- (instancetype)initWithTouchDelegate:(id<DRNativeViewTouchGestureRecognizerDelegate>)touchDelegate
  NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DRNativeViewTouchGestureRecognizerDelegate> touchDelegate;

@end

@implementation DRNativeViewTouchGestureRecognizer {
  NSMutableSet<UITouch *> *_activeTouches;
}

- (instancetype)initWithTouchDelegate:(id<DRNativeViewTouchGestureRecognizerDelegate>)touchDelegate
{
  self = [super initWithTarget:nil action:nil];
  if (self) {
    _touchDelegate = touchDelegate;
    _activeTouches = [NSMutableSet set];
  }
  return self;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
  [super touchesBegan:touches withEvent:event];
  [_activeTouches unionSet:touches];
  [self.touchDelegate nativeViewTouchGestureRecognizer:self didUpdate:touches phase:DRNativeViewTouchPhaseBegan];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
  [super touchesMoved:touches withEvent:event];
  [self.touchDelegate nativeViewTouchGestureRecognizer:self didUpdate:touches phase:DRNativeViewTouchPhaseMoved];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
  [super touchesEnded:touches withEvent:event];
  [_activeTouches minusSet:touches];
  [self.touchDelegate nativeViewTouchGestureRecognizer:self didUpdate:touches phase:DRNativeViewTouchPhaseEnded];
  if (_activeTouches.count == 0) {
    self.state = UIGestureRecognizerStateFailed;
  }
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
  [super touchesCancelled:touches withEvent:event];
  [_activeTouches minusSet:touches];
  [self.touchDelegate nativeViewTouchGestureRecognizer:self didUpdate:touches phase:DRNativeViewTouchPhaseCancelled];
  if (_activeTouches.count == 0) {
    self.state = UIGestureRecognizerStateFailed;
  }
}

- (void)reset
{
  [super reset];
  [_activeTouches removeAllObjects];
}

- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)preventedGestureRecognizer
{
  return NO;
}

- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)preventingGestureRecognizer
{
  return NO;
}

@end

#endif

@interface DRNativeViewTouchObserver ()
#if TARGET_OS_IPHONE
  <DRNativeViewTouchGestureRecognizerDelegate, UIGestureRecognizerDelegate>
#endif
@end

@implementation DRNativeViewTouchObserver {
#if TARGET_OS_IPHONE
  DRNativeViewTouchGestureRecognizer *_gestureRecognizer;
  NSMapTable<UITouch *, NSNumber *> *_touchIdentifiers;
#else
  id _eventMonitor;
  NSMutableDictionary<NSNumber *, NSNumber *> *_mouseIdentifiers;
#endif
}

- (instancetype)initWithView:(DRView *)view
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _view = view;
  _enabled = YES;
#if TARGET_OS_IPHONE
  _touchIdentifiers = [NSMapTable weakToStrongObjectsMapTable];
  _gestureRecognizer = [[DRNativeViewTouchGestureRecognizer alloc] initWithTouchDelegate:self];
  _gestureRecognizer.delegate = self;
  _gestureRecognizer.cancelsTouchesInView = NO;
  _gestureRecognizer.delaysTouchesBegan = NO;
  _gestureRecognizer.delaysTouchesEnded = NO;
  [view addGestureRecognizer:_gestureRecognizer];
#else
  _mouseIdentifiers = [NSMutableDictionary dictionary];
  [self updateEventMonitor];
#endif
  return self;
}

- (void)dealloc
{
  [self invalidate];
}

- (void)setEnabled:(BOOL)enabled
{
  if (_enabled == enabled) {
    return;
  }
  if (!enabled) {
    [self cancelActiveTouches];
  }
  _enabled = enabled;
#if TARGET_OS_IPHONE
  _gestureRecognizer.enabled = enabled;
#else
  [self updateEventMonitor];
#endif
}

- (void)observedViewDidMoveToWindow
{
#if !TARGET_OS_IPHONE
  [self updateEventMonitor];
#endif
}

- (void)invalidate
{
  [self cancelActiveTouches];
#if TARGET_OS_IPHONE
  [_gestureRecognizer.view removeGestureRecognizer:_gestureRecognizer];
  _gestureRecognizer.touchDelegate = nil;
  _gestureRecognizer.delegate = nil;
  _gestureRecognizer = nil;
  [_touchIdentifiers removeAllObjects];
#else
  if (_eventMonitor) {
    [NSEvent removeMonitor:_eventMonitor];
    _eventMonitor = nil;
  }
  [_mouseIdentifiers removeAllObjects];
#endif
  _delegate = nil;
}

#if TARGET_OS_IPHONE

- (void)cancelActiveTouches
{
  DRView *const view = self.view;
  for (UITouch *const touch in _touchIdentifiers.keyEnumerator) {
    NSNumber *const identifier = [_touchIdentifiers objectForKey:touch];
    [self.delegate nativeViewTouchObserver:self
                                identifier:identifier.unsignedLongLongValue
                                     point:[touch locationInView:view]
                                     force:0.
                                    button:diamond::engine::MouseButton::None
                                     phase:DRNativeViewTouchPhaseCancelled];
  }
  [_touchIdentifiers removeAllObjects];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer
{
  return YES;
}

- (void)nativeViewTouchGestureRecognizer:(DRNativeViewTouchGestureRecognizer *)recognizer
                               didUpdate:(NSSet<UITouch *> *)touches
                                   phase:(DRNativeViewTouchPhase)phase
{
  DRView *const view = self.view;
  if (!view || !self.isEnabled) {
    return;
  }

  for (UITouch *const touch in touches) {
    NSNumber *identifier = [_touchIdentifiers objectForKey:touch];
    if (!identifier) {
      identifier = @(DIdentifierCreate());
      [_touchIdentifiers setObject:identifier forKey:touch];
    }
    const CGFloat force = touch.maximumPossibleForce > 0. ? touch.force / touch.maximumPossibleForce : 1.;
    [self.delegate nativeViewTouchObserver:self
                                identifier:identifier.unsignedLongLongValue
                                     point:[touch locationInView:view]
                                     force:force
                                    button:diamond::engine::MouseButton::None
                                     phase:phase];
    if (phase == DRNativeViewTouchPhaseEnded || phase == DRNativeViewTouchPhaseCancelled) {
      [_touchIdentifiers removeObjectForKey:touch];
    }
  }
}

#else

- (void)cancelActiveTouches
{
  for (NSNumber *const identifier in _mouseIdentifiers.allValues) {
    [self.delegate nativeViewTouchObserver:self
                                identifier:identifier.unsignedLongLongValue
                                     point:CGPointZero
                                     force:0.
                                    button:diamond::engine::MouseButton::None
                                     phase:DRNativeViewTouchPhaseCancelled];
  }
  [_mouseIdentifiers removeAllObjects];
}

- (void)updateEventMonitor
{
  if (_eventMonitor) {
    [NSEvent removeMonitor:_eventMonitor];
    _eventMonitor = nil;
  }

  DRView *const view = self.view;
  if (!self.isEnabled || !view.window) {
    [self cancelActiveTouches];
    return;
  }

  const NSEventMask eventMask = NSEventMaskLeftMouseDown | NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp |
    NSEventMaskRightMouseDown | NSEventMaskRightMouseDragged | NSEventMaskRightMouseUp | NSEventMaskOtherMouseDown |
    NSEventMaskOtherMouseDragged | NSEventMaskOtherMouseUp;
  __weak auto weakSelf = self;
  _eventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:eventMask
                                                        handler:^NSEvent *(NSEvent *event) {
                                                          [weakSelf processEvent:event];
                                                          return event;
                                                        }];
}

- (void)processEvent:(NSEvent *)event
{
  DRView *const view = self.view;
  NSWindow *const window = view.window;
  if (!view || !window || event.window != window) {
    return;
  }

  NSView *const hitView = [window.contentView hitTest:[window.contentView convertPoint:event.locationInWindow
                                                                              fromView:nil]];
  const BOOL isInsideObservedView = hitView == view || [hitView isDescendantOf:view];
  NSNumber *const buttonNumber = @(event.buttonNumber);
  const BOOL isDown = event.type == NSEventTypeLeftMouseDown || event.type == NSEventTypeRightMouseDown ||
    event.type == NSEventTypeOtherMouseDown;
  const BOOL isUp = event.type == NSEventTypeLeftMouseUp || event.type == NSEventTypeRightMouseUp ||
    event.type == NSEventTypeOtherMouseUp;

  if (isDown && isInsideObservedView) {
    _mouseIdentifiers[buttonNumber] = @(DIdentifierCreate());
  }
  NSNumber *const identifier = _mouseIdentifiers[buttonNumber];
  if (!identifier) {
    return;
  }

  DRNativeViewTouchPhase phase = DRNativeViewTouchPhaseMoved;
  if (isDown) {
    phase = DRNativeViewTouchPhaseBegan;
  } else if (isUp) {
    phase = DRNativeViewTouchPhaseEnded;
  }

  diamond::engine::MouseButton button = diamond::engine::MouseButton::Middle;
  if (event.buttonNumber == 0) {
    button = diamond::engine::MouseButton::Left;
  } else if (event.buttonNumber == 1) {
    button = diamond::engine::MouseButton::Right;
  }
  [self.delegate nativeViewTouchObserver:self
                              identifier:identifier.unsignedLongLongValue
                                   point:[view convertPoint:event.locationInWindow fromView:nil]
                                   force:1.
                                  button:button
                                   phase:phase];
  if (isUp) {
    [_mouseIdentifiers removeObjectForKey:buttonNumber];
  }
}

#endif

@end

NS_ASSUME_NONNULL_END
