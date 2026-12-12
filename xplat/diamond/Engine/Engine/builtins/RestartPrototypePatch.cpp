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

#include "RestartPrototypePatch.h"

#include <diamond/foundation/editor_data.h>

namespace diamond::engine {
void RestartPrototypePatch::evaluate(IPatchEvaluationContext& ctx) const {
  // If you pulse this in the editor, it will go back to the first frame
  // and still be on and will be seen as rising. So do nothing on the
  // first frame for this, since that should never make sense.
  if (ctx.isFirstFrame()) {
    return;
  }

  // Since this will restart things, we don't care about dirty state, just
  // if any value in the restart loop is true, then restart.
  const Loop& inputLoopRestart = ctx.readLoop(Ports::RESTART);
  for (const bool restart : inputLoopRestart) {
    if (restart) {
      ctx.requestReset();
      break;
    }
  }
}

Patch RestartPrototypePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::RESTART_PROTOTYPE,
      .name = "Restart Prototype",
      .prototype = "builtin.restart.prototype",
      .inputs =
          {
              Port{
                  .name = "Restart",
                  .tag = Ports::RESTART,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs = {},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Restart", "Reset", "Reboot"},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};
} // namespace diamond::engine
