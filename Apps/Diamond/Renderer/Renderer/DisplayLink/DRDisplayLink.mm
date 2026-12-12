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

#import "DRDisplayLink.h"

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DREvaluatorRenderer.h>
#import <Renderer/DRRenderer.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <Utils/DDefines.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>

@interface DRDisplayLink ()

#if TARGET_OS_IPHONE
- (void)_displayLinkFired:(CADisplayLink *)sender;
#endif

@end

#if TARGET_OS_IPHONE

@interface DRDisplayLinkTargetProxy : NSObject

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithDisplayLink:(DRDisplayLink *)displayLink NS_DESIGNATED_INITIALIZER;
- (void)displayLinkFired:(CADisplayLink *)sender;

@end

@implementation DRDisplayLinkTargetProxy {
  __weak DRDisplayLink *_displayLink;
}

- (instancetype)initWithDisplayLink:(DRDisplayLink *)displayLink
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _displayLink = displayLink;
  return self;
}

- (void)displayLinkFired:(CADisplayLink *)sender
{
  [_displayLink _displayLinkFired:sender];
}

@end

#endif

@implementation DRDisplayLink {
  NSMapTable<DREvaluator *, NSHashTable<id<DREvaluatorRenderer>> *> *_renderers;
  NSHashTable<id<DRDisplayLinkObserver>> *_observers;
  BOOL _isDisplayLinkRunning;

#if TARGET_OS_IPHONE
  CADisplayLink *_displayLink;
  DRDisplayLinkTargetProxy *_displayLinkTargetProxy;
#else
  CVDisplayLinkRef _displayLink;
  dispatch_source_t _displayTimer;
  dispatch_queue_t _displayTimerQueue;
#endif
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _renderers = [NSMapTable weakToStrongObjectsMapTable];
  _observers = [NSHashTable weakObjectsHashTable];

#if TARGET_OS_IPHONE
  _displayFrameRate = UIScreen.mainScreen.maximumFramesPerSecond ?: 60;
  _frameRate = _displayFrameRate;
#else
  if (DEPreferences.frameRateOverride > 0) {
    _displayFrameRate = 0;
    _frameRate = DEPreferences.frameRateOverride;
  } else {
    CVReturn ret = CVDisplayLinkCreateWithActiveCGDisplays(&_displayLink);
    if (kCVReturnSuccess != ret) {
      ret = CVDisplayLinkCreateWithCGDisplay(CGMainDisplayID(), &_displayLink);
    }
    if (kCVReturnSuccess == ret) {
      // Get the actual frame rate
      const auto time = CVDisplayLinkGetNominalOutputVideoRefreshPeriod(_displayLink);
      _displayFrameRate = (NSUInteger)std::round(1. / ((double)time.timeValue / (double)time.timeScale));
    } else {
      DECReportMustFix(@"Unable to determine frame rate of the display, assuming 60fps.");
      _displayFrameRate = 60;
    }

    _frameRate = _displayFrameRate;
  }
#endif

  return self;
}

- (void)setFrameRate:(NSUInteger)frameRate
{
  DSetterReturnIfSameValue(_frameRate, frameRate);

  _frameRate = frameRate;

  if (![self _hasActiveClients]) {
    return;
  }

  [self _stopDisplayLink];
  [self _startDisplayLink];
}

#if TARGET_OS_IPHONE
- (void)_startDisplayLinkOnMainThread
{
  if (_displayLink == nil) {
    _displayLinkTargetProxy = [[DRDisplayLinkTargetProxy alloc] initWithDisplayLink:self];
    _displayLink = [CADisplayLink displayLinkWithTarget:_displayLinkTargetProxy selector:@selector(displayLinkFired:)];
    if (@available(iOS 15.0, *)) {
      _displayLink.preferredFrameRateRange = CAFrameRateRangeMake(30, self.frameRate, self.frameRate);
    } else {
      _displayLink.preferredFramesPerSecond = self.frameRate;
    }
    [_displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
  } else {
    DEReportMustFix(@"Attempted to start display link when it was already started.");
  }
}

#endif

- (BOOL)_hasActiveClients
{
  @synchronized(self) {
    return [self _hasActiveClientsWithLockAlreadyHeld];
  }
}

- (BOOL)_hasActiveClientsWithLockAlreadyHeld
{
  if (_observers.allObjects.count > 0) {
    return YES;
  }

  for (DREvaluator *evaluator in _renderers) {
    if ([_renderers objectForKey:evaluator].allObjects.count > 0) {
      return YES;
    }
  }

  return NO;
}

- (void)_updateDisplayLinkRunningStateWithLockAlreadyHeld
{
  const BOOL shouldRun = [self _hasActiveClientsWithLockAlreadyHeld];
  if (shouldRun == _isDisplayLinkRunning) {
    return;
  }

  if (shouldRun) {
    [self _startDisplayLink];
  } else {
    [self _stopDisplayLink];
  }
}

- (void)_startDisplayLink
{
  if (_isDisplayLinkRunning) {
    return;
  }

#if TARGET_OS_IPHONE
  if (NSThread.isMainThread) {
    [self _startDisplayLinkOnMainThread];
  } else {
    [self performSelectorOnMainThread:@selector(_startDisplayLinkOnMainThread) withObject:nil waitUntilDone:YES];
  }
#else
  if (_displayLink != nullptr && _displayFrameRate > 0 && _frameRate <= _displayFrameRate &&
      ((_displayFrameRate % _frameRate) == 0)) {
    // Use the display link if we have it and it can drive the desired frame rate.
    __weak DRDisplayLink *weakSelf = self;
    if (_displayFrameRate == _frameRate) {
      // Frame rate is the same, so just run directly.
      CVDisplayLinkSetOutputHandler(_displayLink,
                                    ^CVReturn(CVDisplayLinkRef CV_NONNULL displayLink,
                                              const CVTimeStamp *CV_NONNULL inNow,
                                              const CVTimeStamp *CV_NONNULL inOutputTime,
                                              CVOptionFlags flagsIn,
                                              CVOptionFlags *CV_NONNULL flagsOut) {
                                      [weakSelf _step];
                                      return kCVReturnSuccess;
                                    });
    } else {
      // Frame rate is slower, so we have to skip some frames.
      __block NSUInteger frameNumber = 0;
      const NSUInteger stepEveryNthFrame = _displayFrameRate / _frameRate;
      CVDisplayLinkSetOutputHandler(_displayLink,
                                    ^CVReturn(CVDisplayLinkRef CV_NONNULL displayLink,
                                              const CVTimeStamp *CV_NONNULL inNow,
                                              const CVTimeStamp *CV_NONNULL inOutputTime,
                                              CVOptionFlags flagsIn,
                                              CVOptionFlags *CV_NONNULL flagsOut) {
                                      if ((frameNumber++ % stepEveryNthFrame) == 0) {
                                        [weakSelf _step];
                                      }
                                      return kCVReturnSuccess;
                                    });
    }
    CVDisplayLinkStart(_displayLink);
  } else if (_displayTimer == nullptr) {
    // Create a custom timer if unable to use the display link to drive things.
    _displayTimerQueue = dispatch_queue_create("DRDispayLinkTimer", DISPATCH_QUEUE_SERIAL);
    _displayTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, DISPATCH_TIMER_STRICT, _displayTimerQueue);
    dispatch_source_set_timer(_displayTimer, DISPATCH_TIME_NOW, NSEC_PER_SEC / _frameRate, 0);
    __weak DRDisplayLink *weakSelf = self;
    dispatch_source_set_event_handler(_displayTimer, ^{
      [weakSelf _step];
    });
    dispatch_resume(_displayTimer);
  } else {
    DEReportMustFix(@"Attempted to start display link when it was already started.");
  }
#endif

  _isDisplayLinkRunning = YES;
}

#if TARGET_OS_IPHONE
- (void)_stopDisplayLinkOnMainThread
{
  if (_displayLink != nil) {
    [_displayLink invalidate];
    _displayLink = nil;
    _displayLinkTargetProxy = nil;
  }
}

#endif

- (void)_stopDisplayLink
{
  if (!_isDisplayLinkRunning) {
    return;
  }

#if TARGET_OS_IPHONE
  if (NSThread.isMainThread) {
    [self _stopDisplayLinkOnMainThread];
  } else {
    [self performSelectorOnMainThread:@selector(_stopDisplayLinkOnMainThread) withObject:nil waitUntilDone:YES];
  }
#else
  if (_displayLink != nullptr) {
    CVDisplayLinkStop(_displayLink);
  }
  if (_displayTimer != nullptr) {
    dispatch_source_cancel(_displayTimer);
    _displayTimer = nullptr;
  }
  if (_displayTimerQueue != nullptr) {
    _displayTimerQueue = nullptr;
  }
#endif

  _isDisplayLinkRunning = NO;
}

- (void)dealloc
{
  [self _stopDisplayLink];

#if !TARGET_OS_IPHONE
  if (_displayLink != nullptr) {
    CVDisplayLinkRelease(_displayLink);
    _displayLink = nullptr;
  }
#endif
}

#if TARGET_OS_IPHONE

- (void)_displayLinkFired:(CADisplayLink *)sender
{
  [self _step];
}

#endif

+ (DRDisplayLink *)sharedDisplayLink
{
  static DRDisplayLink *instance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    instance = [[self alloc] init];
  });
  return instance;
}

- (void)addRenderer:(id<DREvaluatorRenderer>)renderer
{
  @synchronized(self) {
    DREvaluator *const evaluator = renderer.evaluator;
    auto *renderersForEvaluator = [_renderers objectForKey:evaluator];
    if (!renderersForEvaluator) {
      renderersForEvaluator = [NSHashTable weakObjectsHashTable];
      [_renderers setObject:renderersForEvaluator forKey:evaluator];
    }
    if (![renderersForEvaluator containsObject:renderer]) {
      [renderersForEvaluator addObject:renderer];
    }
    [self _updateDisplayLinkRunningStateWithLockAlreadyHeld];
  }
}

- (void)removeRenderer:(id<DREvaluatorRenderer>)renderer
{
  @synchronized(self) {
    DREvaluator *const evaluator = renderer.evaluator;
    auto *const renderersForEvaluator = [_renderers objectForKey:evaluator];
    [renderersForEvaluator removeObject:renderer];
    if (renderersForEvaluator.count == 0) {
      [_renderers removeObjectForKey:evaluator];
    }
    [self _updateDisplayLinkRunningStateWithLockAlreadyHeld];
  }
}

- (NSArray<id<DREvaluatorRenderer>> *)_debugOnlyRenderersEvaluator:(DREvaluator *)evaluator
{
  @synchronized(self) {
    auto *const renderers = [_renderers objectForKey:evaluator];
    return renderers.allObjects;
  }
}

- (void)addObserver:(id<DRDisplayLinkObserver>)observer
{
  @synchronized(self) {
    [_observers removeObject:observer]; // Make sure it isn't in there twice
    [_observers addObject:observer];
    [self _updateDisplayLinkRunningStateWithLockAlreadyHeld];
  }
}

- (void)removeObserver:(id<DRDisplayLinkObserver>)observer
{
  @synchronized(self) {
    [_observers removeObject:observer];
    [self _updateDisplayLinkRunningStateWithLockAlreadyHeld];
  }
}

- (void)_step
{
  // Make sure we setup our own autoreleasepool or else autoreleased objects will be added to the
  // applications autoreleasepool and thus effectively never released!
  @autoreleasepool {
    @synchronized(self) {
      if (![self _hasActiveClientsWithLockAlreadyHeld]) {
        [self _stopDisplayLink];
        return;
      }

      for (id<DRDisplayLinkObserver> observer in _observers) {
        [observer displayLinkFiredPreStepFrame];
      }

      for (DREvaluator *evaluator in _renderers) {
        [self _stepEvaluatorWithLockAlreadyHeld:evaluator allowALateStep:evaluator.selfishlyUtilizeEngineForFPS];
      }
    }
  }
}

- (void)_stepEvaluatorWithLockAlreadyHeld:(DREvaluator *)evaluator allowALateStep:(BOOL)allowALateStep
{
  NSArray<id<DREvaluatorRenderer>> *unpausedRenderers =
    [[_renderers objectForKey:evaluator].allObjects filter:^BOOL(id<DREvaluatorRenderer> renderer) {
      return !renderer.paused;
    }];

  auto __weak weakEvaluator = evaluator;
  auto __weak weakSelf = self;
  [evaluator stepFrameForRenderers:unpausedRenderers
                        completion:nil
      frameWasDroppedButCanStepNow:^{
        if (allowALateStep) {
          [weakSelf _stepEvaluatorAfterFrameWasDropped:weakEvaluator];
        }
      }];
}

- (void)_stepEvaluatorAfterFrameWasDropped:(nullable DREvaluator *)evaluator
{
  if (!evaluator) {
    return; // Probably was released and the caller had a weak reference
  }
  @synchronized(self) {
    [self _stepEvaluatorWithLockAlreadyHeld:evaluator allowALateStep:NO];
  }
}

- (void)stepImmediately:(id<DREvaluatorRenderer>)renderer
{
  if ([renderer.evaluator forceAllowOneExtraUpdateRequest]) {
    [self _step];
  }
}

@end
