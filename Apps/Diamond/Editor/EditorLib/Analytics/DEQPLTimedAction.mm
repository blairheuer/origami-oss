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

#import "DEQPLTimedAction.h"

#import <atomic>

#import <DEReportObjC/DEReportObjC.h>
#import <perflogger/c_api/qpl.h>
#import <perfloggerbase/ActionIds.h>

@implementation DEQPLTimedAction {
  int32_t _instanceKey;
}

static std::atomic<int32_t> globalInstanceKeyCounter(1);

- (instancetype)initWithActionID:(int32_t)actionID startTime:(QPLTimestamp)startTime
{
  self = [super initWithActionID:actionID startTime:startTime];
  if (self) {
    _instanceKey = globalInstanceKeyCounter.fetch_add(1);
    QPLMarkerStartEx(actionID, _instanceKey, startTime, QPLCancelOnBackground);
  }
  return self;
}

- (void)_transitionedToState:(DRTimedActionState)newState
{
  switch (newState) {
    case DRTimedActionStateStarted:
      // We never actually transition to this state, it is the starting state.
      break;

    case DRTimedActionStateSentToEngine:
      QPLMarkerPoint(self.actionID, _instanceKey, "SentToEngine", QPLLogLevelInfo);
      break;

    case DRTimedActionStateSentStepFrame:
      QPLMarkerPoint(self.actionID, _instanceKey, "SteppingFrame", QPLLogLevelInfo);
      break;

    case DRTimedActionStateEngineStepped:
      QPLMarkerPoint(self.actionID, _instanceKey, "EngineStepped", QPLLogLevelInfo);
      break;

    case DRTimedActionStateRendering:
      QPLMarkerPoint(self.actionID, _instanceKey, "Rendering", QPLLogLevelInfo);
      break;

    case DRTimedActionStateFinished:
      QPLMarkerEnd(self.actionID, _instanceKey, PerfLoggerActions.SUCCESS);
      break;

    case DRTimedActionStateCancelled:
      QPLMarkerDrop(self.actionID, _instanceKey);
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DRTimedActionState, newState);
      break;
  }

  [super _transitionedToState:newState];
}

@end
