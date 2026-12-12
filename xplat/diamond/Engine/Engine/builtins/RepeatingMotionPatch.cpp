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

#include "RepeatingMotionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/easing_functions.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include "PatchState.h"

namespace diamond::engine {
struct RepeatingMotionPatchState : PatchState {
  Bool increasing_ = true;
  Float startTime_ = 0.0;
  Float elapsedTime_ = 0.0;
  Float progress_ = 0.0;
  Bool animationsSlowed_ = false;
  FrameNumber lastFrameNumber_ = 0;
};

std::unique_ptr<PatchState> RepeatingMotionPatch::initialState() const {
  return std::make_unique<RepeatingMotionPatchState>();
}

void RepeatingMotionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Float now = ctx.frameTime();
  const FrameNumber currentFrameNumber = ctx.frameNumber();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopDuration = ctx.readLoop(Ports::Duration);
  const Loop& inputLoopCurve = ctx.readLoop(Ports::Curve);
  const Loop& inputLoopReset = ctx.readLoop(Ports::Reset);
  const Loop& inputLoopMirror = ctx.readLoop(Ports::Mirror);

  Loop outputLoop = ctx.copyOutputLoop(Ports::Progress, inputLoopCount);

  bool anyEnabled = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<RepeatingMotionPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    Bool increasing = state->increasing_;
    Float startTime = state->startTime_ ?: now;
    Float elapsedTime = state->elapsedTime_;
    Float progress = state->progress_;

    const Bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
    const Float duration = valueAtLoopIndex(inputLoopDuration, loopIndex);
    const enum EasingFunction curve = static_cast<enum EasingFunction>(
        static_cast<Integer>(valueAtLoopIndex(inputLoopCurve, loopIndex)));
    const Bool mirror = valueAtLoopIndex(inputLoopMirror, loopIndex);

    // Reset if the duration or motion changes or the reset port has been
    // pulsed.
    if ((valueAtLoopIndex(inputLoopReset, loopIndex) &&
         ctx.isDirtyAtLoopIndex(Ports::Reset, loopIndex)) ||
        ctx.isDirtyAtLoopIndex(Ports::Duration, loopIndex) ||
        ctx.isDirtyAtLoopIndex(Ports::Mirror, loopIndex)) {
      increasing = true;
      startTime = now;
      elapsedTime = 0.0;
      progress = 0.0;
    }

    // Check if one or more frames were skipped, either from being disabled or
    // from the container being frozen
    bool skippedFrames =
        (startTime < now) && (currentFrameNumber - state->lastFrameNumber_) > 1;
    state->lastFrameNumber_ = currentFrameNumber;

    // If we are being enabled on this pass, then we need to adjust the
    // startTime based on how much time had elapsed last time we were ran.
    if (skippedFrames) {
      startTime = (now - elapsedTime);
    } else if (!enabled) {
      // If disabled, then stop any further execution here.
      outputLoop[loopIndex] = progress;
      state->increasing_ = increasing;
      state->progress_ = progress;
      state->startTime_ = startTime;
      state->elapsedTime_ = elapsedTime;
      continue;
    }

    // If we're switching from not slowed animations, to slowed animations, or
    // the reverse, we reset the start time to what it would've been without the
    // animation slowing applied. This ensures that the animation doesn't jump
    // or look super weird when toggling between the two timespaces.
    if (!state->animationsSlowed_ && Animation::AnimationsSlowed()) {
      startTime =
          (now -
           (elapsedTime * Animation::CurrentAnimationSlowingMultiplier()));
      state->animationsSlowed_ = true;
    } else if (state->animationsSlowed_ && !Animation::AnimationsSlowed()) {
      startTime = (now - (elapsedTime / Animation::AnimationSlowFactor()));
      state->animationsSlowed_ = false;
    }

    // Update elapsed time
    // Apply animation slowing if needed.
    elapsedTime =
        (now - startTime) / Animation::CurrentAnimationSlowingMultiplier();

    // Calculate the new progress, mirroring if we are decreasing.
    const Float minimumEpsilon = std::numeric_limits<Float>::epsilon();
    if (duration < minimumEpsilon) {
      progress =
          0.0; // stick to no progress when duration is negligible or negative
    } else {
      Float percent = std::min(elapsedTime / duration, 1.0);
      if (!increasing) {
        percent = 1 - percent;
      }
      progress = ease(curve, 0.0, 1.0, percent);
    }

    outputLoop[loopIndex] = progress;

    // We also need to slow the total duration (if needed) as that's what'll be
    // applied to reset the animation.
    if (elapsedTime >= duration) {
      if (mirror) {
        increasing = !increasing;
        startTime += duration * Animation::CurrentAnimationSlowingMultiplier();
      } else {
        startTime += duration * Animation::CurrentAnimationSlowingMultiplier();
      }
    }

    // update elapsed time
    elapsedTime *= Animation::CurrentAnimationSlowingMultiplier();

    state->increasing_ = increasing;
    state->startTime_ = startTime;
    state->elapsedTime_ = elapsedTime;
    state->progress_ = progress;

    if (!anyEnabled && enabled) {
      anyEnabled = true;
    }
  }

  ctx.writeLoop(Ports::Progress, std::move(outputLoop));

  // If any enabled, schedule for the next frame to keep going.
  if (anyEnabled) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch RepeatingMotionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::REPEATING_MOTION,
      .name = "Repeating Animation",
      .prototype = "builtin.repeatingMotion",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Duration",
                  .tag = Ports::Duration,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 1.0,
              },
              Port{
                  .name = "Curve",
                  .tag = Ports::Curve,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = EasingFunction::QuadraticInOut,
                  .editorData =
                      PortEditorData{
                          .enumOptions = easingFunctionNames(),
                      },
              },
              Port{
                  .name = "Mirrored",
                  .tag = Ports::Mirror,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Reset",
                  .tag = Ports::Reset,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::Progress,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData = PatchEditorData{
          .libraryInfo =
              {
                  .aliases = {"Repeating Motion"},
                  .category = kEditorDataLibraryInfoCategoryAnimation,
              },
      }};
};
} // namespace diamond::engine
