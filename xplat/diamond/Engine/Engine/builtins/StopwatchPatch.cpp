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

#include "StopwatchPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include "PatchState.h"

namespace diamond::engine {
struct StopwatchPatchState : PatchState {
  bool running_ = false;
  Float startTime_ = 0.0;
  Float accumulatedRunningTime_ = 0.0;
};

std::unique_ptr<PatchState> StopwatchPatch::initialState() const {
  return std::make_unique<StopwatchPatchState>();
};

void StopwatchPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopStart = ctx.readLoop(Ports::Start);
  const Loop& inputLoopStop = ctx.readLoop(Ports::Stop);
  const Loop& inputLoopReset = ctx.readLoop(Ports::Reset);

  Loop outputLoop = ctx.copyOutputLoop(Ports::Time, inputLoopCount);

  const Float now = ctx.frameTime();

  bool anyRunning = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<StopwatchPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    // Pull out the previous state to work from.
    bool running = state->running_;
    Float startTime = state->startTime_;
    Float accumulatedRunningTime = state->accumulatedRunningTime_;

    // When not running, we ignore stop and only start if start pulsed.
    if (!running) {
      const bool start = valueAtLoopIndex(inputLoopStart, loopIndex);
      if (start) {
        startTime = now;
        running = true;
      }
    }

    // When running, we ignore start and only stop if stop pulsed.
    if (running) {
      const bool stop = valueAtLoopIndex(inputLoopStop, loopIndex);
      if (stop) {
        accumulatedRunningTime += now - startTime;
        startTime = 0.;
        running = false;
      }
    }

    // Update current running time if running.
    Float currentRunningTime = 0.;
    if (startTime > 0.) {
      currentRunningTime = now - startTime;
    }

    // Whenever reset is pulsed, we will reset, regardless of other state.
    const bool reset = valueAtLoopIndex(inputLoopReset, loopIndex);
    if (reset) {
      startTime = running ? now : 0.;
      accumulatedRunningTime = 0.;
      currentRunningTime = 0.;
    }

    // Update next state and set output.
    state->running_ = running;
    state->startTime_ = startTime;
    state->accumulatedRunningTime_ = accumulatedRunningTime;

    // Output the current time plus the already accumulated time.
    outputLoop[loopIndex] = currentRunningTime + accumulatedRunningTime;

    if (!anyRunning && running) {
      anyRunning = true;
    }
  }

  ctx.writeLoop(Ports::Time, std::move(outputLoop));

  // Schedule on next frame if any running
  if (anyRunning) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch StopwatchPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::STOPWATCH,
      .name = "Stopwatch",
      .prototype = "builtin.stopwatch",
      .inputs =
          {
              Port{
                  .name = "Start",
                  .tag = Ports::Start,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Stop",
                  .tag = Ports::Stop,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Reset",
                  .tag = Ports::Reset,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Time",
                  .tag = Ports::Time,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryTime,
                  },
          },
  };
};
} // namespace diamond::engine
