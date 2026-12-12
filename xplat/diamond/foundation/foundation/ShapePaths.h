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

#include <algorithm>
#include <limits>

#include <diamond/foundation/path.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
struct CornersRadius {
  Float topLeft = 0.0;
  Float topRight = 0.0;
  Float bottomLeft = 0.0;
  Float bottomRight = 0.0;
};

// NOTE: This is the drawing order we're using, do not modify this enum order.
enum class ShapeCorner : uint8_t {
  TopRight,
  BottomRight,
  BottomLeft,
  TopLeft,
};

/// Creates a new rectangle with an adjustment, the adjustment can be a positive
/// or negative number.
Rectangle adjustRect(const Rectangle& rect, Float adjustment);

/// Clips the corner radius to [0, size/2]
Float ConstrainedCornerRadius(
    const Size& layerBoundsSize,
    const Float radius,
    const Float minimumRadius = std::numeric_limits<Float>::min());

/// Path for a rect with independent corner radius, adjusted by specified
/// amount. It also supports smoothness for the so called "Squircles"
Path ShapePathForRectangle(
    const Rectangle& originalRect,
    const CornersRadius& radius,
    const Float smoothness,
    const Float adjustment = 0,
    const Float minRadius = std::numeric_limits<Float>::min());

/// Path for a ellipse, adjusted by specified amount.
Path ShapePathForEllipse(
    const Rectangle& originalRect,
    const Float adjustment = 0);
} // namespace diamond::engine
