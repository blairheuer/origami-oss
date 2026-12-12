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

#include "MouseCursorPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/mouse_cursor_generated.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
// Make rearranging UI items independent from the schema enum ordering
const Value _arrowCursorIndex = 2;

static const std::map<Integer, MouseCursorType>& MouseCursors(void) {
  assert(MouseCursorType::MAX == MouseCursorType::CONTEXTUAL_MENU);
  static std::map<Integer, MouseCursorType> map = {
      {0, MouseCursorType::NONE},
      {1, MouseCursorType::CUSTOM},
      {2, MouseCursorType::ARROW},
      {3, MouseCursorType::I_BEAM},
      {4, MouseCursorType::CROSSHAIR},
      {5, MouseCursorType::CLOSED_HAND},
      {6, MouseCursorType::OPEN_HAND},
      {7, MouseCursorType::POINTING_HAND},
      {8, MouseCursorType::RESIZE_LEFT},
      {9, MouseCursorType::RESIZE_RIGHT},
      {10, MouseCursorType::RESIZE_HORIZONTAL},
      {11, MouseCursorType::RESIZE_UP},
      {12, MouseCursorType::RESIZE_DOWN},
      {13, MouseCursorType::RESIZE_VERTICAL},
      {14, MouseCursorType::DISAPPEARING_ITEM},
      {15, MouseCursorType::I_BEAM_VERTICAL},
      {16, MouseCursorType::NOT_ALLOWED},
      {17, MouseCursorType::DRAG_LINK},
      {18, MouseCursorType::DRAG_COPY},
      {19, MouseCursorType::CONTEXTUAL_MENU},
  };
  return map;
}

static std::vector<std::string> MouseCursorStrings() {
  return {
      "None",
      "Custom",
      "Arrow",
      "I-Beam",
      "Crosshair",
      "Closed hand",
      "Open hand",
      "Pointing hand",
      "Resize left",
      "Resize right",
      "Resize left and right",
      "Resize up",
      "Resize down",
      "Resize up and down",
      "Disappearing item",
      "I-Beam vertical",
      "Not allowed",
      "Drag link",
      "Drag copy",
      "Contextual menu",
  };
}

void MouseCursorPatch::evaluate(IPatchEvaluationContext& ctx) const {
#if !TARGET_OS_OSX
  return;
#endif

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopCursor = ctx.readLoop(Ports::CURSOR);
  const Loop& inputLoopImage = ctx.readLoop(Ports::IMAGE);
  const Loop& inputLoopSet = ctx.readLoop(Ports::SET);
  const Loop& inputLoopSize = ctx.readLoop(Ports::SIZE);

  // Note: If this is looped, the last loop index to set the mouse cursor will
  // overwrite previous ones and be the one that is used.
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    if (valueAtLoopIndex(inputLoopSet, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::SET, loopIndex)) {
      auto it =
          MouseCursors().find(valueAtLoopIndex(inputLoopCursor, loopIndex));
      if (it != MouseCursors().end()) {
        ctx.setMouseCursorInfo((MouseCursorInfo){
            .cursor = it->second,
            .customImage = valueAtLoopIndex(inputLoopImage, loopIndex),
            .customSize = valueAtLoopIndex(inputLoopSize, loopIndex),
        });
      }
    }
  }
}

Patch MouseCursorPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MOUSE_CURSOR,
      .name = "Mouse Cursor",
      .prototype = "builtin.mouseCursor",
      .inputs =
          {Port{
               .name = "Cursor",
               .tag = Ports::CURSOR,
               .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
               .defaultValue = _arrowCursorIndex,
               .editorData =
                   PortEditorData{
                       .enumOptions = MouseCursorStrings(),
                   },
           },
           Port{
               .name = "Image",
               .tag = Ports::IMAGE,
               .typeInfo = TypeInfo{Type::IMAGE},
           },
           Port{
               .name = "Set",
               .tag = Ports::SET,
               .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
               .defaultValue = false,
           },
           Port{
               .name = "Size",
               .tag = Ports::SIZE,
               .typeInfo = TypeInfo{Type::VEC2, SubtypeFloat::Size},
               .defaultValue = FloatVec2{16.0, 16.0},
           }},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                      .deviceType = kEditorDataLibraryInfoDeviceTypeDesktop,
                  },
          },
  };
};
} // namespace diamond::engine
