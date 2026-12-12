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

#include "BouncyPatch.h"

#include <cmath>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/pop_extras.h>
#include <diamond/foundation/types.h>
#include "PatchState.h"

namespace diamond::engine {

namespace {
struct BouncyPatchState : PatchState {
  Bool existedLastFrame_ = false;
  Value value_ = 0.0;
  Value velocity_ = 0.0;
};
} // anonymous namespace

std::unique_ptr<PatchState> BouncyPatch::initialState() const {
  return std::make_unique<BouncyPatchState>();
};

template <enum Type T, Subtype S>
void BouncyPatch::evaluateType(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);
  const Loop& inputLoopBounciness = ctx.readLoop(Ports::BOUNCINESS);
  const Loop& inputLoopSpeed = ctx.readLoop(Ports::SPEED);

  Loop outputLoop = ctx.copyOutputLoop(Ports::OUTPUT, inputLoopCount);

  bool anyNotStable = false;

  const Float dt =
      ctx.frameDeltaTime() / Animation::CurrentAnimationSlowingMultiplier();
  using cppT = typename CppType<T>::type;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<BouncyPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    const auto existedLastFrame = state->existedLastFrame_;
    state->existedLastFrame_ = true;

    // If we didn't exist on the last frame, then we just jump straight to the
    // end value. This happens on the first frame or when the loop count
    // increases.
    if (!existedLastFrame) {
      const Value& output = valueAtLoopIndex(inputLoopValue, loopIndex);
      outputLoop[loopIndex] = output;
      state->value_ = output;
      state->velocity_ = 0;
      continue;
    }

    const cppT target = valueAtLoopIndex(inputLoopValue, loopIndex);

    cppT value = state->value_;
    cppT velocity = state->velocity_;

    Float friction = 0;
    Float tension = 0;
    convertSpeedAndBouncinessToFrictionAndTension(
        valueAtLoopIndex(inputLoopSpeed, loopIndex),
        valueAtLoopIndex(inputLoopBounciness, loopIndex),
        friction,
        tension);

    const Float mass = 1.0;

    // The worst integration evar
    int n = 8;
    for (int i = 0; i < n; i++) {
      const cppT acceleration =
          (tension / mass) * (target - value) - (friction / mass) * velocity;
      value += dt / n * velocity;
      velocity += acceleration * dt / n;
    }

    // If we would stop evaluating after this evaluation, snap the value to the
    // target value so we aren't off by the threshold, which can be seen when
    // the value is used downstream.
    const bool isStable =
        diamond::animation::isStable(value, target, velocity, T);
    if (isStable) {
      value = target;
    }

    state->velocity_ = velocity;

    // if value == target, pass value port directly to preserve source
    if (diamond::animation::valueEqual(value, target)) {
      const Value& output = valueAtLoopIndex(inputLoopValue, loopIndex);
      state->value_ = output;
      outputLoop[loopIndex] = output;
    } else {
      state->value_ = value;
      outputLoop[loopIndex] = value;
    }

    if (!anyNotStable && !isStable) {
      anyNotStable = true;
    }
  }

  ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));

  // Scheduled on run loop while any not stable.
  if (anyNotStable) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

template <>
void BouncyPatch::evaluateType<Type::COLOR>(
    IPatchEvaluationContext& ctx) const {
  // Delegate to VEC4: Value's FloatVec4 conversion extracts first color,
  // and EvalPort casts the FloatVec4 output back to GradientColor.
  evaluateType<Type::VEC4>(ctx);
}
} // namespace diamond::engine
