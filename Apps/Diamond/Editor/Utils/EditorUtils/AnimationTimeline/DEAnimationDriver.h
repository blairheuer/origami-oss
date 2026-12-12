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

@class DEAnimationTimeline;

/**
 An animation driver is optional, but it makes it easier to add multiple timelines
 (potentially adding new ones during timeline execution) and can help with additional
 things like removing timelines automatically when finished
 */
@interface DEAnimationDriver<__covariant IdentifierType> : NSObject

/// This defaults to YES
@property (nonatomic, assign) BOOL autoRemoveFinishedTimelines;

/// Optional block that's called when all timelines finish
@property (nonatomic, copy) void (^animationFinishedBlock)(void);

/// Use this to add a new timeline. The identifier can be used to hold additional context
/// needed to apply the values. E.g. the timeline may apply to a certain NSRange.
/// In these cases you can use NSValue to wrap the range as the identifier.
- (void)addTimeline:(DEAnimationTimeline *)timeline forIdentifier:(IdentifierType)identifier;

/// Allows you to do _driver[@"timelineID"] to get a timeline
- (id)objectForKeyedSubscript:(id)key;

- (void)removeTimeline:(IdentifierType)identifier;
- (void)removeAllTimelines;

/// This doesn't have an internal timer, you still need to tick it. The block will be called for each
/// timeline so that you can get the results of the animation
- (void)tickWithUpdateBlock:(void (^NS_NOESCAPE)(IdentifierType, DEAnimationTimeline *))updateBlock;

@end

NS_ASSUME_NONNULL_END
