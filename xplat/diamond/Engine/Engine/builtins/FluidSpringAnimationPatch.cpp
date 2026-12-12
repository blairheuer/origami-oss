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

#include "FluidSpringAnimationPatch.h"

#include <algorithm>
#include <cmath>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/analytic_spring_solver.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/editor_data.h>
#include "PatchState.h"

namespace diamond::engine {

namespace {

// Wraps `AnalyticSpringSolver4d`, converting between `Value` and `FloatVec4`.
// The solver works in displacement-from-target space (p = value - target), so
// the tracked velocity is simply the velocity of the value itself -- a gesture
// velocity can therefore be handed off directly with no sign conversion.
class FluidSpringAnimationWrapper {
 private:
  AnalyticSpringSolver4d springSolver_;
  Value velocity_ = 0.;
  Value value_ = 0.;

 public:
  void setConstants(double k, double b, double m) {
    springSolver_.setConstants(k, b, m);
  }

  void solve(
      const Value& target,
      const Value& value,
      const Value& velocity,
      Float dt) {
    FloatVec4 vecTarget = target;
    FloatVec4 vecValue = value;
    FloatVec4 vecVelocity = velocity;

    AnalyticSpringState4d state;
    state.p = vecValue - vecTarget;
    state.v = vecVelocity;
    springSolver_.advance(state, dt);

    velocity_ = killNaNs(state.v);

    auto computeVal = [](Float t, Float p) {
      Float r = t + p;
      if (std::isnan(r) || std::isinf(r)) {
        r = t;
      }
      return r;
    };

    value_ = FloatVec4{
        computeVal(vecTarget.x, state.p.x),
        computeVal(vecTarget.y, state.p.y),
        computeVal(vecTarget.z, state.p.z),
        computeVal(vecTarget.w, state.p.w)};
  }

  Value velocity() const {
    return velocity_;
  }

  Value value() const {
    return value_;
  }
};

struct FluidSpringAnimationPatchState : PatchState {
  Bool existedLastFrame_ = false;
  FluidSpringAnimationWrapper springSolver_;
  Value value_ = 0.0;
  Value velocity_ = 0.0;
  Value lastInitialVelocity_ = 0.0;
  Bool gestureWasActive_ = false;
};

// Converts SwiftUI fluid-spring params (response, damping fraction) to the
// stiffness/damping the solver uses, assuming unit mass (mass cancels out of
// this parameterization). Matches the math in `convertResponseAndDamping
// Fraction` in pop_extras.cpp.
void responseAndDampingToConstants(
    Float response,
    Float damping,
    double& k,
    double& b) {
  k = std::pow(2.0 * M_PI / response, 2.0);
  b = 4.0 * M_PI * damping / response;
}

} // namespace

std::unique_ptr<PatchState> FluidSpringAnimationPatch::initialState() const {
  return std::make_unique<FluidSpringAnimationPatchState>();
};

template <enum Type T, Subtype S>
void FluidSpringAnimationPatch::evaluateType(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopNumber = ctx.readLoop(Ports::Number);
  const Loop& inputLoopResponse = ctx.readLoop(Ports::Response);
  const Loop& inputLoopDamping = ctx.readLoop(Ports::Damping);
  const Loop& inputLoopGestureActive = ctx.readLoop(Ports::GestureActive);
  const Loop& inputLoopGestureVelocity = ctx.readLoop(Ports::GestureVelocity);

  Loop outputLoop = ctx.copyOutputLoop(Ports::Output, inputLoopCount);
  Loop outputLoopSettled = ctx.copyOutputLoop(Ports::Settled, inputLoopCount);

  using cppT = typename CppType<T>::type;
  const Float dt =
      ctx.frameDeltaTime() / Animation::CurrentAnimationSlowingMultiplier();

  bool anyNotStable = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<FluidSpringAnimationPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    const auto existedLastFrame = state->existedLastFrame_;
    state->existedLastFrame_ = true;

    const Value& number = valueAtLoopIndex(inputLoopNumber, loopIndex);

    // If we didn't exist on the last frame, then we just jump straight to the
    // end value. This happens on the first frame or when the loop count
    // increases.
    if (!existedLastFrame) {
      outputLoop[loopIndex] = number;
      outputLoopSettled[loopIndex] = Value(true);
      state->value_ = number;
      state->velocity_ = 0.;
      continue;
    }

    const Float rawResponse = valueAtLoopIndex(inputLoopResponse, loopIndex);
    const Float rawDamping = valueAtLoopIndex(inputLoopDamping, loopIndex);
    const Float response = std::max(0.0, rawResponse);
    const Float damping = std::max(0.0, rawDamping);

    const bool gestureActive =
        valueAtLoopIndex(inputLoopGestureActive, loopIndex);

    // While a gesture drives the value, or when the spring is degenerate (a
    // zero response has no defined frequency), pass the value straight through
    // and remember the latest gesture velocity for the eventual handoff.
    if (gestureActive || math::FloatIsZero(response)) {
      outputLoop[loopIndex] = number;
      // An active gesture is driving the value, so it isn't settled. A
      // degenerate spring (no gesture) snaps to the target and is at rest.
      outputLoopSettled[loopIndex] = Value(!gestureActive);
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

    // If the gesture just ended, seed the animation with the gesture's lift-off
    // velocity so it continues fluidly.
    if (state->gestureWasActive_ && !gestureActive) {
      velocity = state->lastInitialVelocity_;
      state->gestureWasActive_ = false;
    }

    double k = 0.0;
    double b = 0.0;
    responseAndDampingToConstants(response, damping, k, b);

    state->springSolver_.setConstants(k, b, 1.0);
    state->springSolver_.solve(target, value, velocity, dt);

    value = state->springSolver_.value();
    velocity = state->springSolver_.velocity();

    // If we would stop evaluating after this evaluation, snap the value to the
    // target value so we aren't off by the threshold, which can be seen when
    // the value is used downstream.
    if (diamond::animation::isStable(value, target, velocity, T)) {
      value = target;
    } else if (!anyNotStable) {
      anyNotStable = true;
    }

    // The spring has settled once it has snapped to (equals) its target.
    const bool settled = (value == target);
    outputLoopSettled[loopIndex] = Value(settled);

    // if value == target, pass value port directly to preserve source
    if (settled) {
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
  ctx.writeLoop(Ports::Settled, std::move(outputLoopSettled));

  if (anyNotStable) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

template <>
void FluidSpringAnimationPatch::evaluateType<Type::COLOR>(
    IPatchEvaluationContext& ctx) const {
  // Delegate to VEC4: Value's FloatVec4 conversion extracts first color,
  // and EvalPort casts the FloatVec4 output back to GradientColor.
  evaluateType<Type::VEC4>(ctx);
}

} // namespace diamond::engine
