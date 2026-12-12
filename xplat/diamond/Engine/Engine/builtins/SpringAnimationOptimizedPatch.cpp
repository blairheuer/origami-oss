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

#include "SpringAnimationOptimizedPatch.h"

#include <cmath>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/spring_solver.h>
#include "PatchState.h"
#include "SpringAnimationOptimizations.h"

namespace diamond::engine {

namespace {

struct SpringAnimationOptimizedPatchState : PatchState {
  Bool existedLastFrame_ = false;
  OptimizedSpringAnimationWrapper springSolver_;
  Value value_ = 0.0;
  Value velocity_ = 0.0;
  Value lastInitialVelocity_ = 0.0;
  Bool gestureWasActive_ = false;
};

} // anonymous namespace

std::unique_ptr<PatchState> SpringAnimationOptimizedPatch::initialState()
    const {
  auto initialState = std::make_unique<SpringAnimationOptimizedPatchState>();
  return initialState;
};

template <enum Type T, Subtype S>
void SpringAnimationOptimizedPatch::evaluateType(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopNumber = ctx.readLoop(Ports::Number);
  const Loop& inputLoopMass = ctx.readLoop(Ports::Mass);
  const Loop& inputLoopTension = ctx.readLoop(Ports::Tension);
  const Loop& inputLoopFriction = ctx.readLoop(Ports::Friction);
  const Loop& inputLoopGestureActive = ctx.readLoop(Ports::GestureActive);
  const Loop& inputLoopGestureVelocity = ctx.readLoop(Ports::GestureVelocity);

  Loop outputLoop = ctx.copyOutputLoop(Ports::Output, inputLoopCount);

  using cppT = typename CppType<T>::type;
  const Float time = ctx.frameTime();
  const Float dt = 1.0 / ctx.frameRate();
  bool anyNotStable = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<SpringAnimationOptimizedPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    const auto existedLastFrame = state->existedLastFrame_;
    state->existedLastFrame_ = true;

    const Value& number = valueAtLoopIndex(inputLoopNumber, loopIndex);

    // Early exit for first frame
    if (!existedLastFrame) {
      outputLoop[loopIndex] = number;
      state->value_ = number;
      state->velocity_ = 0.;
      continue;
    }

    const Float mass = valueAtLoopIndex(inputLoopMass, loopIndex);
    const Float tension = valueAtLoopIndex(inputLoopTension, loopIndex);
    const Float friction = valueAtLoopIndex(inputLoopFriction, loopIndex);

    const bool gestureActive =
        valueAtLoopIndex(inputLoopGestureActive, loopIndex);
    if (gestureActive ||
        (math::FloatIsZero(tension) && math::FloatIsZero(friction))) {
      outputLoop[loopIndex] = number;
      state->value_ = number;
      state->velocity_ = 0.;
      state->lastInitialVelocity_ =
          valueAtLoopIndex(inputLoopGestureVelocity, loopIndex);
      state->gestureWasActive_ = gestureActive;
      continue;
    }

    const cppT target = number;
    cppT value = state->value_;
    Value velocity = state->velocity_;

    // Handle gesture transition
    if (state->gestureWasActive_ && !gestureActive) {
      velocity = state->lastInitialVelocity_;
      state->gestureWasActive_ = false;
    }

    // Update spring constants and solve
    state->springSolver_.setConstants(tension, friction, mass);
    state->springSolver_.solve(target, value, velocity, time, dt);

    value = state->springSolver_.value();
    velocity = state->springSolver_.velocity();

    // Stability check and snapping
    if (diamond::animation::isStable(value, target, velocity, T)) {
      value = target;
    } else {
      anyNotStable = true;
    }

    // Update output
    if (value == target) {
      outputLoop[loopIndex] = number;
      state->value_ = number;
    } else {
      outputLoop[loopIndex] = value;
      state->value_ = value;
    }
    state->velocity_ = velocity;
  }

  ctx.writeLoop(Ports::Output, std::move(outputLoop));

  if (anyNotStable) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

template <>
void SpringAnimationOptimizedPatch::evaluateType<Type::COLOR>(
    IPatchEvaluationContext& ctx) const {
  // Delegate to VEC4: Value's FloatVec4 conversion extracts first color,
  // and EvalPort casts the FloatVec4 output back to GradientColor.
  evaluateType<Type::VEC4>(ctx);
}

} // namespace diamond::engine
