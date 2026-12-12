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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DLeakDetector : NSObject

/// Monitors that the given object goes away on the next tick of the run loop.
/// Will report a must fix if it still exists.
+ (void)monitor:(id<NSObject>)object;

/// This is used for blocks that need to retain something, even though the block
/// doesn't actually do anything with that variable. It is the same as +monitor:, but it
/// exists to make it clear that the side-effect of retaining a captured object is on purpose.
+ (void)keepAliveUntilNowAndThenMonitorRelease:(id<NSObject>)object;

@end

NS_ASSUME_NONNULL_END
