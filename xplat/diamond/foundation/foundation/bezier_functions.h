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

#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
#pragma mark - Bezier Curve Implementation
/**
 Defines a bezier curve with a start point, 2 control points and an end point.
 This curve can answer questions like "where is the point on the curve at T time
 interval?"
 */
struct BezierCurve {
  FloatVec2 startPoint = {0, 0};
  FloatVec2 endPoint = {1, 1};
  FloatVec2 controlPoint1 = {0, 0};
  FloatVec2 controlPoint2 = {1, 1};

  inline bool operator==(const BezierCurve& rhs) const {
    return startPoint == rhs.startPoint && endPoint == rhs.endPoint &&
        controlPoint1 == rhs.controlPoint1 &&
        controlPoint2 == rhs.controlPoint2;
  }

  inline Float resolve1DimensionalProgress(Float t) const {
    // Solve for Y. This uses a basic approach of a binary search to approximate
    struct Bounds {
      Float lower = 0;
      Float upper = 1;
    };

    // Specify some bounds and tolerance for the search
    Bounds bounds{0, 1};
    const Float tolerance = 0.000001;
    const Float targetX = t;

    // Safegaurd against unexpected input
    if (targetX < bounds.lower) {
      return resolve2DimensionalProgress(bounds.lower).y;
    } else if (targetX > bounds.upper) {
      return resolve2DimensionalProgress(bounds.upper).y;
    }

    // Helper Fn to calculate the new percent based on binary search bounds
    const auto percentFromBounds = [](const Bounds& b) {
      return (b.upper + b.lower) / 2.f;
    };

    // Start searching from the middle
    Float percent = percentFromBounds(bounds);
    FloatVec2 c = resolve2DimensionalProgress(percent);
    while (std::fabs(targetX - c.x) > tolerance) {
      if (targetX > c.x) {
        bounds.lower = percent;
      } else {
        bounds.upper = percent;
      }
      percent = percentFromBounds(bounds);
      c = resolve2DimensionalProgress(percent);
    }
    return c.y;
  }

  inline FloatVec2 resolve2DimensionalProgress(Float t) const {
    const Float oneMinusT = (1.0 - t);
    const Float oneMinusTPow2 = oneMinusT * oneMinusT;
    const Float oneMinusTPow3 = oneMinusTPow2 * oneMinusT;
    const Float tPow2 = t * t;
    const Float tPow3 = tPow2 * t;
    return {
        (oneMinusTPow3 * startPoint.x) +
            (3.0 * oneMinusTPow2 * t * controlPoint1.x) +
            (3.0 * oneMinusT * tPow2 * controlPoint2.x) + (tPow3 * endPoint.x),
        (oneMinusTPow3 * startPoint.y) +
            (3.0 * oneMinusTPow2 * t * controlPoint1.y) +
            (3.0 * oneMinusT * tPow2 * controlPoint2.y) + (tPow3 * endPoint.y),
    };
  }
};
} // namespace diamond::engine
