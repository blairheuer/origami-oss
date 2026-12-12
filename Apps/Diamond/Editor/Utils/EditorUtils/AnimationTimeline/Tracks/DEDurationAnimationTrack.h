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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEAnimationInterpolator;
@protocol DEAnimationTimingFunction;

/**
 This is the most traditional form of animation track.
 Animate a property over a duration with a timing function.
 This is essentially a CABasicAnimation replacement.
 Note: We assume that this track is being ticked at 60fps. If you need a different fps
 then this class could be extended to also take that into account (or you can adjust the duration)
 */
@interface DEDurationAnimationTrack : NSObject <DEAnimationTrackDirect>
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFromValue:(id)fromValue
                          toValue:(id)toValue
                         duration:(NSTimeInterval)duration
                   timingFunction:(id<DEAnimationTimingFunction>)timingFunction
                     interpolator:(id<DEAnimationInterpolator>)interpolator NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
