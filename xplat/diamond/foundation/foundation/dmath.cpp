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

#include "dmath.h"

namespace diamond::engine {
// Equality and not equality are already implemented by the default operators ==
// and != As those operators do not have any ambiguity on what the policy of
// comparison should be. This is a private enum for the operators that do need
// that clarification.
enum class _RelOp : uint8_t {
  LT = 0,
  LE = 1,
  GT = 2,
  GE = 3,
  MIN = LT,
  MAX = GE,
};

static inline bool _relOp(_RelOp op, const Float& a, const Float& b) {
  switch (op) {
    case _RelOp::LT:
      return a < b;
    case _RelOp::LE:
      return a <= b;
    case _RelOp::GT:
      return a > b;
    case _RelOp::GE:
      return a >= b;
  }
}

static inline bool _relOp(
    const _RelOp op,
    const FloatVec2& a,
    const Float& b,
    const RelationalOpsPolicy p) {
  switch (p) {
    case RelationalOpsPolicy::ALL:
    case RelationalOpsPolicy::MOST:
      return (_relOp(op, a.x, b) && _relOp(op, a.y, b));
    case RelationalOpsPolicy::ANY:
      return (_relOp(op, a.x, b) || _relOp(op, a.y, b));
  }
}

static inline bool _relOp(
    const _RelOp op,
    const FloatVec2& a,
    const FloatVec2& b,
    const RelationalOpsPolicy p) {
  switch (p) {
    case RelationalOpsPolicy::ALL:
    case RelationalOpsPolicy::MOST:
      return (_relOp(op, a.x, b.x) && _relOp(op, a.y, b.y));
    case RelationalOpsPolicy::ANY:
      return (_relOp(op, a.x, b.x) || _relOp(op, a.y, b.y));
  }
}

static inline bool _relOp(
    const _RelOp op,
    const FloatVec3& a,
    const FloatVec3& b,
    const RelationalOpsPolicy p) {
  switch (p) {
    case RelationalOpsPolicy::ALL:
      return (
          _relOp(op, a.x, b.x) && _relOp(op, a.y, b.y) && _relOp(op, a.z, b.z));
    case RelationalOpsPolicy::MOST:
      return (_relOp(op, a.x, b.x) && _relOp(op, a.y, b.y)) ||
          (_relOp(op, a.x, b.x) && _relOp(op, a.z, b.z)) ||
          (_relOp(op, a.y, b.y) && _relOp(op, a.z, b.z));
    case RelationalOpsPolicy::ANY:
      return (
          _relOp(op, a.x, b.x) || _relOp(op, a.y, b.y) || _relOp(op, a.z, b.z));
  }
}

static inline bool _relOp(
    const _RelOp op,
    const FloatVec3& a,
    const Float& b,
    const RelationalOpsPolicy p) {
  const FloatVec3 c = {b, b, b};
  return _relOp(op, a, c, p);
}

static inline bool _relOp(
    const _RelOp op,
    const FloatVec4& a,
    const FloatVec4& b,
    const RelationalOpsPolicy p) {
  switch (p) {
    case RelationalOpsPolicy::ALL:
      return (
          _relOp(op, a.x, b.x) && _relOp(op, a.y, b.y) &&
          _relOp(op, a.z, b.z) && _relOp(op, a.w, b.w));
    case RelationalOpsPolicy::MOST:
      return (_relOp(op, a.x, b.x) && _relOp(op, a.y, b.y) &&
              _relOp(op, a.z, b.z)) ||
          (_relOp(op, a.x, b.x) && _relOp(op, a.y, b.y) &&
           _relOp(op, a.w, b.w)) ||
          (_relOp(op, a.y, b.y) && _relOp(op, a.z, b.z) &&
           _relOp(op, a.w, b.w)) ||
          (_relOp(op, a.x, b.x) && _relOp(op, a.z, b.z) &&
           _relOp(op, a.w, b.w));
    case RelationalOpsPolicy::ANY:
      return (
          _relOp(op, a.x, b.x) || _relOp(op, a.y, b.y) ||
          _relOp(op, a.z, b.z) || _relOp(op, a.w, b.w));
  }
}

static inline bool _relOp(
    const _RelOp op,
    const FloatVec4& a,
    const Float& b,
    const RelationalOpsPolicy p) {
  const FloatVec4 c = {b, b, b, b};
  return _relOp(op, a, c, p);
}

bool lt(const Float& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return _relOp(_RelOp::LT, a, b);
}

bool lt(const Integer& a, const Integer& b, const RelationalOpsPolicy /* p */) {
  return a < b;
}

bool lt(const FloatVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LT, a, b, p);
}

bool lt(const FloatVec2& a, const FloatVec2& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LT, a, b, p);
}

bool lt(const Dimension& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return lt(a.asScalar(), b);
}

bool lt(
    const Dimension& a,
    const Dimension& b,
    const RelationalOpsPolicy /* p */) {
  return lt(a.asScalar(), b.asScalar());
}

bool lt(const DimensionVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return lt(a.asFloatVec2(), b, p);
}

bool lt(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p) {
  return lt(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool lt(const Spacing& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return lt(a.asScalar(), b);
}

bool lt(const Spacing& a, const Spacing& b, const RelationalOpsPolicy /* p */) {
  return lt(a.asScalar(), b.asScalar());
}

bool lt(const SpacingVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return lt(a.asFloatVec2(), b, p);
}

bool lt(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p) {
  return lt(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool lt(const FloatVec3& a, const FloatVec3& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LT, a, b, p);
}

bool lt(const FloatVec3& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LT, a, b, p);
}

bool lt(const FloatVec4& a, const FloatVec4& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LT, a, b, p);
}

bool lt(const FloatVec4& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LT, a, b, p);
}

bool le(const Float& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return _relOp(_RelOp::LE, a, b);
}

bool le(const Integer& a, const Integer& b, const RelationalOpsPolicy /* p */) {
  return a <= b;
}

bool le(const FloatVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LE, a, b, p);
}

bool le(const FloatVec2& a, const FloatVec2& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LE, a, b, p);
}

bool le(const Dimension& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return le(a.asScalar(), b);
}

bool le(
    const Dimension& a,
    const Dimension& b,
    const RelationalOpsPolicy /* p */) {
  return le(a.asScalar(), b.asScalar());
}

bool le(const DimensionVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return le(a.asFloatVec2(), b, p);
}

bool le(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p) {
  return le(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool le(const Spacing& a, const Float& b, const RelationalOpsPolicy p) {
  return le(a.asScalar(), b, p);
}

bool le(const Spacing& a, const Spacing& b, const RelationalOpsPolicy p) {
  return le(a.asScalar(), b.asScalar(), p);
}

bool le(const SpacingVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return le(a.asFloatVec2(), b, p);
}

bool le(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p) {
  return le(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool le(const FloatVec3& a, const FloatVec3& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LE, a, b, p);
}

bool le(const FloatVec3& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LE, a, b, p);
}

bool le(const FloatVec4& a, const FloatVec4& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LE, a, b, p);
}

bool le(const FloatVec4& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::LE, a, b, p);
}

bool gt(const Float& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return _relOp(_RelOp::GT, a, b);
}

bool gt(const Integer& a, const Integer& b, const RelationalOpsPolicy /* p */) {
  return a > b;
}

bool gt(const FloatVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GT, a, b, p);
}

bool gt(const FloatVec2& a, const FloatVec2& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GT, a, b, p);
}

bool gt(const Dimension& a, const Float& b, const RelationalOpsPolicy p) {
  return gt(a.asScalar(), b, p);
}

bool gt(const Dimension& a, const Dimension& b, const RelationalOpsPolicy p) {
  return gt(a.asScalar(), b.asScalar(), p);
}

bool gt(const DimensionVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return gt(a.asFloatVec2(), b, p);
}

bool gt(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p) {
  return gt(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool gt(const Spacing& a, const Float& b, const RelationalOpsPolicy p) {
  return gt(a.asScalar(), b, p);
}

bool gt(const Spacing& a, const Spacing& b, const RelationalOpsPolicy p) {
  return gt(a.asScalar(), b.asScalar(), p);
}

bool gt(const SpacingVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return gt(a.asFloatVec2(), b, p);
}

bool gt(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p) {
  return gt(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool gt(const FloatVec3& a, const FloatVec3& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GT, a, b, p);
}

bool gt(const FloatVec3& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GT, a, b, p);
}

bool gt(const FloatVec4& a, const FloatVec4& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GT, a, b, p);
}

bool gt(const FloatVec4& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GT, a, b, p);
}

bool ge(const Float& a, const Float& b, const RelationalOpsPolicy /* p */) {
  return _relOp(_RelOp::GE, a, b);
}

bool ge(const Integer& a, const Integer& b, const RelationalOpsPolicy /* p */) {
  return a >= b;
}

bool ge(const FloatVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GE, a, b, p);
}

bool ge(const FloatVec2& a, const FloatVec2& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GE, a, b, p);
}

bool ge(const Dimension& a, const Float& b, const RelationalOpsPolicy p) {
  return ge(a.asScalar(), b, p);
}

bool ge(const Dimension& a, const Dimension& b, const RelationalOpsPolicy p) {
  return ge(a.asScalar(), b.asScalar(), p);
}

bool ge(const DimensionVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return ge(a.asFloatVec2(), b, p);
}

bool ge(
    const DimensionVec2& a,
    const DimensionVec2& b,
    const RelationalOpsPolicy p) {
  return ge(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool ge(const Spacing& a, const Float& b, const RelationalOpsPolicy p) {
  return ge(a.asScalar(), b, p);
}

bool ge(const Spacing& a, const Spacing& b, const RelationalOpsPolicy p) {
  return ge(a.asScalar(), b.asScalar(), p);
}

bool ge(const SpacingVec2& a, const Float& b, const RelationalOpsPolicy p) {
  return ge(a.asFloatVec2(), b, p);
}

bool ge(
    const SpacingVec2& a,
    const SpacingVec2& b,
    const RelationalOpsPolicy p) {
  return ge(a.asFloatVec2(), b.asFloatVec2(), p);
}

bool ge(const FloatVec3& a, const FloatVec3& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GE, a, b, p);
}

bool ge(const FloatVec3& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GE, a, b, p);
}

bool ge(const FloatVec4& a, const FloatVec4& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GE, a, b, p);
}

bool ge(const FloatVec4& a, const Float& b, const RelationalOpsPolicy p) {
  return _relOp(_RelOp::GE, a, b, p);
}
} // namespace diamond::engine
