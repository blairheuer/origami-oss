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

namespace diamond::engine {
/// Returns true if the rectangle has no width or height.
bool rectangleIsEmpty(const Rectangle& rect);

/// Returns whether a rectangle contains a specified point.
bool rectangleContainsPoint(const Rectangle& rect, const Point& point);

/// Returns whether two rectangles intersect.
bool rectanglesIntersect(const Rectangle& r1, const Rectangle& r2);
} // namespace diamond::engine
