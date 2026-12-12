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

#include "DeviceButtonPatch.h"

#include <diamond/foundation/client_buttons.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void DeviceButtonPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const ClientButtons& buttons = ctx.clientButtons();

  ctx.writeLoop(Ports::Back, Loop{buttons.hardwareBackButton});
}

Patch DeviceButtonPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DEVICE_BUTTON,
      .name = "Device Buttons",
      .prototype = "builtin.deviceButton",
      .outputs =
          {
              Port{
                  .name = "Back",
                  .tag = Ports::Back,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
}
} // namespace diamond::engine
