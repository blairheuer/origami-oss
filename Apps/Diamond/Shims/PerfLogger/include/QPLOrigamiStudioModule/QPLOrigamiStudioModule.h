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

#include <stdint.h>

/// Marker identifiers for the no-op performance markers.
struct QPLOrigamiStudioModuleIds {
  int16_t MODULE_ID;
  int32_t DRAW_LAYER_NON_LAYOUT;
  int32_t DRAW_LAYER_WITH_LAYOUT;
  int32_t DRAW_LAYER_FIRST_RESIZE_FRAME;
  int32_t DRAW_LAYER_WITH_LAYOUT_SETUP;
  int32_t DRAW_LAYER_WITH_LAYOUT_PREVIEW;
  int32_t REORDER_LAYER_SETUP;
  int32_t REORDER_LAYER_PREVIEW;
  int32_t REORDER_LAYER;
  int32_t TOGGLE_LAYER_GROUP_EXPAND;
  int32_t SELECT_LAYER;
  int32_t DRAG_LAYER_NON_LAYOUT_FIRST_FRAME;
  int32_t OPEN_DOCUMENT;
  int32_t GROUP_LAYERS;
  int32_t INSERT_LAYER;
  int32_t INSERT_PATCH;
  int32_t DELETE_PATCHES;
  int32_t DELETE_LAYERS;
  int32_t PATCH_LIBRARY_LOAD;
  int32_t CONNECTION_DRAG_START;
  int32_t CONNECTION_DRAG_END;
  int32_t CONNECTION_DRAG_CONTINUOUS;
  int32_t PASTE_SEMAPHORE;
  int32_t PATCH_GRAPH_ZOOM_END;
  int32_t PATCH_GRAPH_SELECT;
  int32_t CHANGE_CONTAINER;
};

static const struct QPLOrigamiStudioModuleIds QPLOrigamiStudioModule = {
  .MODULE_ID = 1,
  .DRAW_LAYER_NON_LAYOUT = 1,
  .DRAW_LAYER_WITH_LAYOUT = 2,
  .DRAW_LAYER_FIRST_RESIZE_FRAME = 3,
  .DRAW_LAYER_WITH_LAYOUT_SETUP = 4,
  .DRAW_LAYER_WITH_LAYOUT_PREVIEW = 5,
  .REORDER_LAYER_SETUP = 6,
  .REORDER_LAYER_PREVIEW = 7,
  .REORDER_LAYER = 8,
  .TOGGLE_LAYER_GROUP_EXPAND = 9,
  .SELECT_LAYER = 10,
  .DRAG_LAYER_NON_LAYOUT_FIRST_FRAME = 11,
  .OPEN_DOCUMENT = 12,
  .GROUP_LAYERS = 13,
  .INSERT_LAYER = 14,
  .INSERT_PATCH = 15,
  .DELETE_PATCHES = 16,
  .DELETE_LAYERS = 17,
  .PATCH_LIBRARY_LOAD = 18,
  .CONNECTION_DRAG_START = 19,
  .CONNECTION_DRAG_END = 20,
  .CONNECTION_DRAG_CONTINUOUS = 21,
  .PASTE_SEMAPHORE = 22,
  .PATCH_GRAPH_ZOOM_END = 23,
  .PATCH_GRAPH_SELECT = 24,
  .CHANGE_CONTAINER = 25,
};
