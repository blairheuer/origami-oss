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

#include "SwitchPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include "../util/shortcutkey_utils.h"

namespace diamond::engine {
using namespace shortcut;

void SwitchPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopFlip = ctx.readLoop(Ports::FLIP);
  const Loop& inputLoopTurnOn = ctx.readLoop(Ports::TURN_ON);
  const Loop& inputLoopTurnOff = ctx.readLoop(Ports::TURN_OFF);

  Loop outputLoop = ctx.copyOutputLoop(Ports::OUTPUT, inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Only consider these on when it's a rising signal
    if (valueAtLoopIndex(inputLoopFlip, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::FLIP, loopIndex)) {
      // Set to opposite of current value
      outputLoop[loopIndex] = Value(!valueAtLoopIndex(outputLoop, loopIndex));
    } else if (
        valueAtLoopIndex(inputLoopTurnOn, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::TURN_ON, loopIndex)) {
      // Set to on
      outputLoop[loopIndex] = Value(true);
    } else if (
        valueAtLoopIndex(inputLoopTurnOff, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::TURN_OFF, loopIndex)) {
      // Set to off
      outputLoop[loopIndex] = Value(false);
    }
  }

  ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
}

Patch SwitchPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SWITCH,
      .name = "Switch",
      .prototype = "builtin.switch",
      .inputs =
          {
              Port{
                  .name = "Flip",
                  .tag = Ports::FLIP,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Turn On",
                  .tag = Ports::TURN_ON,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Turn Off",
                  .tag = Ports::TURN_OFF,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .name = "On / Off",
                  .tag = Ports::OUTPUT,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {SwitchShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryStates,
                  },
          },
  };
};
} // namespace diamond::engine
