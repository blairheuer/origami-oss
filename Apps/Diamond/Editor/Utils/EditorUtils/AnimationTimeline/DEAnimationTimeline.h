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

#import <EditorUtils/DEAnimationTrack.h>

NS_ASSUME_NONNULL_BEGIN

/**
 An animation timeline is an agnostic way (i.e. not tied to display refresh/graphics) to perform keyframe animation
 over time. Each timeline can contain a number of @c DEAnimationTrack objects that define keyframes and values.
 Each track uses an instance of a @p DEAnimationInterpolator to transition between keyframe values.

 Tracks can be added and referenced using the same syntax as collections.
 E.g. timeline[@"colorAnimation"] = [DEAnimationTimeline ...]
 You can then call -tick and then read properties like this:
 id value = timeline[@"colorAnimation"].currentValue
 */
@interface DEAnimationTimeline : NSObject

/// Call this to see if this timeline has finished
@property (nonatomic, readonly, assign) BOOL isDone;

/// Container access for setting/getting tracks
- (nullable __kindof id<DEAnimationTrack>)objectForKeyedSubscript:(id)key;
- (void)setObject:(__kindof id<DEAnimationTrack>)obj forKeyedSubscript:(id)key;

/// Increment every track in this timeline
/// @returns The current internal frame of the timeline
- (NSUInteger)tick;

@end

NS_ASSUME_NONNULL_END
