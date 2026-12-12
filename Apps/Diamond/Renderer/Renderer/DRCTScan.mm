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

#import "DRCTScan.h"

#import <chrono>
#import <string>

#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <diamond/foundation/current_time.h>
#import <folly/container/F14Map.h>

using time_point = std::chrono::high_resolution_clock::time_point;

@implementation DRCTScan {
  BOOL _frameTimeShouldSample;

  NSUInteger _maxEventCount;
  NSUInteger _eventsLogged;

#if DRCTSCAN_LOG_METRICS
  BOOL _wasLoggingSamples;
  NSMutableDictionary<NSString *, NSNumber *> *_sums;
#endif
}

+ (instancetype)sharedInstance
{
  static DRCTScan *instance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    instance = [DRCTScan new];
    instance->_frameTimeShouldSample = NO; // Must be turned on manually.
#if DRCTSCAN_LOG_METRICS
    instance->_sums = [NSMutableDictionary new];
#endif

    NSDictionary *env = [[NSProcessInfo processInfo] environment];
    instance->_maxEventCount = [env[@"FBCTSCAN_TEST_REP"] unsignedIntegerValue] ?: 3600;
  });
  return instance;
}

+ (BOOL)enabled
{
#if DRCTSCAN_LOG_METRICS
  return YES;
#else
  return NO;
#endif
}

+ (double)currentTime
{
  return diamond::currentTime();
}

#pragma mark - Frame Time

- (void)frame:(int64_t)frameNumber finishedWithMetrics:(nullable NSDictionary<NSString *, NSNumber *> *)metrics
{
  if (frameNumber == 1) {
    _eventsLogged = 0;
#if DRCTSCAN_LOG_METRICS
    [_sums removeAllObjects];
    _wasLoggingSamples = NO;
#endif
  }

  if (metrics.count == 0) {
    return;
  }

  if (self.shouldSampleFrameTime) {
    if (_eventsLogged < _maxEventCount) {
#if DRCTSCAN_LOG_METRICS
      if (!_wasLoggingSamples) {
        DLogDebug(@"DRCTScan collecting metrics...");
      }
      _wasLoggingSamples = YES;
      for (NSString *key in metrics.allKeys) {
        _sums[key] = @([_sums[key] floatValue] + [metrics[key] floatValue]);
      }
#endif

      _eventsLogged += 1;
    }
  }

#if DRCTSCAN_LOG_METRICS
  if (!self.shouldSampleFrameTime && _wasLoggingSamples) {
    _wasLoggingSamples = NO;
    NSMutableArray<NSString *> *formattedMetrics = [NSMutableArray new];
    for (NSString *key in _sums.allKeys) {
      [formattedMetrics addObject:[NSString stringWithFormat:@"%@=%f", key, ([_sums[key] floatValue] / _eventsLogged)]];
    }
    DLogDebug(@"DRCTScan metrics: %@", [formattedMetrics componentsJoinedByString:@", "]);
  }
#endif
}

@end
