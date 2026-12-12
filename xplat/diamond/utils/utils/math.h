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

#include <cfloat>
#include <cmath>
#include <optional>

namespace diamond::math {
// From
inline bool FloatsEqualWithTolerance(float f1, float f2, float tolerance) {
  // NOTE: When people specify their own tolerance, it will likely be a large
  // enough magnitude that it does not need and furthermore breaks the
  // `__FLT_EPSILON__ * fabs(d1 + d2)` check in the normal FloatsEqual below, so
  // only do the basic check here.
  return fabsf(f1 - f2) < tolerance;
}

inline bool FloatsEqual(float f1, float f2) {
  const float absoluteDifference = fabsf(f1 - f2);
  return (absoluteDifference < __FLT_EPSILON__ * fabsf(f1 + f2)) ||
      (fabsf(f1 - f2) < __FLT_MIN__);
}

inline bool OptionalFloatsEqual(
    std::optional<float> f1,
    std::optional<float> f2) {
  if (f1.has_value()) {
    if (f2.has_value()) {
      // Both have values, so return result of FloatsEqual with values.
      return FloatsEqual(*f1, *f2);
    } else {
      // f1 has value, but f2 does not, so not equal.
      return false;
    }
  } else if (f2.has_value()) {
    // f2 has value, but f1 does not, so not equal.
    return false;
  } else {
    // Neither has value, so equal.
    return true;
  }
}

inline bool FloatsEqualWithTolerance(double d1, double d2, double tolerance) {
  // NOTE: When people specify their own tolerance, it will likely be a large
  // enough magnitude that it does not need and furthermore breaks the
  // `__DBL_EPSILON__ * fabs(d1 + d2)` check in the normal FloatsEqual below,
  // so only do the basic check here.
  return fabs(d1 - d2) < tolerance;
}

inline bool FloatsEqual(double d1, double d2) {
  const double absoluteDifference = fabs(d1 - d2);
  return (absoluteDifference < __DBL_EPSILON__ * fabs(d1 + d2)) ||
      (absoluteDifference < __DBL_MIN__);
}

inline bool FloatIsZero(float d) {
  return std::abs(d) < __FLT_EPSILON__;
}

inline bool FloatIsZero(double d) {
  return std::abs(d) < __DBL_EPSILON__;
}

inline float epsilonRound(float v, float l) {
  if (FloatsEqual(v, l)) {
    return l;
  }
  return v;
}

inline double epsilonRound(double v, double l) {
  if (FloatsEqual(v, l)) {
    return l;
  }
  return v;
}
} // namespace diamond::math
