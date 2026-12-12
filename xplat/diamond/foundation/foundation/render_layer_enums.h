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

#include <diamond/foundation/render_layer_enums_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
// Looking for the following enums, please refer to render_layer_enums.fbs
// RenderLayerType
// LineCap
// LineJoin
// BlendMode
// GradientType
// VideoPlaybackType
// ContentMode

#pragma mark - Layout Options

enum class FlexDirection : Integer {
  COLUMN = 0,
  ROW,
  GRID,
};

static inline bool flexDirectionIsVertical(FlexDirection f) {
  return f == FlexDirection::ROW || f == FlexDirection::GRID;
}

static inline bool flexDirectionIsHorizontal(FlexDirection f) {
  return f == FlexDirection::COLUMN;
}

enum class FlexJustifyContent : Integer {
  FLEX_START = 0,
  CENTER,
  FLEX_END,
  SPACE_BETWEEN,
  SPACE_AROUND,
};

// This enum doesn't match the enum for Yoga because it makes more sense to
// present as Left/Center/Right align
enum class FlexAlignItems : Integer {
  START = 0,
  CENTER,
  END,
  STRETCH,
};

enum class FlexAlignSelf : Integer {
  AUTO = 0,
  FLEX_START,
  CENTER,
  FLEX_END,
  STRETCH,
};
} // namespace diamond::engine
