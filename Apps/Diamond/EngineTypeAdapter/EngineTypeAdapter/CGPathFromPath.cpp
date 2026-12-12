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

#include "CGPathFromPath.h"

namespace diamond::renderer {
CGPathRef CGPathFromPath(const diamond::engine::Path &path) CF_RETURNS_RETAINED
{
  using namespace diamond::engine;

  if (path.elements.empty()) {
    return nullptr;
  }

  CGMutablePathRef renderPath = CGPathCreateMutable();
  if (!renderPath) {
    return nullptr;
  }

  for (const auto &element : path.elements) {
    switch (element.instruction) {
      case PathInstruction::MoveTo:
        if (!element.points.empty()) {
          CGPathMoveToPoint(renderPath, nullptr, element.points[0].x, element.points[0].y);
        }
        break;
      case PathInstruction::LineTo:
        if (!element.points.empty()) {
          CGPathAddLineToPoint(renderPath, nullptr, element.points[0].x, element.points[0].y);
        }
        break;
      case PathInstruction::CurveTo:
        if (element.points.size() >= 3) {
          CGPathAddCurveToPoint(renderPath,
                                nullptr,
                                element.points[0].x,
                                element.points[0].y,
                                element.points[1].x,
                                element.points[1].y,
                                element.points[2].x,
                                element.points[2].y);
        }
        break;
      case PathInstruction::QuadCurveTo:
        if (element.points.size() >= 2) {
          CGPathAddQuadCurveToPoint(
            renderPath, nullptr, element.points[0].x, element.points[0].y, element.points[1].x, element.points[1].y);
        }
        break;
      case PathInstruction::Arc:
        if (element.points.size() >= 3) {
          const auto radVec2 = (element.points[1] - element.points[0]) / 2.;
          // both components on radVec2 should be the same.
          const auto radius = radVec2.x;
          const auto pos = element.points[1] - radVec2;
          bool ccw = false;

          // The start and sweep angles are in the last point set.
          // From there we need to compute the endAngle and the ccw (clock counter wise)
          const auto startAngle = element.points[2].x;
          const auto sweepAngle = element.points[2].y;
          Float endAngle = sweepAngle + startAngle;

          if (endAngle > 360.) {
            ccw = true;
            endAngle = startAngle + (360. - sweepAngle);
          }

          CGPathAddArc(
            renderPath, nullptr, pos.x, pos.y, radius, startAngle / 180. * M_PI, endAngle / 180. * M_PI, ccw);
        }
        break;
      case PathInstruction::Close:
        CGPathCloseSubpath(renderPath);
        break;
      default:
        break;
    }
  }
  return renderPath;
}
} // namespace diamond::renderer
