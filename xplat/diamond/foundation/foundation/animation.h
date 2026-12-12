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

#pragma once

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
class Animation {
 public:
  static void SetAnimationsSlowed(bool slowed) {
    _animationsSlowed = slowed;
  }

  static bool AnimationsSlowed() {
    return _animationsSlowed;
  }

  static float CurrentAnimationSlowingMultiplier() {
    if (_animationsSlowed) {
      return AnimationSlowFactor();
    } else {
      return 1.0;
    }
  }

  static float AnimationSlowFactor() {
    return 10.0; // Standard value from UIAnimationDragCoefficient (Private API)
  }

 private:
  static bool _animationsSlowed;
};
} // namespace diamond::engine

namespace diamond::animation {

using diamond::engine::Float;
using diamond::engine::Type;
using diamond::engine::Value;

const Float kAnimationVelocityTolerance = 0.0001;

// NOTE: We currently show 5 significant digits, so we have to make sure we stop
// after getting 5, so we aren't left with 0.00001 showing for what should be a
// whole number.
const Float kAnimationValueTolerance = 0.000001;

template <typename T>
bool velocityEqual(T a, T b) {
  return diamond::engine::lt(
      diamond::engine::abs(a - b), kAnimationVelocityTolerance);
}

template <typename T>
bool valueEqual(T a, T b) {
  return diamond::engine::lt(
      diamond::engine::abs(a - b), kAnimationValueTolerance);
}

/// Returns whether the animation should be considered stable.
bool isStable(
    const Value& value,
    const Value& target,
    const Value& velocity,
    const Type T);

} // namespace diamond::animation
