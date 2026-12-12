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

#import <Utils/DDefines.h>
#import <perflogger/c_api/qpl.h>

typedef NS_ENUM(NSInteger, DRTimedActionState) {
  DRTimedActionStateStarted = 1,
  DRTimedActionStateSentToEngine,
  DRTimedActionStateSentStepFrame,
  DRTimedActionStateEngineStepped,
  DRTimedActionStateRendering,
  DRTimedActionStateFinished,
  DRTimedActionStateCancelled,
};

/**
 You probably want to use the subclass DEQPLTimedAction which will log the performance metrics
 to QuickPerformanceLogger.

 This is an action that is timed from the time it begins to the time that the result is rendered.
 This object gets updated as an action makes it way to the engine, display link, and renderer.
*/
@interface DRTimedAction : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**

 Specifying a start time is useful if the action started in a gesture recognizer before it is known which actionID,
 if any, would be triggered. Use QPLGetTimestamp() so that all timestamps will be consistent.

 Note that a manual startTime will not show up in the Instruments signposts markers. Those can't be "backdated" so they'll
 show up only when Quick Performance Logger starts the event.
*/
- (instancetype)initWithActionID:(int32_t)actionID startTime:(QPLTimestamp)startTime;

- (instancetype)initWithActionID:(int32_t)actionID;

@property (nonatomic, readonly) int32_t actionID;
@property (nonatomic, readonly) QPLTimestamp startTime;
@property (nonatomic, readonly)
  DRTimedActionState state; // Starts out in DRTimedActionStateStarted and progresses as the action is tracked

/**
 If this action is in the preceding state then it will step to the newState. For example, if newState is DRTimedActionStateFinished then
 this will only transition to that state if it is in the previous state, DRTimedActionStateRendering.

 @param newState The state that we should transition to.
 */
- (void)transitionToStateIfAppropriate:(DRTimedActionState)newState;

/// Can be called at any time. Sets state to DRTimedActionStateCancelled. No other methods to progress states will have any effect.
- (void)cancel;

/// This is for subclasses to override to observe when the state changes.
- (void)_transitionedToState:(DRTimedActionState)newState;

@end
