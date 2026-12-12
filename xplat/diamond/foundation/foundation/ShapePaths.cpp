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

#include "ShapePaths.h"

#include <diamond/foundation/geometry.h>
#include <diamond/foundation/path_builder.h>

namespace diamond::engine {
Rectangle adjustRect(const Rectangle& rect, Float adjustment) {
  return deRectangleMake(
      rect.xPos() + adjustment,
      rect.yPos() + adjustment,
      rect.width() - 2 * adjustment,
      rect.height() - 2 * adjustment);
}

Float ConstrainedCornerRadius(
    const Size& layerBoundsSize,
    const Float radius,
    const Float minimumRadius) {
  // Radius cannot be negative; also short circuit if zero.
  if (radius <= 0) {
    return 0;
  }

  // Radius shouldn't exceed half the height or width, clamp it.
  const Float maxRadius = std::max(minimumRadius, radius);
  return std::min(
      maxRadius,
      std::min(layerBoundsSize.width() / 2., layerBoundsSize.height() / 2.));
}

inline static Float _adjustCornerRadiusComponent(
    const Float radius,
    const Size& layerBoundsSize,
    const Float adjustment,
    const Float minRadius) {
  // CGPathAddArc needs a non-zero radius in order to have the path still be
  // rounded, so if there was a corner radius and our adjustment hits zero, we
  // need to make sure that it is just enough to keep the corner rounded. This
  // bug would surface when positioned Inside and radius if half the border
  // width.
  static const Float epsilon = 0.001;

  Float newRadius =
      ConstrainedCornerRadius(layerBoundsSize, radius - adjustment, minRadius);
  if (diamond::math::FloatIsZero(newRadius)) {
    return epsilon;
  }
  return newRadius;
}

inline static CornersRadius _radiusWithAdjustment(
    const CornersRadius& radii,
    const Size& layerBoundsSize,
    const Float adjustment,
    const Float minRadius) {
  return CornersRadius{
      diamond::math::FloatIsZero(radii.topLeft)
          ? 0.
          : _adjustCornerRadiusComponent(
                radii.topLeft, layerBoundsSize, adjustment, minRadius),
      diamond::math::FloatIsZero(radii.topRight)
          ? 0.
          : _adjustCornerRadiusComponent(
                radii.topRight, layerBoundsSize, adjustment, minRadius),
      diamond::math::FloatIsZero(radii.bottomLeft)
          ? 0.
          : _adjustCornerRadiusComponent(
                radii.bottomLeft, layerBoundsSize, adjustment, minRadius),
      diamond::math::FloatIsZero(radii.bottomRight)
          ? 0.
          : _adjustCornerRadiusComponent(
                radii.bottomRight, layerBoundsSize, adjustment, minRadius),
  };
}

static void _pathBuilderAddTopRightSquircle(
    PathBuilder& pathBuilder,
    const Rectangle& rect,
    const Float radius,
    const Float p,
    const Float a,
    const Float b,
    const Float c,
    const Float d,
    const Float angle) {
  const Float posX = rect.xPos();
  const Float posY = rect.yPos();
  const Float width = rect.width();
  const Float height = rect.height();
  if (diamond::math::FloatIsZero(radius)) {
    pathBuilder.lineTo(dePointMake(posX + width, posY));
  } else {
    pathBuilder
        .lineTo(dePointMake(posX + std::max(width / 2., width - p), posY))
        .curveTo(
            dePointMake(posX + width - (p - a), posY),
            dePointMake(posX + width - (p - a - b), posY),
            dePointMake(posX + width - (p - a - b - c), posY + d))
        .arc(
            dePointMake(posX + width - radius, posY + radius),
            radius,
            (270. + angle) / 180. * M_PI,
            (360. - angle) / 180. * M_PI,
            false)
        .curveTo(
            dePointMake(posX + width, posY + (p - a - b)),
            dePointMake(posX + width, posY + (p - a)),
            dePointMake(posX + width, posY + std::min(height / 2., p)));
  }
}

static void _pathBuilderAddBottomRightSquircle(
    PathBuilder& pathBuilder,
    const Rectangle& rect,
    const Float radius,
    const Float p,
    const Float a,
    const Float b,
    const Float c,
    const Float d,
    const Float angle) {
  const Float posX = rect.xPos();
  const Float posY = rect.yPos();
  const Float width = rect.width();
  const Float height = rect.height();
  if (diamond::math::FloatIsZero(radius)) {
    pathBuilder.lineTo(dePointMake(posX + width, posY + height));
  } else {
    pathBuilder
        .lineTo(
            dePointMake(posX + width, posY + std::max(height / 2., height - p)))
        .curveTo(
            dePointMake(posX + width, posY + height - (p - a)),
            dePointMake(posX + width, posY + height - (p - a - b)),
            dePointMake(posX + width - d, posY + height - (p - a - b - c)))
        .arc(
            dePointMake(posX + width - radius, posY + height - radius),
            radius,
            (0. + angle) / 180. * M_PI,
            (90. - angle) / 180. * M_PI,
            false)
        .curveTo(
            dePointMake(posX + width - (p - a - b), posY + height),
            dePointMake(posX + width - (p - a), posY + height),
            dePointMake(posX + std::max(width / 2., width - p), posY + height));
  }
}

static void _pathBuilderAddBottomLeftSquircle(
    PathBuilder& pathBuilder,
    const Rectangle& rect,
    const Float radius,
    const Float p,
    const Float a,
    const Float b,
    const Float c,
    const Float d,
    const Float angle) {
  const Float posX = rect.xPos();
  const Float posY = rect.yPos();
  const Float width = rect.width();
  const Float height = rect.height();
  if (diamond::math::FloatIsZero(radius)) {
    pathBuilder.lineTo(dePointMake(posX, posY + height));
  } else {
    pathBuilder
        .lineTo(dePointMake(posX + std::min(width / 2., p), posY + height))
        .curveTo(
            dePointMake(posX + (p - a), posY + height),
            dePointMake(posX + (p - a - b), posY + height),
            dePointMake(posX + (p - a - b - c), posY + height - d))
        .arc(
            dePointMake(posX + radius, posY + height - radius),
            radius,
            (90. + angle) / 180. * M_PI,
            (180. - angle) / 180. * M_PI,
            false)
        .curveTo(
            dePointMake(posX, posY + height - (p - a - b)),
            dePointMake(posX, posY + height - (p - a)),
            dePointMake(posX, posY + std::max(height / 2., height - p)));
  }
}

static void _pathBuilderAddTopLeftSquircle(
    PathBuilder& pathBuilder,
    const Rectangle& rect,
    const Float radius,
    const Float p,
    const Float a,
    const Float b,
    const Float c,
    const Float d,
    const Float angle) {
  const Float posX = rect.xPos();
  const Float posY = rect.yPos();
  const Float width = rect.width();
  const Float height = rect.height();
  if (diamond::math::FloatIsZero(radius)) {
    pathBuilder.lineTo(dePointMake(posX, posY));
  } else {
    pathBuilder.lineTo(dePointMake(posX, posY + std::min(height / 2., p)))
        .curveTo(
            dePointMake(posX, posY + (p - a)),
            dePointMake(posX, posY + (p - a - b)),
            dePointMake(posX + d, posY + (p - a - b - c)))
        .arc(
            dePointMake(posX + radius, posY + radius),
            radius,
            (180. + angle) / 180. * M_PI,
            (270. - angle) / 180. * M_PI,
            false)
        .curveTo(
            dePointMake(posX + (p - a - b), posY),
            dePointMake(posX + (p - a), posY),
            dePointMake(posX + std::min(width / 2., p), posY));
  }
}

static void _pathBuilderAddSquircleRadius(
    PathBuilder& pathBuilder,
    const Rectangle& rect,
    const Float radius,
    const Float smoothness,
    const ShapeCorner corner) {
  constexpr Float ANGLE_TO_RADIANS = M_PI / 180.;
  const Float shortest_l = std::min(rect.width(), rect.height());

  Float angle_alpha, angle_beta;

  const Float p = std::min(shortest_l / 2., (1 + smoothness) * radius);

  if (radius > shortest_l / 4.) {
    const auto change_percentage = (radius - shortest_l / 4) / (shortest_l / 4);
    angle_beta = 90 * (1 - smoothness * (1 - change_percentage));
    angle_alpha = 45 * smoothness * (1 - change_percentage);
  } else {
    angle_beta = 90 * (1 - smoothness);
    angle_alpha = 45 * smoothness;
  }

  const Float angle_theta = (90 - angle_beta) / 2.;

  const Float d_div_c = std::tan(angle_alpha * ANGLE_TO_RADIANS);
  const Float h_longest =
      radius * std::tan(angle_theta / 2. * ANGLE_TO_RADIANS);

  const Float l = std::sin(angle_beta / 2. * ANGLE_TO_RADIANS) * radius *
      std::pow(2., 1. / 2.);
  const Float c = h_longest * std::cos(angle_alpha * ANGLE_TO_RADIANS);
  const Float d = c * d_div_c;
  const Float b = ((p - l) - (1 + d_div_c) * c) / 3.;
  const Float a = 2 * b;

  switch (corner) {
    case ShapeCorner::TopLeft:
      _pathBuilderAddTopLeftSquircle(
          pathBuilder, rect, radius, p, a, b, c, d, angle_theta);
      break;
    case ShapeCorner::BottomLeft:
      _pathBuilderAddBottomLeftSquircle(
          pathBuilder, rect, radius, p, a, b, c, d, angle_theta);
      break;
    case ShapeCorner::TopRight:
      _pathBuilderAddTopRightSquircle(
          pathBuilder, rect, radius, p, a, b, c, d, angle_theta);
      break;
    case ShapeCorner::BottomRight:
      _pathBuilderAddBottomRightSquircle(
          pathBuilder, rect, radius, p, a, b, c, d, angle_theta);
      break;
  }
}

inline static void _pathBuilderRoundedRectIndependentCorners(
    PathBuilder& pathBuilder,
    const Rectangle& rect,
    const CornersRadius& radius,
    const Float smoothness) {
  // Code taken and adapted from:
  // https://github.com/MartinRGB/Figma_Squircles_Approximation/blob/master/js/rounded-corners.js
  /*
   MIT License

   Copyright (c) 2021 MartinRGB

   Permission is hereby granted, free of charge, to any person obtaining a copy
   of this software and associated documentation files (the "Software"), to deal
   in the Software without restriction, including without limitation the rights
   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
   copies of the Software, and to permit persons to whom the Software is
   furnished to do so, subject to the following conditions:

   The above copyright notice and this permission notice shall be included in
   all copies or substantial portions of the Software.

   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
   SOFTWARE.
   */

  _pathBuilderAddSquircleRadius(
      pathBuilder, rect, radius.topRight, smoothness, ShapeCorner::TopRight);
  _pathBuilderAddSquircleRadius(
      pathBuilder,
      rect,
      radius.bottomRight,
      smoothness,
      ShapeCorner::BottomRight);
  _pathBuilderAddSquircleRadius(
      pathBuilder,
      rect,
      radius.bottomLeft,
      smoothness,
      ShapeCorner::BottomLeft);
  _pathBuilderAddSquircleRadius(
      pathBuilder, rect, radius.topLeft, smoothness, ShapeCorner::TopLeft);
}

// Path for a rect with corner radius, adjusted by specified amount.
Path ShapePathForRectangle(
    const Rectangle& originalRect,
    const CornersRadius& radius,
    const Float smoothness,
    const Float adjustment,
    const Float minRadius) {
  const Rectangle rect = adjustRect(originalRect, adjustment);
  auto newRadius =
      _radiusWithAdjustment(radius, rect.size(), adjustment, minRadius);

  PathBuilder pathBuilder;
  pathBuilder.moveTo(
      dePointMake(rect.xPos() + rect.width() / 2.0, rect.yPos()));
  _pathBuilderRoundedRectIndependentCorners(
      pathBuilder, rect, newRadius, smoothness);

  return pathBuilder.close().build();
}

// Path for a ellipse, adjusted by specified amount.
Path ShapePathForEllipse(
    const Rectangle& originalRect,
    const Float adjustment) {
  const Rectangle rect = adjustRect(originalRect, adjustment);
  PathBuilder pathBuilder;

  return pathBuilder
      .ellipse(rect.origin() + (rect.size() / 2.), rect.size() / 2.)
      .build();
}
} // namespace diamond::engine
