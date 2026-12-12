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

#include "ClassicAnimationPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/subtypes.h>
#include "PatchState.h"

namespace diamond::engine {
namespace {
struct ClassicAnimationPatchState : PatchState {
  Bool smoothing_ = false;
  Bool existedLastFrame_ = false;
  Value startValue_ = {0};
  Float startTime_ = 0.0;
  Value lastValue_ = {0};
  Bool animationsSlowed_ = false;
  Type type_ = Type::FLOAT;
};
} // namespace

std::unique_ptr<PatchState> ClassicAnimationPatch::initialState() const {
  return std::make_unique<ClassicAnimationPatchState>();
}

template <enum Type T, Subtype S>
void ClassicAnimationPatch::evaluateType(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopNumber = ctx.readLoop(Ports::Number);
  const Loop& inputLoopCurve = ctx.readLoop(Ports::Curve);
  const Loop& inputLoopDuration = ctx.readLoop(Ports::Duration);

  Loop outputLoop = ctx.copyOutputLoop(Ports::Progress, inputLoopCount);

  const Float now = ctx.frameTime();
  const Float minimumEpsilon = std::numeric_limits<Float>::epsilon();
  using cppT = typename CppType<T>::type;

  bool anySmoothing = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<ClassicAnimationPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    const auto existedLastFrame = state->existedLastFrame_;
    state->existedLastFrame_ = true;

    const Value& number = valueAtLoopIndex(inputLoopNumber, loopIndex);

    // If we didn't exist on the last frame, then we just jump straight to the
    // end value. This happens on the first frame or when the loop count
    // increases.
    if (!existedLastFrame) {
      outputLoop[loopIndex] = number;
      state->lastValue_ = number;
      continue;
    }

    Value startValue;
    Float startTime;
    if (!state->smoothing_ || ctx.anyInputDirty()) {
      startValue = state->lastValue_;
      startTime = now;
    } else {
      startValue = state->startValue_;
      startTime = state->startTime_;
    }

    Float elapsedTime = (now - startTime);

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

    // To make animations run slower, we just slow down the elapsed time (or the
    // delta time) depending on the implementation. Here we opt for slowing the
    // elapsed time.
    elapsedTime =
        (now - startTime) / Animation::CurrentAnimationSlowingMultiplier();

    const Float duration = valueAtLoopIndex(inputLoopDuration, loopIndex);
    const Float percent =
        duration > minimumEpsilon ? std::min(elapsedTime / duration, 1.0) : 1.0;

    // if percent is 1. then pass Number directly to maintain source
    if (math::FloatsEqual(percent, 1.)) {
      outputLoop[loopIndex] = number;
      state->lastValue_ = number;
    }
    // otherwise ease
    else {
      enum EasingFunction curve = static_cast<enum EasingFunction>(
          static_cast<Integer>(valueAtLoopIndex(inputLoopCurve, loopIndex)));
      const cppT endValue = number;

      Value output = ease(curve, startValue, endValue, percent);

      outputLoop[loopIndex] = output;
      state->lastValue_ = std::move(output);
    }

    state->type_ = T;
    state->startValue_ = startValue;
    state->startTime_ = startTime;
    state->smoothing_ = (percent < 1.0);

    if (!anySmoothing && state->smoothing_) {
      anySmoothing = true;
    }
  }

  ctx.writeLoop(Ports::Progress, std::move(outputLoop));

  // Run on the next frame is still animating.
  if (anySmoothing) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}
} // namespace diamond::engine
