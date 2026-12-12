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

#include "OptionSwitchPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/builtins.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include "../util/shortcutkey_utils.h"

namespace diamond::engine {
using namespace shortcut;

void OptionSwitchPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const size_t inputCount = ctx.inputCount();

  Loop outputLoop = ctx.copyOutputLoop(Ports::Option, inputLoopCount);

  // Look for any input that is pulsed and set the output to be that input's
  // index. If nothing is pulsed, then we won't update the output from whatever
  // it was.
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    for (size_t idx = 0; idx < inputCount; idx++) {
      if (valueAtLoopIndex(ctx.readLoopInputAtIndex(idx), loopIndex) &&
          ctx.isDirtyAtInputIndexLoopIndex(idx, loopIndex)) {
        outputLoop[loopIndex] = static_cast<Integer>(idx);
        break;
      }
    }
  }

  ctx.writeLoop(Ports::Option, std::move(outputLoop));
}

Patch OptionSwitchPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::OPTION_SWITCH,
      .name = "Option Switch",
      .prototype = "builtin.indexSwitch",
      .inputs =
          {
              Port{
                  .name = "Set to 0",
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
              Port{
                  .name = "Set to 1",
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
              Port{
                  .name = "Set to 2",
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
          },
      .outputs = {Port{
          .name = "Option",
          .tag = Ports::Option,
          .typeInfo = {Type::INTEGER},
      }},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Index Switch"},
                      .hotkeys = {OptionSwitchShortcut},
                      .category = kEditorDataLibraryInfoCategoryStates,
                  },
              .variableInputCount = {2, kVariablePortCountMaxDefault},
          },
  };
};
} // namespace diamond::engine
