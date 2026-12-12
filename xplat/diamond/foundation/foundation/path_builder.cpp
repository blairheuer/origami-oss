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

#include "path_builder.h"

#include <algorithm>

#include <diamond/foundation/dmath.h>

namespace diamond::engine {
PathBuilder& PathBuilder::moveTo(const FloatVec2& point) {
  data_.emplace_back(
      PathElement{.instruction = PathInstruction::MoveTo, .points = {point}});
  cursor_ = point;
  return *this;
}

PathBuilder& PathBuilder::lineTo(const FloatVec2& point) {
  data_.emplace_back(
      PathElement{.instruction = PathInstruction::LineTo, .points = {point}});
  cursor_ = point;
  return *this;
}

PathBuilder& PathBuilder::curveTo(
    const FloatVec2& control1,
    const FloatVec2& control2,
    const FloatVec2& end) {
  data_.emplace_back(
      PathElement{
          .instruction = PathInstruction::CurveTo,
          .points = {control1, control2, end}});
  cursor_ = end;
  return *this;
}

PathBuilder& PathBuilder::circle(const FloatVec2& center, const Float r) {
  ellipse(center, {r, r});
  return *this;
}

PathBuilder& PathBuilder::ellipse(
    const FloatVec2& center,
    const FloatVec2& axes) {
  FloatVec2 dx = {axes.x, 0.0};
  FloatVec2 dy = {0.0, axes.y};

  data_.reserve(6); // Reserve space for number of operations below

  return moveTo(center + dx)
      .arcTo(center + dy, true)
      .arcTo(center - dx, false)
      .arcTo(center - dy, true)
      .arcTo(center + dx, false)
      .close();
}

PathBuilder& PathBuilder::quadCurveTo(
    const FloatVec2& control,
    const FloatVec2& end) {
  data_.emplace_back(
      PathElement{
          .instruction = PathInstruction::QuadCurveTo,
          .points = {control, end}});
  cursor_ = end;
  return *this;
}

PathBuilder& PathBuilder::close() {
  data_.emplace_back(
      PathElement{.instruction = PathInstruction::Close, .points = {}});
  return *this;
}

PathBuilder& PathBuilder::arc(
    const FloatVec2& topLeft,
    const FloatVec2& bottomRight,
    const Float startAngle,
    const Float sweepAngle) {
  data_.emplace_back(
      PathElement{
          .instruction = PathInstruction::Arc,
          // HACK: We bundle the angles together as the structure we have to
          // store data is a set of points.
          .points = {topLeft, bottomRight, {startAngle, sweepAngle}}});
  return *this;
}

PathBuilder& PathBuilder::arc(
    const FloatVec2& center,
    const Float radius,
    const Float startAngle,
    const Float endAngle,
    const bool counterClockwise) {
  const FloatVec2 topLeft = {center.x - radius, center.y - radius};
  const FloatVec2 bottomRight = {center.x + radius, center.y + radius};
  const Float ccw = counterClockwise ? 1.0 : 0.0;
  auto rad2Deg = [](Float r) { return r * (180. / M_PI); };
  const Float sweep = rad2Deg(endAngle - startAngle) - 360 * ccw;
  return arc(topLeft, bottomRight, rad2Deg(startAngle), sweep);
}

PathBuilder& PathBuilder::arcTo(const FloatVec2& point, const bool invert) {
  // There is an interesting discussion of choices for this value here:
  // http://spencermortensen.com/articles/bezier-circle/
  // The value I picked is the more "standard" one for compatibility
  const Float c = 0.552284749; // aka 4/3 * (sqrt(2) - 1)

  /*
   *  0---.
   *
   *       .
   *       |
   *       1
   */
  const FloatVec2 d = point - cursor_;

  if (!invert) {
    const FloatVec2 control1 = {cursor_.x + c * d.x, cursor_.y};
    const FloatVec2 control2 = {cursor_.x + d.x, cursor_.y + (1 - c) * d.y};
    return curveTo(control1, control2, point);
  } else {
    const FloatVec2 control1 = {cursor_.x, cursor_.y + c * d.y};
    const FloatVec2 control2 = {cursor_.x + (1 - c) * d.x, cursor_.y + d.y};
    return curveTo(control1, control2, point);
  }
}

PathBuilder& PathBuilder::roundRect(
    const FloatVec2& pt,
    const FloatVec2& sz,
    const Float radius) {
  /* pt
   *  . 0------1
   *   /        \
   *  7          2
   *  |          |
   *  |          |
   *  6          3
   *   \        /
   *    5------4  .pt+sz
   */

  Float r = std::min(std::min(sz.x / 2, sz.y / 2), radius);

  data_.reserve(10); // Reserve space for number of operations below

  return moveTo({pt.x + r, pt.y}) // 0
      .lineTo({pt.x + sz.x - r, pt.y}) // 1
      .arcTo({pt.x + sz.x, pt.y + r}, false) // 2
      .lineTo({pt.x + sz.x, pt.y + sz.y - r}) // 3
      .arcTo({pt.x + sz.x - r, pt.y + sz.y}, true) // 4
      .lineTo({pt.x + r, pt.y + sz.y}) // 5
      .arcTo({pt.x, pt.y + sz.y - r}, false) // 6
      .lineTo({pt.x, pt.y + r}) // 7
      .arcTo({pt.x + r, pt.y}, true) // 0
      .close();
}

PathBuilder&
PathBuilder::hexaRect(const FloatVec2& pt, const FloatVec2& sz, const Float r) {
  /* pt
   *  . 0------1
   *   /        \
   *  7          2
   *  |          |
   *  |          |
   *  6          3
   *   \        /
   *    5------4  .pt+sz
   */

  data_.reserve(9); // Reserve space for number of operations below

  return moveTo({pt.x + r, pt.y}) // 0
      .lineTo({pt.x + sz.x - r, pt.y}) // 1
      .lineTo({pt.x + sz.x, pt.y + r}) // 2
      .lineTo({pt.x + sz.x, pt.y + sz.y - r}) // 3
      .lineTo({pt.x + sz.x - r, pt.y + sz.y}) // 4
      .lineTo({pt.x + r, pt.y + sz.y}) // 5
      .lineTo({pt.x, pt.y + sz.y - r}) // 6
      .lineTo({pt.x, pt.y + r}) // 7
      .close();
}

PathBuilder& PathBuilder::append(const Path& p) {
  data_.insert(data_.end(), p.elements.begin(), p.elements.end());
  return *this;
}

Path PathBuilder::build(const ID identifier) {
  Path p;
  p.elements = std::move(data_);
  p.identifier = identifier;
  return p;
}

static bool _convertUnstructuredPoint(
    const Unstructured& instruction,
    const std::string& key,
    const FloatVec4& frame,
    Float scale,
    FloatVec2* point) {
  const auto& instructionMap = instruction.asMap();

  auto vecMap = instructionMap.find(key);
  if (vecMap == instructionMap.end()) {
    return false;
  }

  FloatVec2 vec2 = FloatVec2(vecMap->second);

  point->x = vec2.x * frame.z * scale;
  point->y = vec2.y * frame.w * scale;
  return true;
}

Path PathBuilder::build(
    const Unstructured& u,
    const Float scale,
    const FloatVec4& computedFrame,
    const ID identifier) {
  Path p;
  PathBuilder builder;

  if (u.type() != Unstructured::Type::MAP) {
    error_ = PathBuilderError::UnstructuredNotAMap;
    return p;
  }

  const auto shapeKeyIt = u.asMap().find(PathUnstructuredKeys::shapePath());
  if (shapeKeyIt == u.asMap().end()) {
    error_ = PathBuilderError::MissingPathKey;
    return p;
  }

  const auto& pathArray = shapeKeyIt->second;
  if (pathArray.type() != Unstructured::Type::ARRAY) {
    error_ = PathBuilderError::PathKeyNotAnArray;
    return p;
  }

  const auto& elements = pathArray.asArray();
  data_.reserve(
      elements.size()); // Reserve space for number of operations below
  for (const auto& element : elements) {
    if (element.type() != Unstructured::Type::MAP) {
      error_ = PathBuilderError::InstructionError;
      return p;
    }

    const auto& elementMap = element.asMap();
    auto type = elementMap.find(PathUnstructuredKeys::type());

    if (type == elementMap.end()) {
      error_ = PathBuilderError::InstructionError;
      errorData_ = PathUnstructuredKeys::type();
      return p;
    }

    std::string typeStr = type->second.asString();
    if (typeStr == PathUnstructuredKeys::moveTo()) {
      FloatVec2 point;
      if (_convertUnstructuredPoint(
              elementMap,
              PathUnstructuredKeys::point(),
              computedFrame,
              scale,
              &point)) {
        builder.moveTo(point);
      } else {
        error_ = PathBuilderError::InstructionError;
        errorData_ = PathUnstructuredKeys::point();
        return p;
      }
    } else if (typeStr == PathUnstructuredKeys::lineTo()) {
      FloatVec2 point;
      if (_convertUnstructuredPoint(
              elementMap,
              PathUnstructuredKeys::point(),
              computedFrame,
              scale,
              &point)) {
        builder.lineTo(point);
      } else {
        error_ = PathBuilderError::InstructionError;
        errorData_ = PathUnstructuredKeys::point();
        return p;
      }
    } else if (typeStr == PathUnstructuredKeys::curveTo()) {
      FloatVec2 point;
      if (!_convertUnstructuredPoint(
              elementMap,
              PathUnstructuredKeys::point(),
              computedFrame,
              scale,
              &point)) {
        errorData_ = PathUnstructuredKeys::point();
      }
      FloatVec2 curveFrom;
      if (!_convertUnstructuredPoint(
              elementMap,
              PathUnstructuredKeys::curveFrom(),
              computedFrame,
              scale,
              &curveFrom)) {
        errorData_ = PathUnstructuredKeys::curveFrom();
      }
      FloatVec2 curveTo;
      if (!_convertUnstructuredPoint(
              elementMap,
              PathUnstructuredKeys::curveTo(),
              computedFrame,
              scale,
              &curveTo)) {
        errorData_ = PathUnstructuredKeys::curveTo();
      }

      if (errorData_.empty()) {
        builder.curveTo(curveFrom, curveTo, point);
      } else {
        error_ = PathBuilderError::InstructionError;
        return p;
      }
    } else if (typeStr == PathUnstructuredKeys::close()) {
      builder.close();
    } else {
      error_ = PathBuilderError::InstructionError;
      errorData_ = typeStr;
      return p;
    }
  }

  return builder.build(identifier);
}

PathBuilderError PathBuilder::error() const {
  return error_;
}

const std::string& PathBuilder::errorData() const {
  return errorData_;
}
} // namespace diamond::engine
