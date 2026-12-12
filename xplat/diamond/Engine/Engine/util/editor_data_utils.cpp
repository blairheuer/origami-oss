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

#include "editor_data_utils.h"

#include <folly/MapUtil.h>

namespace diamond::engine {
FloatVec2 DEEditorDataExtractCanvasContainerSize(
    const Unstructured::Map& editorData) {
  const Unstructured canvasEditorData =
      folly::get_default(editorData, "canvasEditorData", Unstructured::empty());
  const Unstructured resizable = folly::get_default(
      canvasEditorData.asMap(), "resizable", Unstructured::empty());
  const Unstructured containerWidth =
      folly::get_default(resizable.asMap(), "width", Unstructured::empty());
  const Unstructured containerHeight =
      folly::get_default(resizable.asMap(), "height", Unstructured::empty());
  return FloatVec2{containerWidth.asFloat(), containerHeight.asFloat()};
}
} // namespace diamond::engine
