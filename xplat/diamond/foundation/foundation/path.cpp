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

#include "path.h"

#include <array>
#include <cassert>
#include <cmath>
#include <limits>
#include <utility>

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/geometry.h>
#include <diamond/foundation/value.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
#pragma mark - PathInstruction

std::string pathInstructionToString(const PathInstruction& instruction) {
  switch (instruction) {
    case PathInstruction::MoveTo:
      return PathUnstructuredKeys::moveTo();
    case PathInstruction::LineTo:
      return PathUnstructuredKeys::lineTo();
    case PathInstruction::CurveTo:
      return PathUnstructuredKeys::curveTo();
    case PathInstruction::QuadCurveTo:
      return PathUnstructuredKeys::quadCurveTo();
    case PathInstruction::Arc:
      return PathUnstructuredKeys::arc();
    case PathInstruction::Close:
      return PathUnstructuredKeys::close();
  }
}

PathInstruction stringToPathInstruction(const std::string& instruction) {
  if (instruction == PathUnstructuredKeys::moveTo()) {
    return PathInstruction::MoveTo;
  } else if (instruction == PathUnstructuredKeys::lineTo()) {
    return PathInstruction::LineTo;
  } else if (instruction == PathUnstructuredKeys::curveTo()) {
    return PathInstruction::CurveTo;
  } else if (instruction == PathUnstructuredKeys::quadCurveTo()) {
    return PathInstruction::QuadCurveTo;
  } else if (instruction == PathUnstructuredKeys::arc()) {
    return PathInstruction::Arc;
  } else if (
      instruction == PathUnstructuredKeys::legacyClose() ||
      instruction == PathUnstructuredKeys::close()) {
    return PathInstruction::Close;
  } else {
    assert(0);
    return PathInstruction::Close;
  }
}

#pragma mark - PathElement

bool PathElement::operator==(const PathElement& other) const {
  return instruction == other.instruction && points == other.points;
}

bool PathElement::operator!=(const PathElement& other) const {
  return !(*this == other);
}

Unstructured PathElement::asUnstructured() const {
  std::string strInstruction = pathInstructionToString(instruction);
  switch (instruction) {
    case PathInstruction::MoveTo:
    case PathInstruction::LineTo: {
      const size_t pointCount = points.size();
      return Unstructured::Map{
          {PathUnstructuredKeys::type(), Unstructured(strInstruction)},
          {PathUnstructuredKeys::point(),
           Unstructured(pointCount > 0 ? points.at(0) : FloatVec2{})}};
    }
    case PathInstruction::CurveTo: {
      const size_t pointCount = points.size();
      return Unstructured::Map{
          {PathUnstructuredKeys::type(), Unstructured(strInstruction)},
          {PathUnstructuredKeys::curveFrom(),
           Unstructured(pointCount > 0 ? points.at(0) : FloatVec2{})},
          {PathUnstructuredKeys::curveTo(),
           Unstructured(pointCount > 1 ? points.at(1) : FloatVec2{})},
          {PathUnstructuredKeys::point(),
           Unstructured(pointCount > 2 ? points.at(2) : FloatVec2{})},
      };
    }
    case PathInstruction::QuadCurveTo:
    // TODO(blair: Semaphore does not support this. Should be an error? Use
    // CurveTo and warn?
    case PathInstruction::Arc:
      // Arc is also unsupported. Its currently only used as a bridge between
      // SkPath and CGPath
      return Unstructured();
    case PathInstruction::Close:
      return Unstructured::Map{
          {PathUnstructuredKeys::type(), Unstructured(strInstruction)}};
  }
}

#pragma mark - Path

bool Path::operator==(const Path& other) const {
  return elements == other.elements && identifier == other.identifier;
}

bool Path::operator!=(const Path& other) const {
  return !(*this == other);
}

const std::shared_ptr<const Path>& Path::empty() {
  static const Path emptyPath{};
  static std::shared_ptr<const Path> emptyPathSharedPtr;
  if (!emptyPathSharedPtr) {
    emptyPathSharedPtr = std::make_shared<const Path>(emptyPath);
  }
  return emptyPathSharedPtr;
}

bool Path::isEmpty() const {
  return elements.empty();
}

Unstructured Path::asUnstructured() const {
  if (isEmpty()) {
    return Unstructured::empty();
  }
  Unstructured::Array pathArray;
  pathArray.reserve(elements.size());
  for (const auto& element : elements) {
    pathArray.push_back(element.asUnstructured());
  }
  return Unstructured::Map{
      {PathUnstructuredKeys::shapePath(), std::move(pathArray)}};
}

static FloatVec2 _convertPoint(FloatVec2 point, FloatVec4 computedFrame) {
  return (diamond::engine::FloatVec2){
      .x = killNaNs((point.x - computedFrame.x) / computedFrame.z),
      .y = killNaNs((point.y - computedFrame.y) / computedFrame.w),
  };
}

Path Path::convertFrame(FloatVec4 frame) const {
  Path path;
  path.elements.reserve(elements.size());
  for (const auto& element : elements) {
    PathElement newElement;
    newElement.instruction = element.instruction;
    newElement.points.reserve(element.points.size());
    for (const auto& point : element.points) {
      newElement.points.push_back(_convertPoint(point, frame));
    }
    path.elements.push_back(std::move(newElement));
  }
  return path;
}

#pragma mark - Bounds

static FloatVec2
safely_find_root(FloatVec2 i, FloatVec2 a, FloatVec2 b, FloatVec2 c) {
  if (math::FloatIsZero(a.x) || math::FloatIsZero(a.y)) {
    return killNaNs(-c / b);
  }
  return i / a;
}

static std::pair<FloatVec2, FloatVec2> extremePointsFromCubicBezier(
    const FloatVec2& p0,
    const FloatVec2& p1,
    const FloatVec2& p2,
    const FloatVec2& p3) {
  // First we begin by getting the extreme points from the start and end points
  // in the curve.
  std::array<FloatVec2, 2> extreme;
  extreme[0] = min(p0, p3);
  extreme[1] = max(p0, p3);

  // In order to find out the extreme points of the control points of the curve
  // we need the derivative of the bezier curve to find out its local minimums
  // and maximums.
  //
  // | c |   |        -p0 + p1            |
  // | b | = | 2 ⋅ ( p0-2 ⋅ p1 + 1 ⋅ p2)  |
  // | a |   | −p0 + 3 ⋅ p1 − 3 ⋅ p2 + p3 |
  //
  // Taken from: https://github.polettix.it/ETOOBUSY/2020/07/09/bezier-extremes/

  FloatVec2 c = -1.0 * p0 + 1.0 * p1;
  FloatVec2 b = 2. * (1.0 * p0 - 2.0 * p1 + 1.0 * p2);
  FloatVec2 a = -1.0 * p0 + 3.0 * p1 - 3.0 * p2 + 1.0 * p3;

  // Then we need to solve the quadratic equation
  FloatVec2 h = b * b - a * c;

  if (h.x > 0.0 || h.y > 0.0) {
    const FloatVec2 g = sqrt(abs(h));

    // Then we need to solve the curve for the points
    // The explicit form of the curve is:
    //
    // B(t) = (1 - t)³⋅p0 + 3⋅(1 - t)²⋅t⋅p1 + 3⋅(1 - t)t²⋅p2 + t³⋅p3, 0 <= t <=
    // 1
    //
    // taken from: https://en.wikipedia.org/wiki/B%C3%A9zier_curve

    // When solving the quadratic equation make sure a is not zero to with
    // safely_find_root
    const FloatVec2 t1 = clamp(safely_find_root((-b - g), a, b, c), 0.0, 1.0);
    const FloatVec2 s1 = 1.0 - t1;

    const FloatVec2 t2 = clamp(safely_find_root((-b + g), a, b, c), 0.0, 1.0);
    const FloatVec2 s2 = 1.0 - t2;

    const FloatVec2 q1 = s1 * s1 * s1 * p0 + 3.0 * s1 * s1 * t1 * p1 +
        3.0 * s1 * t1 * t1 * p2 + t1 * t1 * t1 * p3;
    const FloatVec2 q2 = s2 * s2 * s2 * p0 + 3.0 * s2 * s2 * t2 * p1 +
        3.0 * s2 * t2 * t2 * p2 + t2 * t2 * t2 * p3;

    // Finally just get the min/max points.
    if (h.x > 0.0) {
      extreme[0].x = std::min(extreme[0].x, std::min(q1.x, q2.x));
      extreme[1].x = std::max(extreme[1].x, std::max(q1.x, q2.x));
    }

    if (h.y > 0.0) {
      extreme[0].y = std::min(extreme[0].y, std::min(q1.y, q2.y));
      extreme[1].y = std::max(extreme[1].y, std::max(q1.y, q2.y));
    }
  }

  return std::make_pair(extreme[0], extreme[1]);
}

Rectangle Path::computeBounds() const {
  const Float maxFloat = std::numeric_limits<Float>::max();
  const Float minFloat = std::numeric_limits<Float>::lowest();
  const FloatVec2 FloatVec2Max = {maxFloat, maxFloat};
  const FloatVec2 FloatVec2Min = {minFloat, minFloat};

  Point maxPoint = FloatVec2Min;
  Point minPoint = FloatVec2Max;
  Point currentPoint = FloatVec2Zero;

  for (const auto& element : elements) {
    switch (element.instruction) {
      case PathInstruction::MoveTo:
        if (element.points.size() == 1) {
          currentPoint = element.points[0];
        }
        break;
      case PathInstruction::LineTo:
        if (element.points.size() == 1) {
          maxPoint = max(maxPoint, currentPoint);
          minPoint = min(minPoint, currentPoint);
          currentPoint = element.points[0];
          maxPoint = max(maxPoint, currentPoint);
          minPoint = min(minPoint, currentPoint);
        }
        break;
      case PathInstruction::CurveTo:
        if (element.points.size() == 3) {
          const auto extremePoints = extremePointsFromCubicBezier(
              currentPoint,
              element.points[0],
              element.points[1],
              element.points[2]);
          maxPoint = max(maxPoint, extremePoints.first);
          minPoint = min(minPoint, extremePoints.first);
          maxPoint = max(maxPoint, extremePoints.second);
          minPoint = min(minPoint, extremePoints.second);
          currentPoint = element.points[2];
        }
        break;
      case PathInstruction::QuadCurveTo:
      case PathInstruction::Arc:
        // Unsuported
        return {};
      case PathInstruction::Close:
        break;
    }
  }

  if (maxPoint == FloatVec2Min || minPoint == FloatVec2Max) {
    return deRectangleMake(currentPoint, Size{});
  }

  const Size size = abs(maxPoint - minPoint);
  return deRectangleMake(minPoint, size);
}

Rectangle Path::boundingBox() const {
  // Path is immutable, so we can cache the bounds once we compute it
  // and avoid this potentially expensive operation happen more than once.
  if (rectangleIsEmpty(bounds_) && !elements.empty()) {
    bounds_ = computeBounds();
  }
  return bounds_;
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::Path>::operator()(
    const diamond::engine::Path& path) const {
  size_t seed = 0;
  diamond::hash_combine(
      seed, path.identifier); // Identifier should be unique enough
  return seed;
}
