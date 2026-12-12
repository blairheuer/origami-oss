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

#include "RepeatingPulsePatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/utils/math.h>
#include "PatchState.h"

namespace diamond::engine {
namespace {
struct RepeatingPulsePatchState : PatchState {
  Float lastPulseTime_ = 0.0;
};
} // namespace

std::unique_ptr<PatchState> RepeatingPulsePatch::initialState() const {
  return std::make_unique<RepeatingPulsePatchState>();
}

inline static bool
shouldPulse(const Float now, const Float frequency, const Float lastPulseTime) {
  // NOTE: We add a tolerance to the current time because our frequency and the
  // adding of it to the last pulse time can result in some lost precision which
  // make it impossible to fire once per frame when setting the frequency to
  // 1/60.
  static Float tolerance = 0.00001;
  return frequency > 0 &&
      (math::FloatIsZero(lastPulseTime) ||
       lastPulseTime + frequency <= now + tolerance);
}

void RepeatingPulsePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const FrameNumber frameNumber = ctx.frameNumber();
  const Float now = ctx.frameTime();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopFrequency = ctx.readLoop(Ports::FREQUENCY);

  Loop outputLoop = ctx.copyOutputLoop(Ports::PULSE, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<RepeatingPulsePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    Float lastPulseTime = state->lastPulseTime_;
    const bool wasOnLastFrame = static_cast<bool>(outputLoop.at(loopIndex));
    bool needsTurnOff = false;

    const Float frequency = valueAtLoopIndex(inputLoopFrequency, loopIndex);

    // Logic for when we support pulsing on subsequent frames.
    if (shouldPulse(now, frequency, lastPulseTime)) {
      // Should pulse so turn on (and force dirty if previously on).
      Value value = true;
      if (wasOnLastFrame) {
        value.setForcedDirtyOnFrameNumber(frameNumber);
      }
      needsTurnOff = true;
      lastPulseTime = now;
      outputLoop[loopIndex] = std::move(value);
    } else if (wasOnLastFrame) {
      // Should not pulse and was on last frame, so should turn off.
      outputLoop[loopIndex] = false;
      needsTurnOff = false;
    }

    // Keep running if this loop needs to be turned off or has a frequency to
    // fire again.
    if (needsTurnOff || frequency > 0) {
      needsScheduleOnRunLoopNextFrame = true;
    }

    state->lastPulseTime_ = lastPulseTime;
  }

  ctx.writeLoop(Ports::PULSE, std::move(outputLoop));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch RepeatingPulsePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::REPEATING_PULSE,
      .name = "Repeating Pulse",
      .prototype = "builtin.repeatingPulse",
      .inputs =
          {
              Port{
                  .name = "Frequency",
                  .tag = Ports::FREQUENCY,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::PULSE,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};
} // namespace diamond::engine
