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

#include <cmath>
#include <iostream>

#include <diamond/foundation/types.h>

namespace diamond::engine {
// This allows value types that are more complicated to define custom
// interpolation methods. Any other type will fallback to using the generic
// transitionValue function
namespace interpolation {
template <class T>
T transitionValue(T start, T end, Float progress) {
  return start + (end - start) * progress;
}

// This is for complex struct types deriving from CustomInterpolation
template <class T>
typename std::enable_if<std::is_base_of<CustomInterpolation<T>, T>::value, T>::
    type
    interpolate(const T& from, const T& to, double progress) {
  return from.interpolate(to, progress);
};

// This is for all other cases
template <class T>
typename std::
    enable_if<!(std::is_base_of<CustomInterpolation<T>, T>::value), T>::type
    interpolate(const T& from, const T& to, double progress) {
  return transitionValue(from, to, progress);
};
} // namespace interpolation

/*
 * The goal of this file is to make sure == * - / length() min() max() dot()
 * mod() are implemented for Integer, Float, FloatVec2, FloatVec3, FloatVec4
 */
#pragma mark - Integer operators
static inline Integer min(const Integer& a, const Integer& b) {
  return std::min(a, b);
}

static inline Integer max(const Integer& a, const Integer& b) {
  return std::max(a, b);
}

static inline Integer mod(const Integer& a, const Integer& b) {
  return a % b;
}

static inline Integer length(const Integer& a) {
  return std::abs(a);
}

#pragma mark - Float operators

static inline Float min(const Float& a, const Float& b) {
  return std::min(a, b);
}

static inline Float max(const Float& a, const Float& b) {
  return std::max(a, b);
}

static inline Float mod(const Float& a, const Float& b) {
  return std::fmod(a, b);
}

static inline Float length(const Float& a) {
  return std::abs(a);
}

static inline Float pow(const Float& a, const Float& b) {
  return std::pow(a, b);
}

static inline Float sqrt(const Float& a) {
  return a < 0.0 ? 0.0 : std::sqrt(a);
}

static inline Float abs(const Float& a) {
  return std::abs(a);
}

static inline Float clamp(const Float& p, const Float min, const Float max) {
  return std::clamp(p, min, max);
}

#pragma mark - FloatVec2 operators

static inline FloatVec2 operator+(const Float left, const FloatVec2& right) {
  return FloatVec2{left + right.x, left + right.y};
}

static inline FloatVec2 operator+(const FloatVec2& left, const Float& right) {
  return FloatVec2{left.x + right, left.y + right};
}

static inline FloatVec2 operator+(
    const FloatVec2& left,
    const FloatVec2& right) {
  return FloatVec2{left.x + right.x, left.y + right.y};
}

static inline FloatVec2 operator-(
    const FloatVec2& left,
    const FloatVec2& right) {
  return FloatVec2{left.x - right.x, left.y - right.y};
}

static inline FloatVec2 operator-(const FloatVec2& left, const Float& right) {
  return FloatVec2{left.x - right, left.y - right};
}

static inline FloatVec2 operator-(const Float& left, const FloatVec2& right) {
  return FloatVec2{left - right.x, left - right.y};
}

static inline FloatVec2 operator*(const FloatVec2& left, const Float right) {
  return FloatVec2{left.x * right, left.y * right};
}

static inline FloatVec2 operator*(const Float left, const FloatVec2& right) {
  return FloatVec2{left * right.x, left * right.y};
}

static inline FloatVec2 operator*(
    const FloatVec2& left,
    const FloatVec2& right) {
  return FloatVec2{left.x * right.x, left.y * right.y};
}

static inline FloatVec2 operator/(
    const FloatVec2& left,
    const FloatVec2& right) {
  return FloatVec2{left.x / right.x, left.y / right.y};
}

static inline FloatVec2 operator/(const FloatVec2& left, const Float right) {
  return FloatVec2{left.x / right, left.y / right};
}

static inline FloatVec2 operator-(const FloatVec2& vec) {
  return FloatVec2{-vec.x, -vec.y};
}

static inline Float dot(FloatVec2 a, FloatVec2 b) {
  return a.x * b.x + a.y * b.y;
}

static inline FloatVec2 min(const FloatVec2& a, const FloatVec2& b) {
  return FloatVec2{std::min(a.x, b.x), std::min(a.y, b.y)};
}

static inline FloatVec2 max(const FloatVec2& a, const FloatVec2& b) {
  return FloatVec2{std::max(a.x, b.x), std::max(a.y, b.y)};
}

static inline FloatVec2 mod(const FloatVec2& a, const FloatVec2& b) {
  return FloatVec2{std::fmod(a.x, b.x), std::fmod(a.y, b.y)};
}

static inline Float length(FloatVec2 v) {
  return std::sqrt(dot(v, v));
}

static inline FloatVec2 pow(const FloatVec2& a, const FloatVec2& b) {
  return FloatVec2{std::pow(a.x, b.x), std::pow(a.y, b.y)};
}

static inline FloatVec2 sqrt(const FloatVec2& a) {
  return FloatVec2{sqrt(a.x), sqrt(a.y)};
}

static inline FloatVec2 abs(const FloatVec2& a) {
  return FloatVec2{std::abs(a.x), std::abs(a.y)};
}

static inline FloatVec2
clamp(const FloatVec2& p, const Float min, const Float max) {
  return FloatVec2{std::clamp(p.x, min, max), std::clamp(p.y, min, max)};
}

#pragma mark - Dimension operators

static inline DimensionType resultTypeForDimensionMath(
    const DimensionType a,
    const DimensionType b = DimensionType::FIXED) {
  // For multiply, add, and subtract, if either operator is a percentage then we
  // want the result to be a percentage. For division, it is the numerator (left
  // operand) which determines the type. If it is a percentage then we want the
  // result to be a percentage.
  if (a == DimensionType::PERCENTAGE || b == DimensionType::PERCENTAGE) {
    return DimensionType::PERCENTAGE;
  } else {
    return DimensionType::FIXED;
  }
}

static inline Dimension operator+(const Float left, const Dimension& right) {
  return Dimension(
      resultTypeForDimensionMath(right.type), left + right.asScalar());
}

static inline Dimension operator+(const Dimension& left, const Float& right) {
  return Dimension(
      resultTypeForDimensionMath(left.type), left.asScalar() + right);
}

static inline Dimension operator+(
    const Dimension& left,
    const Dimension& right) {
  return Dimension(
      resultTypeForDimensionMath(left.type, right.type),
      left.asScalar() + right.asScalar());
}

static inline Dimension operator-(
    const Dimension& left,
    const Dimension& right) {
  return Dimension(
      resultTypeForDimensionMath(left.type, right.type),
      left.asScalar() - right.asScalar());
}

static inline Dimension operator-(const Dimension& left, const Float& right) {
  return Dimension(
      resultTypeForDimensionMath(left.type), left.asScalar() - right);
}

static inline Dimension operator-(const Float& left, const Dimension& right) {
  return Dimension(
      resultTypeForDimensionMath(right.type), left - right.asScalar());
}

static inline Dimension operator*(const Dimension& left, const Float right) {
  return Dimension(
      resultTypeForDimensionMath(left.type), left.asScalar() * right);
}

static inline Dimension operator*(const Float left, const Dimension& right) {
  return Dimension(
      resultTypeForDimensionMath(right.type), left * right.asScalar());
}

static inline Dimension operator*(
    const Dimension& left,
    const Dimension& right) {
  return Dimension(
      resultTypeForDimensionMath(left.type, right.type),
      left.asScalar() * right.asScalar());
}

static inline Dimension operator/(
    const Dimension& left,
    const Dimension& right) {
  // For division, it is the numerator (left operand) which determines the type.
  // If it is a percentage then we want the result to be a percentage. Example:
  // 50% / 10 = 5% Example: 50pts / 10% = 500pts
  return Dimension(
      resultTypeForDimensionMath(left.type),
      left.asScalar() / right.asScalar());
}

static inline Dimension operator/(const Dimension& left, const Float right) {
  return Dimension(
      resultTypeForDimensionMath(left.type), left.asScalar() / right);
}

static inline Dimension operator-(const Dimension& left) {
  return Dimension(resultTypeForDimensionMath(left.type), -left.asScalar());
}

static inline Dimension min(const Dimension& a, const Dimension& b) {
  if (a.asScalar() <= b.asScalar()) {
    return a;
  } else {
    return b;
  }
}

static inline Dimension max(const Dimension& a, const Dimension& b) {
  if (a.asScalar() >= b.asScalar()) {
    return a;
  } else {
    return b;
  }
}

static inline Dimension mod(const Dimension& a, const Dimension& b) {
  return Dimension(
      resultTypeForDimensionMath(a.type, b.type),
      std::fmod(a.asScalar(), b.asScalar()));
}

static inline Dimension pow(const Dimension& a, const Dimension& b) {
  return Dimension(
      resultTypeForDimensionMath(a.type), std::pow(a.asScalar(), b.asScalar()));
}

static inline Dimension sqrt(const Dimension& a) {
  return Dimension(resultTypeForDimensionMath(a.type), sqrt(a.asScalar()));
}

static inline Dimension abs(const Dimension& a) {
  return Dimension(resultTypeForDimensionMath(a.type), std::abs(a.asScalar()));
}

static inline Float length(const Dimension& v) {
  return std::abs(v.value);
}

static inline Dimension
clamp(const Dimension& p, const Float min, const Float max) {
  return Dimension(
      resultTypeForDimensionMath(p.type), std::clamp(p.asScalar(), min, max));
}

#pragma mark - DimensionVec2 operators

static inline DimensionVec2 operator+(
    const Float left,
    const DimensionVec2& right) {
  return DimensionVec2(left + right.x, left + right.y);
}

static inline DimensionVec2 operator+(
    const DimensionVec2& left,
    const Float& right) {
  return DimensionVec2(left.x + right, left.y + right);
}

static inline DimensionVec2 operator+(
    const DimensionVec2& left,
    const DimensionVec2& right) {
  return DimensionVec2(left.x + right.x, left.y + right.y);
}

static inline DimensionVec2 operator-(
    const DimensionVec2& left,
    const DimensionVec2& right) {
  return DimensionVec2(left.x - right.x, left.y - right.y);
}

static inline DimensionVec2 operator-(
    const DimensionVec2& left,
    const Float& right) {
  return DimensionVec2(left.x - right, left.y - right);
}

static inline DimensionVec2 operator-(
    const Float& left,
    const DimensionVec2& right) {
  return DimensionVec2(left - right.x, left - right.y);
}

static inline DimensionVec2 operator*(
    const DimensionVec2& left,
    const Float right) {
  return DimensionVec2(left.x * right, left.y * right);
}

static inline DimensionVec2 operator*(
    const Float left,
    const DimensionVec2& right) {
  return DimensionVec2(left * right.x, left * right.y);
}

static inline DimensionVec2 operator*(
    const DimensionVec2& left,
    const DimensionVec2& right) {
  return DimensionVec2(left.x * right.x, left.y * right.y);
}

static inline DimensionVec2 operator/(
    const DimensionVec2& left,
    const DimensionVec2& right) {
  return DimensionVec2(left.x / right.x, left.y / right.y);
}

static inline DimensionVec2 operator/(
    const DimensionVec2& left,
    const Float right) {
  return DimensionVec2(left.x / right, left.y / right);
}

static inline DimensionVec2 operator-(const DimensionVec2& left) {
  return DimensionVec2(-left.x, -left.y);
}

static inline DimensionVec2 min(
    const DimensionVec2& a,
    const DimensionVec2& b) {
  return DimensionVec2(
      DimensionMake(std::min(a.x.asScalar(), b.x.asScalar())),
      DimensionMake(std::min(a.y.asScalar(), b.y.asScalar())));
}

static inline DimensionVec2 max(
    const DimensionVec2& a,
    const DimensionVec2& b) {
  return DimensionVec2(
      DimensionMake(std::max(a.x.asScalar(), b.x.asScalar())),
      DimensionMake(std::max(a.y.asScalar(), b.y.asScalar())));
}

static inline DimensionVec2 mod(
    const DimensionVec2& a,
    const DimensionVec2& b) {
  return DimensionVec2(
      DimensionMake(std::fmod(a.x.asScalar(), b.x.asScalar())),
      DimensionMake(std::fmod(a.y.asScalar(), b.y.asScalar())));
}

static inline DimensionVec2 pow(
    const DimensionVec2& a,
    const DimensionVec2& b) {
  return DimensionVec2(
      DimensionMake(std::pow(a.x.asScalar(), b.x.asScalar())),
      DimensionMake(std::pow(a.y.asScalar(), b.y.asScalar())));
}

static inline DimensionVec2 sqrt(const DimensionVec2& a) {
  return DimensionVec2(
      DimensionMake(sqrt(a.x.asScalar())), DimensionMake(sqrt(a.y.asScalar())));
}

static inline DimensionVec2 abs(const DimensionVec2& a) {
  return DimensionVec2(
      DimensionMake(std::abs(a.x.asScalar())),
      DimensionMake(std::abs(a.y.asScalar())));
}

static inline Float dot(DimensionVec2 a, DimensionVec2 b) {
  return a.x.asScalar() * b.x.asScalar() + a.y.asScalar() * b.y.asScalar();
}

static inline Float length(DimensionVec2 v) {
  return std::sqrt(dot(v, v));
}

static inline DimensionVec2
clamp(const DimensionVec2& p, const Float min, const Float max) {
  return DimensionVec2(
      DimensionMake(std::clamp(p.x.asScalar(), min, max)),
      DimensionMake(std::clamp(p.y.asScalar(), min, max)));
}

#pragma mark - Spacing operators

static inline Spacing operator+(const Float left, const Spacing& right) {
  return SpacingMake(left + right.asScalar());
}

static inline Spacing operator+(const Spacing& left, const Float& right) {
  return SpacingMake(left.asScalar() + right);
}

static inline Spacing operator+(const Spacing& left, const Spacing& right) {
  return SpacingMake(left.asScalar() + right.asScalar());
}

static inline Spacing operator-(const Spacing& left, const Spacing& right) {
  return SpacingMake(left.asScalar() - right.asScalar());
}

static inline Spacing operator-(const Spacing& left, const Float& right) {
  return SpacingMake(left.asScalar() - right);
}

static inline Spacing operator-(const Float& left, const Spacing& right) {
  return SpacingMake(left - right.asScalar());
}

static inline Spacing operator*(const Spacing& left, const Float right) {
  return SpacingMake(left.asScalar() * right);
}

static inline Spacing operator*(const Float left, const Spacing& right) {
  return SpacingMake(left * right.asScalar());
}

static inline Spacing operator*(const Spacing& left, const Spacing& right) {
  return SpacingMake(left.asScalar() * right.asScalar());
}

static inline Spacing operator/(const Spacing& left, const Spacing& right) {
  return SpacingMake(left.asScalar() / right.asScalar());
}

static inline Spacing operator/(const Spacing& left, const Float right) {
  return SpacingMake(left.asScalar() / right);
}

static inline Spacing operator-(const Spacing& left) {
  return SpacingMake(-left.asScalar());
}

static inline Spacing min(const Spacing& a, const Spacing& b) {
  return SpacingMake(std::min(a.asScalar(), b.asScalar()));
}

static inline Spacing max(const Spacing& a, const Spacing& b) {
  return SpacingMake(std::max(a.asScalar(), b.asScalar()));
}

static inline Spacing mod(const Spacing& a, const Spacing& b) {
  return SpacingMake(std::fmod(a.asScalar(), b.asScalar()));
}

static inline Spacing pow(const Spacing& a, const Spacing& b) {
  return SpacingMake(std::pow(a.asScalar(), b.asScalar()));
}

static inline Spacing sqrt(const Spacing& a) {
  return SpacingMake(sqrt(a.asScalar()));
}

static inline Spacing abs(const Spacing& a) {
  return SpacingMake(std::abs(a.asScalar()));
}

static inline Float length(const Spacing& v) {
  return std::abs(v.value);
}

static inline Spacing
clamp(const Spacing& p, const Float min, const Float max) {
  return SpacingMake(std::clamp(p.asScalar(), min, max));
}

#pragma mark - SpacingVec2 operators

static inline SpacingVec2 operator+(
    const Float left,
    const SpacingVec2& right) {
  return SpacingVec2(left + right.x, left + right.y);
}

static inline SpacingVec2 operator+(
    const SpacingVec2& left,
    const Float& right) {
  return SpacingVec2(left.x + right, left.y + right);
}

static inline SpacingVec2 operator+(
    const SpacingVec2& left,
    const SpacingVec2& right) {
  return SpacingVec2(left.x + right.x, left.y + right.y);
}

static inline SpacingVec2 operator-(
    const SpacingVec2& left,
    const SpacingVec2& right) {
  return SpacingVec2(left.x - right.x, left.y - right.y);
}

static inline SpacingVec2 operator-(
    const SpacingVec2& left,
    const Float& right) {
  return SpacingVec2(left.x - right, left.y - right);
}

static inline SpacingVec2 operator-(
    const Float& left,
    const SpacingVec2& right) {
  return SpacingVec2(left - right.x, left - right.y);
}

static inline SpacingVec2 operator*(
    const SpacingVec2& left,
    const Float right) {
  return SpacingVec2(left.x * right, left.y * right);
}

static inline SpacingVec2 operator*(
    const Float left,
    const SpacingVec2& right) {
  return SpacingVec2(left * right.x, left * right.y);
}

static inline SpacingVec2 operator*(
    const SpacingVec2& left,
    const SpacingVec2& right) {
  return SpacingVec2(left.x * right.x, left.y * right.y);
}

static inline SpacingVec2 operator/(
    const SpacingVec2& left,
    const SpacingVec2& right) {
  return SpacingVec2(left.x / right.x, left.y / right.y);
}

static inline SpacingVec2 operator/(
    const SpacingVec2& left,
    const Float right) {
  return SpacingVec2(left.x / right, left.y / right);
}

static inline SpacingVec2 operator-(const SpacingVec2& left) {
  return SpacingVec2(-left.x, -left.y);
}

static inline SpacingVec2 min(const SpacingVec2& a, const SpacingVec2& b) {
  return SpacingVec2Make(
      std::min(a.x.asScalar(), b.x.asScalar()),
      std::min(a.y.asScalar(), b.y.asScalar()));
}

static inline SpacingVec2 max(const SpacingVec2& a, const SpacingVec2& b) {
  return SpacingVec2Make(
      std::max(a.x.asScalar(), b.x.asScalar()),
      std::max(a.y.asScalar(), b.y.asScalar()));
}

static inline SpacingVec2 mod(const SpacingVec2& a, const SpacingVec2& b) {
  return SpacingVec2Make(
      std::fmod(a.x.asScalar(), b.x.asScalar()),
      std::fmod(a.y.asScalar(), b.y.asScalar()));
}

static inline SpacingVec2 pow(const SpacingVec2& a, const SpacingVec2& b) {
  return SpacingVec2Make(
      std::pow(a.x.asScalar(), b.x.asScalar()),
      std::pow(a.y.asScalar(), b.y.asScalar()));
}

static inline SpacingVec2 sqrt(const SpacingVec2& a) {
  return SpacingVec2Make(sqrt(a.x.asScalar()), sqrt(a.y.asScalar()));
}

static inline SpacingVec2 abs(const SpacingVec2& a) {
  return SpacingVec2Make(std::abs(a.x.asScalar()), std::abs(a.y.asScalar()));
}

static inline Float dot(SpacingVec2 a, SpacingVec2 b) {
  return a.x.asScalar() * b.x.asScalar() + a.y.asScalar() * b.y.asScalar();
}

static inline Float length(SpacingVec2 v) {
  return std::sqrt(dot(v, v));
}

static inline SpacingVec2
clamp(const SpacingVec2& p, const Float min, const Float max) {
  return SpacingVec2Make(
      std::clamp(p.x.asScalar(), min, max),
      std::clamp(p.y.asScalar(), min, max));
}

#pragma mark - FloatVec3 operators

static inline FloatVec3 operator+(const FloatVec3& left, const Float right) {
  return FloatVec3{left.x + right, left.y + right, left.z + right};
}

static inline FloatVec3 operator+(const Float left, const FloatVec3& right) {
  return FloatVec3{left + right.x, left + right.y, left + right.z};
}

static inline FloatVec3 operator+(
    const FloatVec3& left,
    const FloatVec3& right) {
  return FloatVec3{left.x + right.x, left.y + right.y, left.z + right.z};
}

static inline FloatVec3 operator-(const FloatVec3& left, const Float right) {
  return FloatVec3{left.x - right, left.y - right, left.z - right};
}

static inline FloatVec3 operator-(
    const FloatVec3& left,
    const FloatVec3& right) {
  return FloatVec3{left.x - right.x, left.y - right.y, left.z - right.z};
}

static inline FloatVec3 operator-(const Float& left, const FloatVec3& right) {
  return FloatVec3{left - right.x, left - right.y, left - right.z};
}

static inline FloatVec3 operator*(const FloatVec3& left, const Float right) {
  return FloatVec3{left.x * right, left.y * right, left.z * right};
}

static inline FloatVec3 operator*(const Float left, const FloatVec3& right) {
  return FloatVec3{left * right.x, left * right.y, left * right.z};
}

static inline FloatVec3 operator*(
    const FloatVec3& left,
    const FloatVec3& right) {
  return FloatVec3{left.x * right.x, left.y * right.y, left.z * right.z};
}

static inline FloatVec3 operator/(
    const FloatVec3& left,
    const FloatVec3& right) {
  return FloatVec3{left.x / right.x, left.y / right.y, left.z / right.z};
}

static inline FloatVec3 operator/(const FloatVec3& left, const Float right) {
  return FloatVec3{left.x / right, left.y / right, left.z / right};
}

static inline FloatVec3 operator-(const FloatVec3& vec) {
  return FloatVec3{-vec.x, -vec.y, -vec.z};
}

static inline Float dot(FloatVec3 a, FloatVec3 b) {
  return a.x * b.x + a.y * b.y + a.z * b.z;
}

static inline FloatVec3 min(const FloatVec3& a, const FloatVec3& b) {
  return FloatVec3{std::min(a.x, b.x), std::min(a.y, b.y), std::min(a.z, b.z)};
}

static inline FloatVec3 max(const FloatVec3& a, const FloatVec3& b) {
  return FloatVec3{std::max(a.x, b.x), std::max(a.y, b.y), std::max(a.z, b.z)};
}

static inline FloatVec3 mod(const FloatVec3& a, const FloatVec3& b) {
  return FloatVec3{
      std::fmod(a.x, b.x), std::fmod(a.y, b.y), std::fmod(a.z, b.z)};
}

static inline Float length(FloatVec3 v) {
  return std::sqrt(dot(v, v));
}

static inline FloatVec3 pow(const FloatVec3& a, const FloatVec3& b) {
  return FloatVec3{std::pow(a.x, b.x), std::pow(a.y, b.y), std::pow(a.z, b.z)};
}

static inline FloatVec3 sqrt(const FloatVec3& a) {
  return FloatVec3{std::sqrt(a.x), std::sqrt(a.y), std::sqrt(a.z)};
}

static inline FloatVec3 abs(const FloatVec3& a) {
  return FloatVec3{std::abs(a.x), std::abs(a.y), std::abs(a.z)};
}

static inline FloatVec3
clamp(const FloatVec3& p, const Float min, const Float max) {
  return FloatVec3{
      std::clamp(p.x, min, max),
      std::clamp(p.y, min, max),
      std::clamp(p.z, min, max)};
}

#pragma mark - FloatVec4 operators

static inline FloatVec4 operator+(const FloatVec4& left, const Float right) {
  return FloatVec4{
      left.x + right, left.y + right, left.z + right, left.w + right};
}

static inline FloatVec4 operator+(const Float left, const FloatVec4& right) {
  return FloatVec4{
      left + right.x, left + right.y, left + right.z, left + right.w};
}

static inline FloatVec4 operator+(
    const FloatVec4& left,
    const FloatVec4& right) {
  return FloatVec4{
      left.x + right.x, left.y + right.y, left.z + right.z, left.w + right.w};
}

static inline FloatVec4 operator-(
    const FloatVec4& left,
    const FloatVec4& right) {
  return FloatVec4{
      left.x - right.x, left.y - right.y, left.z - right.z, left.w - right.w};
}

static inline FloatVec4 operator-(const FloatVec4& left, const Float& right) {
  return FloatVec4{
      left.x - right, left.y - right, left.z - right, left.w - right};
}

static inline FloatVec4 operator-(const Float& left, const FloatVec4& right) {
  return FloatVec4{
      left - right.x, left - right.y, left - right.z, left - right.w};
}

static inline FloatVec4 operator*(const FloatVec4& left, const Float right) {
  return FloatVec4{
      left.x * right, left.y * right, left.z * right, left.w * right};
}

static inline FloatVec4 operator*(const Float left, const FloatVec4& right) {
  return FloatVec4{
      left * right.x, left * right.y, left * right.z, left * right.w};
}

static inline FloatVec4 operator*(
    const FloatVec4& left,
    const FloatVec4& right) {
  return FloatVec4{
      left.x * right.x, left.y * right.y, left.z * right.z, left.w * right.w};
}

static inline FloatVec4 operator/(
    const FloatVec4& left,
    const FloatVec4& right) {
  return FloatVec4{
      left.x / right.x, left.y / right.y, left.z / right.z, left.w / right.w};
}

static inline FloatVec4 operator/(const FloatVec4& left, const Float right) {
  return FloatVec4{
      left.x / right, left.y / right, left.z / right, left.w / right};
}

static inline FloatVec4 operator-(const FloatVec4& vec) {
  return FloatVec4{-vec.x, -vec.y, -vec.z, -vec.w};
}

static inline Float dot(FloatVec4 a, FloatVec4 b) {
  return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
}

static inline FloatVec4 min(const FloatVec4& a, const FloatVec4& b) {
  return FloatVec4{
      std::min(a.x, b.x),
      std::min(a.y, b.y),
      std::min(a.z, b.z),
      std::min(a.w, b.w)};
}

static inline FloatVec4 max(const FloatVec4& a, const FloatVec4& b) {
  return FloatVec4{
      std::max(a.x, b.x),
      std::max(a.y, b.y),
      std::max(a.z, b.z),
      std::max(a.w, b.w)};
}

static inline FloatVec4 mod(const FloatVec4& a, const FloatVec4& b) {
  return FloatVec4{
      std::fmod(a.x, b.x),
      std::fmod(a.y, b.y),
      std::fmod(a.z, b.z),
      std::fmod(a.w, b.w)};
}

static inline Float length(FloatVec4 v) {
  return std::sqrt(dot(v, v));
}

static inline FloatVec4 pow(const FloatVec4& a, const FloatVec4& b) {
  return FloatVec4{
      std::pow(a.x, b.x),
      std::pow(a.y, b.y),
      std::pow(a.z, b.z),
      std::pow(a.w, b.w)};
}

static inline FloatVec4 sqrt(const FloatVec4& a) {
  return FloatVec4{sqrt(a.x), sqrt(a.y), sqrt(a.z), sqrt(a.w)};
}

static inline FloatVec4 abs(const FloatVec4& a) {
  return FloatVec4{std::abs(a.x), std::abs(a.y), std::abs(a.z), std::abs(a.w)};
}

static inline FloatVec4
clamp(const FloatVec4& p, const Float min, const Float max) {
  return FloatVec4{
      std::clamp(p.x, min, max),
      std::clamp(p.y, min, max),
      std::clamp(p.z, min, max),
      std::clamp(p.w, min, max)};
}

#pragma mark - NaNs

template <typename T>
static inline T killNaNs(const T& v) {
  return v;
}

static inline Float killNaNs(const Float& v) {
  if (std::isnan(v) || std::isinf(v)) {
    return 0.0;
  } else {
    return v;
  }
}

static inline FloatVec2 killNaNs(const FloatVec2& v) {
  return {killNaNs(v.x), killNaNs(v.y)};
}

static inline FloatVec3 killNaNs(const FloatVec3& v) {
  return {killNaNs(v.x), killNaNs(v.y), killNaNs(v.z)};
}

static inline FloatVec4 killNaNs(const FloatVec4& v) {
  return {killNaNs(v.x), killNaNs(v.y), killNaNs(v.z), killNaNs(v.w)};
}

static inline Dimension killNaNs(const Dimension& v) {
  return Dimension(v.type, killNaNs(v.value));
}

static inline DimensionVec2 killNaNs(const DimensionVec2& v) {
  return DimensionVec2(killNaNs(v.x), killNaNs(v.y));
}

static inline GradientColor killNaNs(const GradientColor& v) {
  GradientColor result = v;
  for (auto& stop : result.gradientStops) {
    stop.color.x = killNaNs(stop.color.x);
    stop.color.y = killNaNs(stop.color.y);
    stop.color.z = killNaNs(stop.color.z);
    stop.color.w = killNaNs(stop.color.w);
  }
  return result;
}

#pragma mark - GradientColor operators

static inline GradientColor operator+(
    const GradientColor& left,
    const GradientColor& right) {
  GradientColor result = left;
  result += right;
  return result;
}

static inline GradientColor operator-(
    const GradientColor& left,
    const GradientColor& right) {
  GradientColor result = left;
  result -= right;
  return result;
}

static inline GradientColor operator*(
    const GradientColor& left,
    const Float right) {
  GradientColor result = left;
  result *= right;
  return result;
}

static inline GradientColor operator*(
    const Float left,
    const GradientColor& right) {
  GradientColor result = right;
  result *= left;
  return result;
}

static inline GradientColor operator/(
    const GradientColor& left,
    const Float right) {
  GradientColor result = left;
  result /= right;
  return result;
}

static inline GradientColor operator-(const GradientColor& color) {
  GradientColor result = color;
  result *= Float{-1.0};
  return result;
}

static inline GradientColor
clamp(const GradientColor& color, const Float min, const Float max) {
  GradientColor result = color;
  for (auto& stop : result.gradientStops) {
    stop.color.x = std::clamp(stop.color.x, min, max);
    stop.color.y = std::clamp(stop.color.y, min, max);
    stop.color.z = std::clamp(stop.color.z, min, max);
    stop.color.w = std::clamp(stop.color.w, min, max);
  }
  return result;
}

static inline GradientColor operator*(
    const GradientColor& left,
    const GradientColor& right) {
  GradientColor result = left;
  result *= right;
  return result;
}

static inline GradientColor operator/(
    const GradientColor& left,
    const GradientColor& right) {
  GradientColor result = left;
  result /= right;
  return result;
}

static inline GradientColor min(
    const GradientColor& a,
    const GradientColor& b) {
  GradientColor result = a;
  if (a.gradientStops.size() == b.gradientStops.size()) {
    for (size_t i = 0; i < result.gradientStops.size(); ++i) {
      result.gradientStops[i].color.x =
          std::min(a.gradientStops[i].color.x, b.gradientStops[i].color.x);
      result.gradientStops[i].color.y =
          std::min(a.gradientStops[i].color.y, b.gradientStops[i].color.y);
      result.gradientStops[i].color.z =
          std::min(a.gradientStops[i].color.z, b.gradientStops[i].color.z);
      result.gradientStops[i].color.w =
          std::min(a.gradientStops[i].color.w, b.gradientStops[i].color.w);
    }
  }
  return result;
}

static inline GradientColor max(
    const GradientColor& a,
    const GradientColor& b) {
  GradientColor result = a;
  if (a.gradientStops.size() == b.gradientStops.size()) {
    for (size_t i = 0; i < result.gradientStops.size(); ++i) {
      result.gradientStops[i].color.x =
          std::max(a.gradientStops[i].color.x, b.gradientStops[i].color.x);
      result.gradientStops[i].color.y =
          std::max(a.gradientStops[i].color.y, b.gradientStops[i].color.y);
      result.gradientStops[i].color.z =
          std::max(a.gradientStops[i].color.z, b.gradientStops[i].color.z);
      result.gradientStops[i].color.w =
          std::max(a.gradientStops[i].color.w, b.gradientStops[i].color.w);
    }
  }
  return result;
}

static inline GradientColor mod(
    const GradientColor& a,
    const GradientColor& b) {
  GradientColor result = a;
  if (a.gradientStops.size() == b.gradientStops.size()) {
    for (size_t i = 0; i < result.gradientStops.size(); ++i) {
      result.gradientStops[i].color.x =
          std::fmod(a.gradientStops[i].color.x, b.gradientStops[i].color.x);
      result.gradientStops[i].color.y =
          std::fmod(a.gradientStops[i].color.y, b.gradientStops[i].color.y);
      result.gradientStops[i].color.z =
          std::fmod(a.gradientStops[i].color.z, b.gradientStops[i].color.z);
      result.gradientStops[i].color.w =
          std::fmod(a.gradientStops[i].color.w, b.gradientStops[i].color.w);
    }
  }
  return result;
}

static inline GradientColor pow(
    const GradientColor& a,
    const GradientColor& b) {
  GradientColor result = a;
  if (a.gradientStops.size() == b.gradientStops.size()) {
    for (size_t i = 0; i < result.gradientStops.size(); ++i) {
      result.gradientStops[i].color.x =
          std::pow(a.gradientStops[i].color.x, b.gradientStops[i].color.x);
      result.gradientStops[i].color.y =
          std::pow(a.gradientStops[i].color.y, b.gradientStops[i].color.y);
      result.gradientStops[i].color.z =
          std::pow(a.gradientStops[i].color.z, b.gradientStops[i].color.z);
      result.gradientStops[i].color.w =
          std::pow(a.gradientStops[i].color.w, b.gradientStops[i].color.w);
    }
  }
  return result;
}

static inline GradientColor sqrt(const GradientColor& a) {
  GradientColor result = a;
  for (auto& stop : result.gradientStops) {
    stop.color.x = stop.color.x < 0.0 ? 0.0 : std::sqrt(stop.color.x);
    stop.color.y = stop.color.y < 0.0 ? 0.0 : std::sqrt(stop.color.y);
    stop.color.z = stop.color.z < 0.0 ? 0.0 : std::sqrt(stop.color.z);
    stop.color.w = stop.color.w < 0.0 ? 0.0 : std::sqrt(stop.color.w);
  }
  return result;
}

static inline GradientColor abs(const GradientColor& a) {
  GradientColor result = a;
  for (auto& stop : result.gradientStops) {
    stop.color.x = std::abs(stop.color.x);
    stop.color.y = std::abs(stop.color.y);
    stop.color.z = std::abs(stop.color.z);
    stop.color.w = std::abs(stop.color.w);
  }
  return result;
}

static inline Float length(const GradientColor& v) {
  if (v.gradientStops.empty()) {
    return 0.0;
  }
  const auto& c = v.gradientStops[0].color;
  return std::sqrt(c.x * c.x + c.y * c.y + c.z * c.z + c.w * c.w);
}

#pragma mark - Extra

static inline size_t length(const String& s) {
  return s.length();
}

#pragma mark - Relational Operators

/// For Relational operations like less than For vectors
/// We need to define a policy on how we want the comparison to behave.
/// For example:
/// Given a vector A = {4, 5, 6} and B = {7, 1, 1}
/// On ALL Policy all components have to be true. So A < B would be false.
/// On ANY Policy at least one component must be true. So A < B would be true.
/// On MOST Policy the mayority of components comparison must be true. So A < B
/// would be false. MOST Policy requires forcefully the mayority to be true. In
/// case for a VEC2 type MOST would be the same as ALL.
enum class RelationalOpsPolicy : uint8_t {
  ALL = 0,
  ANY = 1,
  MOST = 2,
  MIN = ALL,
  MAX = MOST,
};

bool lt(
    const Float& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool lt(
    const Integer& a,
    const Integer& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool lt(
    const FloatVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const FloatVec2& a,
    const FloatVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool lt(
    const Dimension& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const Dimension& a,
    const Dimension& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const DimensionVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool lt(
    const Spacing& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const Spacing& a,
    const Spacing& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const SpacingVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool lt(
    const FloatVec3& a,
    const FloatVec3& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const FloatVec3& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool lt(
    const FloatVec4& a,
    const FloatVec4& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool lt(
    const FloatVec4& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const Float& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const Integer& a,
    const Integer& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const FloatVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const FloatVec2& a,
    const FloatVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const Dimension& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const Dimension& a,
    const Dimension& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const DimensionVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const Spacing& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const Spacing& a,
    const Spacing& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const SpacingVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const FloatVec3& a,
    const FloatVec3& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const FloatVec3& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool le(
    const FloatVec4& a,
    const FloatVec4& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool le(
    const FloatVec4& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const Float& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const Integer& a,
    const Integer& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const FloatVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const FloatVec2& a,
    const FloatVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const Dimension& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const Dimension& a,
    const Dimension& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const DimensionVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const Spacing& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const Spacing& a,
    const Spacing& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const SpacingVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const FloatVec3& a,
    const FloatVec3& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const FloatVec3& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool gt(
    const FloatVec4& a,
    const FloatVec4& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool gt(
    const FloatVec4& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const Float& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const Integer& a,
    const Integer& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const FloatVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const FloatVec2& a,
    const FloatVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const Dimension& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const Dimension& a,
    const Dimension& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const DimensionVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const Spacing& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const Spacing& a,
    const Spacing& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const SpacingVec2& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const FloatVec3& a,
    const FloatVec3& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const FloatVec3& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);

bool ge(
    const FloatVec4& a,
    const FloatVec4& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
bool ge(
    const FloatVec4& a,
    const Float& b,
    const RelationalOpsPolicy p = RelationalOpsPolicy::ALL);
} // namespace diamond::engine
