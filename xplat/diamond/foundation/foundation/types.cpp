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

#include "types.h"

#include <compare>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/color_utils.h>
#include <diamond/foundation/gradient_color_utils.h>
#include <diamond/foundation/path.h>
#include <diamond/foundation/text_attributes.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
const FloatVec2 FloatVec2Zero = {0., 0.};
const FloatVec3 FloatVec3Zero = {0., 0., 0.};
const FloatVec4 FloatVec4Zero = {0., 0., 0., 0.};

const FloatVec2 FloatVec2Ones = {1., 1.};
const FloatVec3 FloatVec3Ones = {1., 1., 1.};
const FloatVec4 FloatVec4Ones = {1., 1., 1., 1.};

const Point PointZero = FloatVec2Zero;
const Size SizeZero = FloatVec2Zero;

const Rectangle RectangleZero = FloatVec4Zero;
const Color ColorZero = FloatVec4Zero;

#pragma mark RawData

RawData::RawData(std::unique_ptr<folly::IOBuf> rawData)
    : data_(std::move(rawData)) {}

// move constructor
RawData::RawData(RawData&& other) noexcept : data_(std::move(other.data_)) {}

// copy constructor
RawData::RawData(const RawData& other)
    : data_(other.data_ ? other.data_->clone() : nullptr) {}

RawData& RawData::operator=(const RawData& other) {
  if (other.data_) {
    data_ = other.data_->clone();
  } else {
    data_ = nullptr;
  }
  return *this;
}

RawData& RawData::operator=(RawData&& other) noexcept {
  data_ = std::move(other.data_);
  return *this;
}

bool RawData::operator==(const RawData& rhs) const {
  // If both are empty (which can be because it is null or is set but with no
  // data), then consider them equal. Note that the comparsion below will return
  // false if one is null and the other has no data, which we want to consider
  // equal, so we have to check that separately.
  return (isEmpty() && rhs.isEmpty()) ||
      // Use IOBuf comparison to actualy compare the data, if any.
      std::is_eq(folly::IOBufCompareStrong{}(data_, rhs.data_));
}

bool RawData::operator!=(const RawData& rhs) const {
  return !(*this == rhs);
}

void RawData::appendWithMove(RawData&& other) {
  if (other.data_ == nullptr) {
    // No data to append, so no-op.
  } else if (data_ != nullptr) {
    // Both have data, so append it to this.
    data_->appendToChain(std::move(other.data_));
  } else {
    // Only other has data, so just move.
    data_ = std::move(other.data_);
  }
}

RawData operator+(const RawData& lhs, const RawData& rhs) {
  if (lhs.data_ == nullptr) {
    // lhs does not have data, so return rhs which may have data.
    return rhs;
  } else if (rhs.data_ == nullptr) {
    // rhs does not have data, so return lhs which may have data.
    return lhs;
  } else {
    // Both have data, so clone, append, and return resulting RawData.
    auto data = lhs.data_->clone();
    data->appendToChain(rhs.data_->clone());
    return RawData(std::move(data));
  }
}

RawData& RawData::operator+=(const RawData& other) {
  if (other.data_ == nullptr) {
    // No data to append, so no-op.
  } else if (data_ != nullptr) {
    // Both have data, so append it to this.
    data_->appendToChain(other.data_->clone());
  } else {
    // Only other has data, so just clone.
    data_ = other.data_->clone();
  }
  return *this;
}

std::string RawData::toString() const {
  if (data_) {
    data_->coalesce();
    return data_->toString();
  }
  return "";
}

const uint8_t* RawData::getData(void) const {
  if (data_) {
    // Make sure that the data is contiguous before returning.
    data_->coalesce();
    return data_->data();
  }
  return nullptr;
}

size_t RawData::getLength(void) const {
  if (data_) {
    // Make sure that the data is contiguous before returning.
    data_->coalesce();
    return data_->length();
  }
  return 0;
}

bool RawData::isEmpty() const {
  return data_ == nullptr || data_->empty();
}

size_t RawData::hash(void) const {
  size_t seed = 0;
  diamond::hash_combine(seed, data_);
  return seed;
}

#pragma mark GradientColor

GradientColor::GradientColor(const Color& color)
    : gradientStops({GradientStop{0.0, color}}),
      type(GradientColorType::NONE),
      startPosition({0.0, 0.0}),
      endPosition({1.0, 1.0}) {}

GradientColor::GradientColor(
    const std::vector<GradientStop>& colors,
    GradientColorType type)
    : gradientStops(colors),
      type(type),
      startPosition({0.0, 0.0}),
      endPosition({1.0, 1.0}) {}

GradientColor::GradientColor(
    const std::vector<GradientStop>& colors,
    GradientColorType type,
    const Point& startPosition,
    const Point& endPosition)
    : gradientStops(colors),
      type(type),
      startPosition(startPosition),
      endPosition(endPosition) {}

GradientColor::GradientColor(
    const std::vector<GradientStop>& colors,
    GradientColorType type,
    const Point& startPosition,
    const Point& endPosition,
    Float ratio)
    : gradientStops(colors),
      type(type),
      startPosition(startPosition),
      endPosition(endPosition),
      ratio(ratio) {}

Color GradientColor::getFirstColor() const {
  if (isEmpty()) {
    return ColorZero;
  }

  return gradientStops[0].color;
}

Point GradientColor::getStartPosition() const {
  if (isEmpty()) {
    return PointZero;
  }
  return startPosition;
}

Point GradientColor::getEndPosition() const {
  if (isEmpty()) {
    return PointZero;
  }
  return endPosition;
}

bool GradientColor::isEmpty() const {
  return gradientStops.empty();
}

GradientColor GradientColor::fromUnstructured(const Unstructured& u) {
  if (u.type() != Unstructured::Type::MAP) {
    return GradientColor();
  }
  const auto& map = u.asMap();

  // Parse gradient type
  GradientColorType gradientType = GradientColorType::NONE;
  auto typeIt = map.find("type");
  if (typeIt != map.end() &&
      typeIt->second.type() == Unstructured::Type::STRING) {
    gradientType = parseGradientColorType(typeIt->second.asString());
  }

  // Parse stops
  std::vector<GradientStop> gradientStops;
  auto stopsIt = map.find("stops");
  if (stopsIt != map.end() &&
      stopsIt->second.type() == Unstructured::Type::ARRAY) {
    const auto& stopsArr = stopsIt->second.asArray();
    gradientStops.reserve(stopsArr.size());
    for (const auto& stopU : stopsArr) {
      if (stopU.type() == Unstructured::Type::MAP) {
        gradientStops.push_back(parseGradientStop(stopU.asMap()));
      }
    }
  }

  // Parse startPoint/endPoint
  Point startPt = PointZero;
  auto startIt = map.find("startPoint");
  if (startIt != map.end() &&
      startIt->second.type() == Unstructured::Type::MAP) {
    startPt = parsePointFromUnstructured(startIt->second.asMap(), PointZero);
  }

  Point endPt = {1.0, 1.0};
  auto endIt = map.find("endPoint");
  if (endIt != map.end() && endIt->second.type() == Unstructured::Type::MAP) {
    endPt = parsePointFromUnstructured(endIt->second.asMap(), {1.0, 1.0});
  }

  // Parse ratio (defaults to 1.0 for a perfect circle)
  Float ratio = 1.0f;
  auto ratioIt = map.find("ratio");
  if (ratioIt != map.end() &&
      (ratioIt->second.type() == Unstructured::Type::FLOAT ||
       ratioIt->second.type() == Unstructured::Type::INTEGER)) {
    ratio = static_cast<Float>(ratioIt->second.asFloat());
  }

  return GradientColor(gradientStops, gradientType, startPt, endPt, ratio);
}

GradientColor GradientColor::interpolate(
    const GradientColor& to,
    double progress) const {
  // if either is empty, return the non-empty gradient
  if (isEmpty()) {
    return to;
  }

  if (to.isEmpty()) {
    return *this;
  }

  // interpolate between two solid colors
  if (type == GradientColorType::NONE && to.type == GradientColorType::NONE &&
      gradientStops.size() == 1 && to.gradientStops.size() == 1) {
    const Color& fromColor = gradientStops[0].color;
    const Color& toColor = to.gradientStops[0].color;
    Color interpolatedColor = {
        fromColor.x + (toColor.x - fromColor.x) * progress,
        fromColor.y + (toColor.y - fromColor.y) * progress,
        fromColor.z + (toColor.z - fromColor.z) * progress,
        fromColor.w + (toColor.w - fromColor.w) * progress,
    };

    return GradientColor(interpolatedColor);
  }

  // interpolate between two gradients with same type and same number of stops
  if (type == to.type && gradientStops.size() == to.gradientStops.size()) {
    std::vector<GradientStop> interpolatedStops;
    interpolatedStops.reserve(gradientStops.size());
    for (size_t i = 0; i < gradientStops.size(); ++i) {
      const GradientStop& fromStop = gradientStops[i];
      const GradientStop& toStop = to.gradientStops[i];
      GradientStop interpolatedStop = {
          // interpolated position
          fromStop.position + (toStop.position - fromStop.position) * progress,
          // interpolated color
          {fromStop.color.x + (toStop.color.x - fromStop.color.x) * progress,
           fromStop.color.y + (toStop.color.y - fromStop.color.y) * progress,
           fromStop.color.z + (toStop.color.z - fromStop.color.z) * progress,
           fromStop.color.w + (toStop.color.w - fromStop.color.w) * progress},
      };

      interpolatedStops.push_back(interpolatedStop);
    }

    // interpolate start/end positions
    Point interpolatedStart = {
        startPosition.x + (to.startPosition.x - startPosition.x) * progress,
        startPosition.y + (to.startPosition.y - startPosition.y) * progress};
    Point interpolatedEnd = {
        endPosition.x + (to.endPosition.x - endPosition.x) * progress,
        endPosition.y + (to.endPosition.y - endPosition.y) * progress};

    // interpolate ratio
    Float interpolatedRatio = ratio + (to.ratio - ratio) * progress;

    return GradientColor(
        interpolatedStops,
        type,
        interpolatedStart,
        interpolatedEnd,
        interpolatedRatio);
  }

  // if we are over 0.5 then return the to type, or else our type
  if (progress < 0.5) {
    return GradientColor(
        gradientStops, type, startPosition, endPosition, ratio);
  } else {
    return GradientColor(
        to.gradientStops, to.type, to.startPosition, to.endPosition, to.ratio);
  }
}

#pragma mark FloatVector Types

// MakeFromComponents and invert are adapted from gl-matrix
// (https://github.com/toji/gl-matrix/blob/master/src/mat4.js), which is
// distributed under the following license:
//
// Copyright (c) 2015-2021, Brandon Jones, Colin MacKenzie IV.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

// Adapted from gl-matrix mat4.js (license above).
FloatMat4 FloatMat4::MakeFromComponents(
    const FloatVec3& rotationDegrees,
    const FloatVec3& translation,
    const FloatVec3& scale,
    const Float perspective) {
  // Quaternion math
  FloatVec3 rotationHalfRads = rotationDegrees;
  rotationHalfRads *= Float(M_PI_2 / 180.0);
  const auto sinX = sin(rotationHalfRads.x);
  const auto cosX = cos(rotationHalfRads.x);
  const auto sinY = sin(rotationHalfRads.y);
  const auto cosY = cos(rotationHalfRads.y);
  const auto sinZ = sin(rotationHalfRads.z);
  const auto cosZ = cos(rotationHalfRads.z);
  const auto x = sinX * cosY * cosZ - cosX * sinY * sinZ;
  const auto y = cosX * sinY * cosZ + sinX * cosY * sinZ;
  const auto z = cosX * cosY * sinZ - sinX * sinY * cosZ;
  const auto w = cosX * cosY * cosZ + sinX * sinY * sinZ;

  const auto x2 = x + x;
  const auto y2 = y + y;
  const auto z2 = z + z;

  const auto xx = x * x2;
  const auto xy = x * y2;
  const auto xz = x * z2;
  const auto yy = y * y2;
  const auto yz = y * z2;
  const auto zz = z * z2;
  const auto wx = w * x2;
  const auto wy = w * y2;
  const auto wz = w * z2;
  const auto sx = scale.x;
  const auto sy = scale.y;
  const auto sz = scale.z;

  return FloatMat4{{
      // Row 0
      (1 - (yy + zz)) * sx, // 00
      (xy + wz) * sx, // 01
      (xz - wy) * sx, // 02
      0, // 03

      // Row 1
      (xy - wz) * sy, // 10
      (1 - (xx + zz)) * sy, // 11
      (yz + wx) * sy, // 12
      0, // 13

      // Row 2
      (xz + wy) * sz, // 20
      (yz - wx) * sz, // 21
      (1 - (xx + yy)) * sz, // 22
      perspective * sz, // 23

      // Row 3
      translation.x, // 30
      translation.y, // 31
      translation.z, // 32
      1, // 33
  }};
}

FloatMat4 FloatMat4::multiplyBy(const FloatMat4& b) const {
  const auto a00 = m[0];
  const auto a01 = m[1];
  const auto a02 = m[2];
  const auto a03 = m[3];

  const auto a10 = m[4];
  const auto a11 = m[5];
  const auto a12 = m[6];
  const auto a13 = m[7];

  const auto a20 = m[8];
  const auto a21 = m[9];
  const auto a22 = m[10];
  const auto a23 = m[11];

  const auto a30 = m[12];
  const auto a31 = m[13];
  const auto a32 = m[14];
  const auto a33 = m[15];

  const auto b00 = b.m[0];
  const auto b01 = b.m[1];
  const auto b02 = b.m[2];
  const auto b03 = b.m[3];

  const auto b10 = b.m[4];
  const auto b11 = b.m[5];
  const auto b12 = b.m[6];
  const auto b13 = b.m[7];

  const auto b20 = b.m[8];
  const auto b21 = b.m[9];
  const auto b22 = b.m[10];
  const auto b23 = b.m[11];

  const auto b30 = b.m[12];
  const auto b31 = b.m[13];
  const auto b32 = b.m[14];
  const auto b33 = b.m[15];

  return FloatMat4{{
      b00 * a00 + b01 * a10 + b02 * a20 + b03 * a30,
      b00 * a01 + b01 * a11 + b02 * a21 + b03 * a31,
      b00 * a02 + b01 * a12 + b02 * a22 + b03 * a32,
      b00 * a03 + b01 * a13 + b02 * a23 + b03 * a33,

      b10 * a00 + b11 * a10 + b12 * a20 + b13 * a30,
      b10 * a01 + b11 * a11 + b12 * a21 + b13 * a31,
      b10 * a02 + b11 * a12 + b12 * a22 + b13 * a32,
      b10 * a03 + b11 * a13 + b12 * a23 + b13 * a33,

      b20 * a00 + b21 * a10 + b22 * a20 + b23 * a30,
      b20 * a01 + b21 * a11 + b22 * a21 + b23 * a31,
      b20 * a02 + b21 * a12 + b22 * a22 + b23 * a32,
      b20 * a03 + b21 * a13 + b22 * a23 + b23 * a33,

      b30 * a00 + b31 * a10 + b32 * a20 + b33 * a30,
      b30 * a01 + b31 * a11 + b32 * a21 + b33 * a31,
      b30 * a02 + b31 * a12 + b32 * a22 + b33 * a32,
      b30 * a03 + b31 * a13 + b32 * a23 + b33 * a33,
  }};
}

// Adapted from gl-matrix mat4.invert (license above MakeFromComponents).
FloatMat4 FloatMat4::invert() const {
  const auto a00 = m[0];
  const auto a01 = m[1];
  const auto a02 = m[2];
  const auto a03 = m[3];
  const auto a10 = m[4];
  const auto a11 = m[5];
  const auto a12 = m[6];
  const auto a13 = m[7];
  const auto a20 = m[8];
  const auto a21 = m[9];
  const auto a22 = m[10];
  const auto a23 = m[11];
  const auto a30 = m[12];
  const auto a31 = m[13];
  const auto a32 = m[14];
  const auto a33 = m[15];

  const auto b00 = a00 * a11 - a01 * a10;
  const auto b01 = a00 * a12 - a02 * a10;
  const auto b02 = a00 * a13 - a03 * a10;
  const auto b03 = a01 * a12 - a02 * a11;
  const auto b04 = a01 * a13 - a03 * a11;
  const auto b05 = a02 * a13 - a03 * a12;
  const auto b06 = a20 * a31 - a21 * a30;
  const auto b07 = a20 * a32 - a22 * a30;
  const auto b08 = a20 * a33 - a23 * a30;
  const auto b09 = a21 * a32 - a22 * a31;
  const auto b10 = a21 * a33 - a23 * a31;
  const auto b11 = a22 * a33 - a23 * a32;

  // Calculate the determinant
  auto det =
      b00 * b11 - b01 * b10 + b02 * b09 + b03 * b08 - b04 * b07 + b05 * b06;

  if (det == 0) {
    // If the inverse is not defined we just return the identity matrix
    return FloatMat4{{
        1,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        1,
    }};
  }
  det = 1.0 / det;

  return FloatMat4{{
      (a11 * b11 - a12 * b10 + a13 * b09) * det,
      (a02 * b10 - a01 * b11 - a03 * b09) * det,
      (a31 * b05 - a32 * b04 + a33 * b03) * det,
      (a22 * b04 - a21 * b05 - a23 * b03) * det,

      (a12 * b08 - a10 * b11 - a13 * b07) * det,
      (a00 * b11 - a02 * b08 + a03 * b07) * det,
      (a32 * b02 - a30 * b05 - a33 * b01) * det,
      (a20 * b05 - a22 * b02 + a23 * b01) * det,

      (a10 * b10 - a11 * b08 + a13 * b06) * det,
      (a01 * b08 - a00 * b10 - a03 * b06) * det,
      (a30 * b04 - a31 * b02 + a33 * b00) * det,
      (a21 * b02 - a20 * b04 - a23 * b00) * det,

      (a11 * b07 - a10 * b09 - a12 * b06) * det,
      (a00 * b09 - a01 * b07 + a02 * b06) * det,
      (a31 * b01 - a30 * b03 - a32 * b00) * det,
      (a20 * b03 - a21 * b01 + a22 * b00) * det,
  }};
}

FloatVec3 FloatMat4::applyTo(const FloatVec3& p) const {
  auto w = m[3] * p.x + m[7] * p.y + m[11] * p.z + m[15];
  w = w || 1.0;

  return FloatVec3{
      (m[0] * p.x + m[4] * p.y + m[8] * p.z + m[12]) / w,
      (m[1] * p.x + m[5] * p.y + m[9] * p.z + m[13]) / w,
      (m[2] * p.x + m[6] * p.y + m[10] * p.z + m[14]) / w};
}

static Rectangle mapRectangleFromAffineTransform(
    const Rectangle& rect,
    const FloatMat4 mat) {
  const FloatVec4 flip{1.f, 1.f, -1.f, -1.f};
  // Since z = 0 and it's assumed ther's no perspective, only load the upper 2x2
  // and (tx,ty) in c3
  const FloatVec4 c0 =
      (FloatVec4{mat.m[0], mat.m[1], mat.m[0], mat.m[1]}) * flip;
  const FloatVec4 c1 =
      (FloatVec4{mat.m[4], mat.m[5], mat.m[4], mat.m[5]}) * flip;
  const FloatVec4 c3 = FloatVec4{mat.m[12], mat.m[13], mat.m[12], mat.m[13]};

  const Float l = rect.xPos();
  const Float t = rect.yPos();
  const Float r = rect.xPos() + rect.width();
  const Float b = rect.yPos() + rect.height();

  // Compute the min and max of the four transformed corners pre-translation;
  // then translate once at the end.
  FloatVec4 minMax = c3 +
      flip *
          min(min(c0 * l + c1 * t, c0 * r + c1 * t),
              min(c0 * l + c1 * b, c0 * r + c1 * b));

  return {minMax.x, minMax.y, minMax.z - minMax.x, minMax.w - minMax.y};
}

static Rectangle mapRectangleFromPerspectiveTransform(
    const Rectangle& rect,
    const FloatMat4 mat) {
  const FloatVec4 flip{1.f, 1.f, -1.f, -1.f};

  const FloatVec4 c0 = {mat.m[0], mat.m[1], mat.m[2], mat.m[3]};
  const FloatVec4 c1 = {mat.m[4], mat.m[5], mat.m[6], mat.m[7]};
  const FloatVec4 c3 = {mat.m[12], mat.m[13], mat.m[14], mat.m[15]};

  const Float l = rect.xPos();
  const Float t = rect.yPos();
  const Float r = rect.xPos() + rect.width();
  const Float b = rect.yPos() + rect.height();

  const FloatVec4 tl = c0 * l + c1 * t + c3;
  const FloatVec4 tr = c0 * r + c1 * t + c3;
  const FloatVec4 bl = c0 * l + c1 * b + c3;
  const FloatVec4 br = c0 * r + c1 * b + c3;

  constexpr Float kW0PlaneDistance = 1.f / 1024.f;

  // After clipping to w>0 and projecting to 2d, 'project' employs the same
  // negation trick to compute min and max at the same time.
  auto project =
      [&flip](const FloatVec4& p0, const FloatVec4& p1, const FloatVec4& p2) {
        float w0 = p0.w;
        if (w0 >= kW0PlaneDistance) {
          // Unclipped, just divide by w
          return flip * FloatVec4{p0.x, p0.y, p0.x, p0.y} / w0;
        } else {
          auto clip = [&](const FloatVec4& p) {
            Float w = p.w;
            if (w >= kW0PlaneDistance) {
              Float t = (kW0PlaneDistance - w0) / (w - w0);
              FloatVec2 c = (t * FloatVec2{p.x, p.y} +
                             (1.f - t) * FloatVec2{p0.x, p0.y}) /
                  kW0PlaneDistance;
              return flip * FloatVec4{c.x, c.y, c.x, c.y};
            } else {
              return FloatVec4{INFINITY};
            }
          };
          return min(clip(p1), clip(p2));
        }
      };

  FloatVec4 minMax = flip *
      min(min(project(tl, tr, bl), project(tr, br, tl)),
          min(project(br, bl, tr), project(bl, tl, br)));

  return {minMax.x, minMax.y, minMax.z - minMax.x, minMax.w - minMax.y};
}

Rectangle FloatMat4::applyTo(const Rectangle& r) const {
  const bool hasPerspective =
      m[3] != 0 || m[7] != 0 || m[11] != 0 || m[15] != 1;
  if (hasPerspective) {
    return mapRectangleFromPerspectiveTransform(r, *this);
  } else {
    return mapRectangleFromAffineTransform(r, *this);
  }
}

bool typeIsResource(const Type type) {
  switch (type) {
    case Type::IMAGE:
    case Type::VIDEO:
    case Type::SOUND:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::KEYFRAMES:
    case Type::SPARK_EFFECT:
    case Type::LOTTIE_ANIMATION:
    case Type::MODEL_3D:
      return true;
    case Type::FLOAT:
    case Type::VEC2:
    case Type::VEC3:
    case Type::VEC4:
    case Type::BOOLEAN:
    case Type::INTEGER:
    case Type::PATH:
    case Type::STRING:
    case Type::UNSTRUCTURED:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::LAYER_EFFECTS:
    case Type::RAW_DATA:
    case Type::COLOR:
      return false;
  }
}

bool typeIsAbleToReferenceResources(const Type type) {
  return typeIsResource(type) || type == Type::UNSTRUCTURED;
}

// These functions serve as a LUT for finding the right dynamic type from a C
// type
template <>
Type DiamondType<Float>() {
  return Type::FLOAT;
};
template <>
Type DiamondType<FloatVec2>() {
  return Type::VEC2;
};
template <>
Type DiamondType<FloatVec3>() {
  return Type::VEC3;
};
template <>
Type DiamondType<FloatVec4>() {
  return Type::VEC4;
};
template <>
Type DiamondType<Integer>() {
  return Type::INTEGER;
};
template <>
Type DiamondType<Bool>() {
  return Type::BOOLEAN;
};
template <>
Type DiamondType<std::string>() {
  return Type::STRING;
};
template <>
Type DiamondType<Unstructured>() {
  return Type::UNSTRUCTURED;
};
template <>
Type DiamondType<Path>() {
  return Type::PATH;
};
template <>
Type DiamondType<PatchIndexPath>() {
  return Type::PATCH_INDEX_PATH;
};
template <>
Type DiamondType<ID>() {
  return Type::IMAGE;
}; // TODO: make this system flexible enough to use template metaprogramming for
   // Image / Video
template <>
Type DiamondType<Dimension>() {
  return Type::DIMENSION;
};
template <>
Type DiamondType<DimensionVec2>() {
  return Type::DIMENSION_VEC2;
};
template <>
Type DiamondType<TextAttributes>() {
  return Type::TEXT_ATTRIBUTES;
};
template <>
Type DiamondType<LayerEffects>() {
  return Type::LAYER_EFFECTS;
};
template <>
Type DiamondType<Spacing>() {
  return Type::SPACING;
};
template <>
Type DiamondType<SpacingVec2>() {
  return Type::SPACING_VEC2;
};
template <>
Type DiamondType<RawData>() {
  return Type::RAW_DATA;
};
template <>
Type DiamondType<GradientColor>() {
  return Type::COLOR;
};
} // namespace diamond::engine

size_t std::hash<diamond::engine::FloatVec2>::operator()(
    const diamond::engine::FloatVec2& floatVec2) const {
  size_t seed = 0;
  diamond::hash_combine(seed, floatVec2.x);
  diamond::hash_combine(seed, floatVec2.y);
  return seed;
}

size_t std::hash<diamond::engine::FloatVec3>::operator()(
    const diamond::engine::FloatVec3& floatVec3) const {
  size_t seed = 0;
  diamond::hash_combine(seed, floatVec3.x);
  diamond::hash_combine(seed, floatVec3.y);
  diamond::hash_combine(seed, floatVec3.z);
  return seed;
}

size_t std::hash<diamond::engine::FloatVec4>::operator()(
    const diamond::engine::FloatVec4& floatVec4) const {
  size_t seed = 0;
  diamond::hash_combine(seed, floatVec4.x);
  diamond::hash_combine(seed, floatVec4.y);
  diamond::hash_combine(seed, floatVec4.z);
  diamond::hash_combine(seed, floatVec4.w);
  return seed;
}

size_t std::hash<diamond::engine::FloatMat4>::operator()(
    const diamond::engine::FloatMat4& floatMat4) const {
  size_t seed = 0;
  for (double f : floatMat4.m) {
    diamond::hash_combine(seed, f);
  }
  return seed;
}

size_t std::hash<diamond::engine::Dimension>::operator()(
    const diamond::engine::Dimension& dimension) const {
  size_t seed = 0;
  diamond::hash_combine(seed, dimension.type);
  diamond::hash_combine(seed, dimension.value);
  return seed;
}

size_t std::hash<diamond::engine::DimensionVec2>::operator()(
    const diamond::engine::DimensionVec2& dimensionVec2) const {
  size_t seed = 0;
  diamond::hash_combine(seed, dimensionVec2.x);
  diamond::hash_combine(seed, dimensionVec2.y);
  return seed;
}

size_t std::hash<diamond::engine::Spacing>::operator()(
    const diamond::engine::Spacing& spacing) const {
  size_t seed = 0;
  diamond::hash_combine(seed, spacing.type);
  diamond::hash_combine(seed, spacing.value);
  return seed;
}

size_t std::hash<diamond::engine::SpacingVec2>::operator()(
    const diamond::engine::SpacingVec2& spacingVec2) const {
  size_t seed = 0;
  diamond::hash_combine(seed, spacingVec2.x);
  diamond::hash_combine(seed, spacingVec2.y);
  return seed;
}

size_t std::hash<diamond::engine::RawData>::operator()(
    const diamond::engine::RawData& rawData) const {
  return rawData.hash();
}

size_t std::hash<diamond::engine::GradientStop>::operator()(
    const diamond::engine::GradientStop& gradientStop) const {
  size_t seed = 0;
  diamond::hash_combine(seed, gradientStop.position);
  diamond::hash_combine(seed, gradientStop.color);
  return seed;
}

size_t std::hash<diamond::engine::GradientColor>::operator()(
    const diamond::engine::GradientColor& gradientColor) const {
  size_t seed = 0;
  for (const auto& gradientStop : gradientColor.gradientStops) {
    diamond::hash_combine(seed, gradientStop); // uses std::hash<GradientStop>
  }
  diamond::hash_combine(seed, gradientColor.type);
  diamond::hash_combine(seed, gradientColor.startPosition);
  diamond::hash_combine(seed, gradientColor.endPosition);
  diamond::hash_combine(seed, gradientColor.ratio);
  return seed;
}
