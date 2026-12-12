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

#import <TargetConditionals.h>

#import <Foundation/Foundation.h>

// Enable to log metrics to the console.
#define DRCTSCAN_LOG_METRICS 0

#if DRCTSCAN_LOG_METRICS

// Wrappers around calling methods on shared instance.
#define DRCTScanEnabled() [DRCTScan enabled]
#define DRCTScanFrameTimeSetShouldSample(b) [[DRCTScan sharedInstance] setShouldSampleFrameTime:b]
#define DRCTScanFrameFinishedWithMetrics(f, m) [[DRCTScan sharedInstance] frame:f finishedWithMetrics:m]

#else

// Does nothing unless intentionally logging metrics to console.
#define DRCTScanEnabled() 0
#define DRCTScanFrameTimeSetShouldSample(b)
#define DRCTScanFrameFinishedWithMetrics(f, m)

#endif

#define DRCTScanCurrentTime() [DRCTScan currentTime]

@interface DRCTScan : NSObject

+ (instancetype)sharedInstance;

+ (double)currentTime;

+ (BOOL)enabled;

#pragma mark - Frame Time

// Whether to log received samples to CTScan. Defaults to NO so that it can be turned on after
// warm up. Should be turned off when enough samples are captured to avoid trailing samples.
@property (atomic) BOOL shouldSampleFrameTime;

// If DRCTScanEnabled is true then call this with the metrics for the frame on every frame.
// We will discard the "warmup" frames when shouldSampleFrameTime=NO. Otherwise, these
// are logged to CTScan and/or logged to the console.
- (void)frame:(int64_t)frameNumber finishedWithMetrics:(nullable NSDictionary<NSString *, NSNumber *> *)metrics;

@end
