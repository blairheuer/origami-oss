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

#import <chrono>
#import <mutex>

#import <Foundation/Foundation.h>

#import <Renderer/DRTimedAction.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

enum class DRFrameStatus {
  computingInEngine = 0,
  renderingInRenderer = 1,
  rendered = 2,
};

D_FINAL_CLASS
@interface DRFrameStatusTracker : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTimedActions:(NSArray<DRTimedAction *> *)timedActions
                 collectFrameMetrics:(BOOL)collectFrameMetrics NS_DESIGNATED_INITIALIZER;

@property (nonatomic, assign) DRFrameStatus status;
@property (nullable, nonatomic, copy) NSArray<DRTimedAction *> *timedActions;
@property (nonatomic, readonly) std::chrono::high_resolution_clock::time_point overallStartTime;
@property (nonatomic, readonly) std::chrono::high_resolution_clock::time_point currentStatusStartTime;
@property (nullable, nonatomic, readonly)
  NSMutableDictionary<NSString *, NSNumber *> *frameMetrics; // nil if DRCTScan is not enabled

@property (nullable, nonatomic, copy) void (^engineFinishedProcessingCompletion)();

- (void)cancelAllTimedActionsWithStatusLock:(const std::lock_guard<std::mutex> &)statusLockGuard;

- (void)transitionTimedActionsToStateIfAppropriate:(DRTimedActionState)newState
                                        statusLock:(const std::lock_guard<std::mutex> &)statusLockGuard;

- (void)addFrameMetric:(NSNumber *)metric
                  name:(NSString *)metricName
            statusLock:(const std::lock_guard<std::mutex> &)statusLockGuard;

- (void)blockAndWaitUntilFinishedUsingStatusLock:(std::unique_lock<std::mutex> &)statusLock;

- (void)notifyThatFrameIsFinishedAndLockIsNoLongerHeld;

@end

NS_ASSUME_NONNULL_END
