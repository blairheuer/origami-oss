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

#include "SpringAnimationPatch.h"

#include <cmath>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/spring_solver.h>
#include "PatchState.h"

namespace diamond::engine {

namespace {

class SpringAnimationWrapper {
 private:
  SpringSolver4d springSolver_ = SpringSolver4d(0., 0.);
  Value velocity_ = 0.;
  Value value_ = 0.;

 public:
  void setConstants(double k, double b, double m) {
    springSolver_.setConstants(k, b, m);
  }

  void setThreshold(double t) {
    springSolver_.setThreshold(t);
  }

  void solve(Value target, Value value, Value velocity, Float time, Float dt) {
    FloatVec4 vecTarget = target;
    FloatVec4 vecValue = value;
    FloatVec4 vecVelocity = velocity;

    SSState4d springState;
    springState.p = FloatVec4{
        vecTarget.x - vecValue.x,
        vecTarget.y - vecValue.y,
        vecTarget.z - vecValue.z,
        vecTarget.w - vecValue.w};

    springState.v =
        FloatVec4{vecVelocity.x, vecVelocity.y, vecVelocity.z, vecVelocity.w};
    springSolver_.advance(springState, time, dt);

    velocity_ = killNaNs(
        FloatVec4{
            springState.v.x,
            springState.v.y,
            springState.v.z,
            springState.v.w});

    auto computeVal = [](Float t, Float v) {
      Float r = t - v;
      if (std::isnan(r) || std::isinf(r)) {
        r = t;
      }
      return r;
    };

    value_ = FloatVec4{
        computeVal(vecTarget.x, springState.p.x),
        computeVal(vecTarget.y, springState.p.y),
        computeVal(vecTarget.z, springState.p.z),
        computeVal(vecTarget.w, springState.p.w)};
  }

  Value velocity() const {
    return velocity_;
  }

  Value value() const {
    return value_;
  }
};

struct SpringAnimationPatchState : PatchState {
  Bool existedLastFrame_ = false;
  SpringAnimationWrapper springSolver_;
  Value value_ = 0.0;
  Value velocity_ = 0.0;
  Value lastInitialVelocity_ = 0.0;
  Bool gestureWasActive_ = false;
};

} // namespace

std::unique_ptr<PatchState> SpringAnimationPatch::initialState() const {
  auto initialState = std::make_unique<SpringAnimationPatchState>();
  initialState->springSolver_.setThreshold(
      diamond::animation::kAnimationVelocityTolerance);
  return initialState;
};

template <enum Type T, Subtype S>
void SpringAnimationPatch::evaluateType(IPatchEvaluationContext& ctx) const {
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
  const Float dt =
      ctx.frameDeltaTime() / Animation::CurrentAnimationSlowingMultiplier();

  bool anyNotStable = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<SpringAnimationPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    const auto existedLastFrame = state->existedLastFrame_;
    state->existedLastFrame_ = true;

    const Value& number = valueAtLoopIndex(inputLoopNumber, loopIndex);

    // If we didn't exist on the last frame, then we just jump straight to the
    // end value. This happens on the first frame or when the loop count
    // increases.
    if (!existedLastFrame) {
      // pass value directly to preserve source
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
      // pass value directly to preserve source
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

    // If the interaction port is changes from on to off, animation should begin
    // so seed the animation with the last stored velocity.
    if (state->gestureWasActive_ && !gestureActive) {
      velocity = state->lastInitialVelocity_;
      state->gestureWasActive_ = false;
    }

    state->springSolver_.setConstants(tension, friction, mass);

    state->springSolver_.solve(target, value, velocity, time, dt);

    value = state->springSolver_.value();
    velocity = state->springSolver_.velocity();

    // If we would stop evaluating after this evaluation, snap the value to the
    // target value so we aren't off by the threshold, which can be seen when
    // the value is used downstream.
    if (diamond::animation::isStable(value, target, velocity, T)) {
      value = target;
    } else if (!anyNotStable) {
      // Not stable, so will need to keep running.
      anyNotStable = true;
    }

    // if value == target, pass value port directly to preserve source
    if (value == target) {
      outputLoop[loopIndex] = number;
      state->value_ = number;
      state->velocity_ = velocity;
    } else {
      outputLoop[loopIndex] = value;
      state->value_ = value;
      state->velocity_ = velocity;
    }
  }

  ctx.writeLoop(Ports::Output, std::move(outputLoop));

  if (anyNotStable) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

template <>
void SpringAnimationPatch::evaluateType<Type::COLOR>(
    IPatchEvaluationContext& ctx) const {
  // Delegate to VEC4: Value's FloatVec4 conversion extracts first color,
  // and EvalPort casts the FloatVec4 output back to GradientColor.
  evaluateType<Type::VEC4>(ctx);
}
} // namespace diamond::engine
