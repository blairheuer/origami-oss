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

/**
 Animation tracks can be pretty generic so this doesn't provide a lot of info,
 but more concrete animation track types can be defined here too.
 */
@protocol DEAnimationTrack <NSObject>
/// Return whether the animation track is done. This can vary for springs vs keyframes etc.
- (BOOL)isFinished;
/// This should return the current value represented by the track as a result of any internal simulation
- (nullable id)currentValue;
/// Whenever -tick is called time should increment and the timeline should run any simulations
- (void)tick;
@end

/**
 Animation tracks that animate from a value to a value should conform to this
 to allow consumers to read those values.
 */
@protocol DEAnimationTrackDirect <DEAnimationTrack>
- (id)fromValue;
- (id)toValue;
// Can be used to update the animation destination
- (void)setToValue:(id)toValue;
@end

NS_ASSUME_NONNULL_END
