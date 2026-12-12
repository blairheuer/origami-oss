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
#include <diamond/foundation/unstructured.h>

namespace diamond::engine {

/// Parse a GradientStop from an Unstructured map with "color" (hex string) and
/// "progress" (float) keys.
GradientStop parseGradientStop(const Unstructured::Map& stopMap);

/// Parse a Point from an Unstructured map with "x" and "y" keys.
Point parsePointFromUnstructured(
    const Unstructured::Map& pointMap,
    Point defaultValue);

/// Parse a GradientColorType from a type string ("linear" or "radial").
GradientColorType parseGradientColorType(
    const std::string& typeStr,
    GradientColorType defaultValue = GradientColorType::NONE);

/// Sample the interpolated color at a given position from a list of gradient
/// stops. Assumes stops are sorted by position. Returns defaultColor if stops
/// is empty.
Color interpolateColorAtPosition(
    const std::vector<GradientStop>& stops,
    Float position,
    Color defaultColor = {1, 1, 1, 1});

} // namespace diamond::engine
