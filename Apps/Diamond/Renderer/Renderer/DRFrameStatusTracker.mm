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

#import "DRFrameStatusTracker.h"

#import <condition_variable>

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRFrameStatusTracker {
  std::condition_variable _waitForFrameFinishedSignal;
}

- (instancetype)initWithTimedActions:(NSArray<DRTimedAction *> *)timedActions
                 collectFrameMetrics:(BOOL)collectFrameMetrics
{
  self = [super init];
  if (self) {
    _timedActions = timedActions;
    _status = DRFrameStatus::computingInEngine;
    _overallStartTime = std::chrono::high_resolution_clock::now();
    _currentStatusStartTime = _overallStartTime;
    if (collectFrameMetrics) {
      _frameMetrics = [NSMutableDictionary dictionary];
    }
  }
  return self;
}

/*
 The lock is passed to make sure it is held by any callers.
 */
- (void)cancelAllTimedActionsWithStatusLock:(const std::lock_guard<std::mutex> &)statusLockGuard
{
  for (DRTimedAction *action in _timedActions) {
    [action cancel];
  }
  _timedActions = nil;
}

/*
 The lock is passed to make sure it is held by any callers.
*/
- (void)transitionTimedActionsToStateIfAppropriate:(DRTimedActionState)newState
                                        statusLock:(const std::lock_guard<std::mutex> &)statusLockGuard
{
  for (DRTimedAction *action in _timedActions) {
    [action transitionToStateIfAppropriate:newState];
  }
}

- (void)setStatus:(DRFrameStatus)status
{
  _status = status;
  const auto now = std::chrono::high_resolution_clock::now();

  if (_frameMetrics) {
    std::chrono::duration<double, std::milli> interval = now - _currentStatusStartTime;
    CGFloat duration = interval.count();
    switch (status) {
      case DRFrameStatus::computingInEngine: {
        DEReportMustFix(@"Error because we went backwards to the initial status");
        break;
      }
      case DRFrameStatus::renderingInRenderer: {
        _frameMetrics[@"engine"] = @(duration);
        break;
      }
      case DRFrameStatus::rendered: {
        _frameMetrics[@"renderer"] = @(duration);

        std::chrono::duration<double, std::milli> frameDuration = now - _overallStartTime;
        _frameMetrics[@"overall"] = @(frameDuration.count());
        break;
      }
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DRFrameStatus, status);
        break;
    }
  }

  _currentStatusStartTime = now;
}

- (void)addFrameMetric:(NSNumber *)metric
                  name:(NSString *)metricName
            statusLock:(const std::lock_guard<std::mutex> &)statusLockGuard
{
  _frameMetrics[metricName] = metric;
}

- (void)notifyThatFrameIsFinishedAndLockIsNoLongerHeld
{
  _waitForFrameFinishedSignal.notify_all();
}

- (void)blockAndWaitUntilFinishedUsingStatusLock:(std::unique_lock<std::mutex> &)statusLock
{
  if (self.status != DRFrameStatus::rendered) {
    // This will wait until the frame signals it has been rendered. It releases the lock and re-acquires it when appropriate
    _waitForFrameFinishedSignal.wait(statusLock, [self] {
      // If the thread is woken up spuriously, it checks that this is true. If it still isn't true, it goes back to sleep waiting for the signal.
      return self.status == DRFrameStatus::rendered;
    });
  }
}

@end

NS_ASSUME_NONNULL_END
