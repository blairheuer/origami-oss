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

#include <vector>

#include <diamond/foundation/defs.h>
#include <diamond/foundation/path.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
enum class PathBuilderError : uint8_t {
  NoError = 0,
  UnstructuredNotAMap = 1,
  MissingPathKey = 2,
  PathKeyNotAnArray = 3,
  InstructionError = 4,
  MIN = NoError,
  MAX = InstructionError,
};

class PathBuilder {
 public:
  PathBuilder() {};

  // Bezier paths
  PathBuilder& moveTo(const FloatVec2& point);
  PathBuilder& lineTo(const FloatVec2& point);
  PathBuilder& curveTo(
      const FloatVec2& control1,
      const FloatVec2& control2,
      const FloatVec2& end);
  PathBuilder& quadCurveTo(const FloatVec2& control, const FloatVec2& end);
  PathBuilder& arcTo(const FloatVec2& point, const bool invert);

  /// Arc added is part of ellipse bounded by top-left and bottom-right, from
  /// startAngle through sweepAngle. Both startAngle and sweepAngle are measured
  /// in degrees, where zero degrees is aligned with the positive x-axis, and
  /// positive sweeps extends arc clockwise.
  /// - Parameters:
  /// - topLeft: top-left point of the oval bounds.
  /// - bottomRight: bottom-right point of the oval bounds.
  /// - startAngle: starting angle of arc in degrees.
  /// - sweepAngle: sweep, in degrees. Positive is clockwise; treated modulo 360
  PathBuilder& arc(
      const FloatVec2& topLeft,
      const FloatVec2& bottomRight,
      const Float startAngle,
      const Float sweepAngle);

  /// Adds and arc of a circle to the shape.
  /// - Parameters:
  /// - center: center of the arc.
  /// - radius: radius of the arc. Must be positive.
  /// - startAngle:is the angle to the first endpoint of the arc. Is measured in
  /// radians.
  /// - endAngle: is the angle to the second endpoint of the arc. Is measured in
  /// radians.
  /// - counterClockwise: if true if the arc is to be drawn clockwise, false
  /// otherwise.
  PathBuilder& arc(
      const FloatVec2& center,
      const Float radius,
      const Float startAngle,
      const Float endAngle,
      const bool counterClockwise);
  PathBuilder& close();
  PathBuilder& circle(const FloatVec2& center, const Float radius);
  PathBuilder& ellipse(const FloatVec2& center, const FloatVec2& size);

  PathBuilder&
  roundRect(const FloatVec2& point, const FloatVec2& size, const Float radius);

  PathBuilder&
  hexaRect(const FloatVec2& point, const FloatVec2& size, const Float radius);

  PathBuilder& append(const Path& p);

  Path build(const ID identifier = IDInvalid);
  Path build(
      const Unstructured& u,
      const Float scale = 1.0,
      const FloatVec4& computedFrame = {0.0, 0.0, 1.0, 0.0},
      const ID identifier = IDInvalid);
  PathBuilderError error() const;
  [[nodiscard]] const std::string& errorData() const;

 private:
  FloatVec2 cursor_ = FloatVec2{};
  std::vector<PathElement> data_;
  PathBuilderError error_ = PathBuilderError::NoError;
  std::string errorData_;
};
} // namespace diamond::engine
