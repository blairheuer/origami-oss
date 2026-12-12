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

#include "WaitPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include "PatchState.h"

namespace diamond::engine {
struct WaitPatchState : PatchState {
  Float startTime_ = 0.;
  bool running_ = false;
};

std::unique_ptr<PatchState> WaitPatch::initialState() const {
  return std::make_unique<WaitPatchState>();
}

void WaitPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopTime = ctx.readLoop(Ports::TIME);
  const Loop& inputLoopStart = ctx.readLoop(Ports::START);

  // Track if any updated to know whether to set output loop.
  bool anyUpdated = false;

  Loop outputLoop = ctx.readOutputLoop(Ports::FIRED);
  if (outputLoop.size() != inputLoopCount) {
    outputLoop.resize(inputLoopCount, Value(false));
    anyUpdated = true;
  }

  // Track if any are running to know whether to schedule for next frame.
  bool anyRunning = false;

  const Float time = ctx.frameTime();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<WaitPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    const bool turnedOn = valueAtLoopIndex(inputLoopStart, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::START, loopIndex);

    if (state->running_ || turnedOn) {
      const Float startTime = turnedOn ? time : state->startTime_;
      const Float duration = valueAtLoopIndex(inputLoopTime, loopIndex);
      const Float endTime = startTime + duration;

      // Store the start time and mark as running when turned on.
      if (turnedOn) {
        state->startTime_ = time;
        state->running_ = true;
      }

      if (time >= endTime) {
        // If time is past the end time, then we fire and stop running.
        outputLoop[loopIndex] = Value(true);
        anyUpdated = true;
        state->startTime_ = 0.;
        state->running_ = false;
      } else {
        // Running but not at the end time, yet, so still running.
        anyRunning = true;
        // If running and just turned on, then make sure to clear output.
        if (turnedOn) {
          outputLoop[loopIndex] = Value(false);
          anyUpdated = true;
        }
      }
    }
  }

  if (anyUpdated) {
    ctx.writeLoop(Ports::FIRED, std::move(outputLoop));
  }

  // Schedule on next frame if waiting.
  if (anyRunning) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch WaitPatch::prototypePatch() const {
  TypeInfo pulseType = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse};

  return Patch{
      .builtin = Builtin::WAIT_TIMER,
      .name = "Wait",
      .prototype = "builtin.waitTimer",
      .inputs =
          {
              Port{
                  .name = "Start",
                  .tag = Ports::START,
                  .typeInfo = pulseType,
                  .defaultValue = false,
              },
              Port{
                  .name = "Duration",
                  .tag = Ports::TIME,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
                  .defaultValue = 1.f,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::FIRED,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Timer", "Delay"},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryTime,
                  },
          },
  };
};
} // namespace diamond::engine
