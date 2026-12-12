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

#include "gradient_color_utils.h"

#include <diamond/foundation/color_utils.h>

namespace diamond::engine {

GradientStop parseGradientStop(const Unstructured::Map& stopMap) {
  Color color = {0.0, 0.0, 0.0, 1.0};
  Float position = 0.0;

  auto colorIt = stopMap.find("color");
  if (colorIt != stopMap.end() &&
      colorIt->second.type() == Unstructured::Type::STRING) {
    rgba colorRgba = HEXTORGBA(colorIt->second.asString());
    color = static_cast<Color>(colorRgba);
  }

  auto progressIt = stopMap.find("progress");
  if (progressIt != stopMap.end() &&
      (progressIt->second.type() == Unstructured::Type::FLOAT ||
       progressIt->second.type() == Unstructured::Type::INTEGER)) {
    position = static_cast<Float>(progressIt->second.asFloat());
  }

  return GradientStop{position, color};
}

Point parsePointFromUnstructured(
    const Unstructured::Map& pointMap,
    Point defaultValue) {
  Point result = defaultValue;

  auto xIt = pointMap.find("x");
  if (xIt != pointMap.end() &&
      (xIt->second.type() == Unstructured::Type::FLOAT ||
       xIt->second.type() == Unstructured::Type::INTEGER)) {
    result.x = static_cast<Float>(xIt->second.asFloat());
  }

  auto yIt = pointMap.find("y");
  if (yIt != pointMap.end() &&
      (yIt->second.type() == Unstructured::Type::FLOAT ||
       yIt->second.type() == Unstructured::Type::INTEGER)) {
    result.y = static_cast<Float>(yIt->second.asFloat());
  }

  return result;
}

GradientColorType parseGradientColorType(
    const std::string& typeStr,
    GradientColorType defaultValue) {
  if (typeStr == "linear") {
    return GradientColorType::LINEAR;
  } else if (typeStr == "radial") {
    return GradientColorType::RADIAL;
  }
  return defaultValue;
}

Color interpolateColorAtPosition(
    const std::vector<GradientStop>& stops,
    Float position,
    Color defaultColor) {
  if (stops.empty()) {
    return defaultColor;
  }

  const GradientStop* before = nullptr;
  const GradientStop* after = nullptr;
  for (const auto& s : stops) {
    if (s.position <= position) {
      before = &s;
    }
    if (s.position >= position && !after) {
      after = &s;
    }
  }

  if (before && after && before != after) {
    double t =
        (position - before->position) / (after->position - before->position);
    return {
        before->color.x + (after->color.x - before->color.x) * t,
        before->color.y + (after->color.y - before->color.y) * t,
        before->color.z + (after->color.z - before->color.z) * t,
        before->color.w + (after->color.w - before->color.w) * t,
    };
  } else if (before) {
    return before->color;
  } else if (after) {
    return after->color;
  }

  return defaultColor;
}

} // namespace diamond::engine
