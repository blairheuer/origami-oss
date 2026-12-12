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

#include "geometry.h"

#include <diamond/foundation/dmath.h>

namespace diamond::engine {
bool rectangleIsEmpty(const Rectangle& rect) {
  return math::FloatIsZero(rect.width()) || math::FloatIsZero(rect.height());
}

bool rectangleContainsPoint(const Rectangle& rect, const Point& point) {
  return !rectangleIsEmpty(rect) && point.xPos() >= rect.origin().xPos() &&
      point.yPos() >= rect.origin().yPos() &&
      point.xPos() <= (rect.origin().xPos() + rect.size().width()) &&
      point.yPos() <= (rect.origin().yPos() + rect.size().height());
}

bool rectanglesIntersect(const Rectangle& r1, const Rectangle& r2) {
  const Point maxP1 = dePointMake(
      r1.origin().xPos() + r1.size().width(),
      r1.origin().yPos() + r1.size().height());
  const Point maxP2 = dePointMake(
      r2.origin().xPos() + r2.size().width(),
      r2.origin().yPos() + r2.size().height());

  return le(r1.origin(), maxP2) && ge(maxP1, r2.origin());
}
} // namespace diamond::engine
