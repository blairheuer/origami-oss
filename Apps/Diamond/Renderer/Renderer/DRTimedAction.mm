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

#import "DRTimedAction.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <Utils/DSetterDefines.h>

@implementation DRTimedAction

- (instancetype)initWithActionID:(int32_t)actionID
{
  return [self initWithActionID:actionID startTime:QPLGetTimestamp()];
}

- (instancetype)initWithActionID:(int32_t)actionID startTime:(QPLTimestamp)startTime
{
  self = [super init];
  if (self) {
    _actionID = actionID;
    _state = DRTimedActionStateStarted;
    _startTime = startTime;
  }
  return self;
}

- (void)transitionToStateIfAppropriate:(DRTimedActionState)newState
{
  NSInteger precedingState = newState - 1;
  if (_state == precedingState || (newState == DRTimedActionStateCancelled && _state != newState)) {
    _state = newState;
    [self _transitionedToState:newState];
  } else {
#if DEBUG
    if (_state != DRTimedActionStateCancelled && (QPLGetTimestamp() - _startTime) > 60) {
      if (_state == DRTimedActionStateStarted) {
        DEReportMustFix(
          @"Timed action got stuck in the 'started' state for over a minute. Make sure to use the insertInsertionModel:priorityRenderer: API or transition to SentToEngine manually");
      } else {
        DEReportMustFix(@"Timed action got stuck in state %ld for over a minute", (long)newState);
      }
      [self cancel];
    }
#endif
  }
}

/// Can be called at any time. Sets state to DRTimedActionStateCancelled. No other methods to progress states will have any effect.
- (void)cancel
{
  [self transitionToStateIfAppropriate:DRTimedActionStateCancelled];
}

- (void)_transitionedToState:(DRTimedActionState)newState
{
  // This is for subclasses to override
  DEReportMustFixIf(
    newState != _state,
    @"This method was probably called accidentally. It is meant for subclasses to override. Use transitionToStateIfAppropriate: to change state");
}

@end
