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

#include "easing_functions.h"

namespace diamond::engine {
#pragma mark - Easing Function Constants

std::vector<std::string> easingFunctionNames() {
  // NOTE: Make sure that this lines up with the order defined in
  // EasingFunction.
  return {
      "Linear", // EasingFunction::Linear
      "Quadratic In", // EasingFunction::QuadraticIn
      "Quadratic Out", // EasingFunction::QuadraticOut
      "Quadratic In-Out", // EasingFunction::QuadraticInOut
      "Cubic In", // EasingFunction::CubicIn
      "Cubic Out", // EasingFunction::CubicOut
      "Cubic In-Out", // EasingFunction::CubicInOut
      "Exponential In", // EasingFunction::ExponentialIn
      "Exponential Out", // EasingFunction::ExponentialOut
      "Exponential In-Out", // EasingFunction::ExponentialInOut
      "Sinusoidal In", // EasingFunction::SinusoidalIn
      "Sinusoidal Out", // EasingFunction::SinusoidalOut
      "Sinusoidal In-Out", // EasingFunction::SinusoidalInOut
  };
}

#pragma mark - Helpers

Value ease(enum EasingFunction curve, Value start, Value end, Float percent) {
  Type type = end.type(); // Differing types is possible, but we'll just cast
                          // the start to the end.

  if (curve < EasingFunction::Linear ||
      curve > EasingFunction::SinusoidalInOut) {
    curve = EasingFunction::Linear;
  }

  Value output;
  if (type == Type::INTEGER) {
    output = ease(curve, Integer(start), Integer(end), percent);
  } else if (
      type == Type::FLOAT || type == Type::DIMENSION || type == Type::SPACING) {
    output = ease(curve, Float(start), Float(end), percent);
  } else if (
      type == Type::VEC2 || type == Type::DIMENSION_VEC2 ||
      type == Type::SPACING_VEC2) {
    output = ease(curve, FloatVec2(start), FloatVec2(end), percent);
  } else if (type == Type::VEC3) {
    output = ease(curve, FloatVec3(start), FloatVec3(end), percent);
  } else if (type == Type::VEC4) {
    output = ease(curve, FloatVec4(start), FloatVec4(end), percent);
  } else if (type == Type::COLOR) {
    // Extract first color as FloatVec4, ease, then wrap back
    const Color startColor = GradientColor(start).getFirstColor();
    const Color endColor = GradientColor(end).getFirstColor();
    FloatVec4 result = ease(
        curve,
        FloatVec4{startColor.x, startColor.y, startColor.z, startColor.w},
        FloatVec4{endColor.x, endColor.y, endColor.z, endColor.w},
        percent);
    output =
        Value(GradientColor(Color{result.x, result.y, result.z, result.w}));
  }
  return output;
}
} // namespace diamond::engine
