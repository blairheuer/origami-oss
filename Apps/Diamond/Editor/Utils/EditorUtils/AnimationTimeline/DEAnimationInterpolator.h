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

@protocol DEAnimationInterpolator <NSObject>
/**
 Implement this to transition between first and second at a given time interval.
 @param time This will always be between 0 and 1 and represents the progress between keyframes.
 */
- (id)interpolateValue:(id)first to:(id)second atTime:(NSTimeInterval)time;
@end

NS_ASSUME_NONNULL_END
