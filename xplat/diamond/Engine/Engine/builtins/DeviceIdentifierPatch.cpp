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

#include "DeviceIdentifierPatch.h"

#include <EngineConfig/EvalDeviceInfo.h>
#include <EngineConfig/IPatchEvaluationContextEngineConfig.h>
#include <diamond/foundation/device_info_generated.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
const folly::F14FastSet<PatchObservedEvent>&
DeviceIdentifierPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ConfigDeviceInfo,
  };
  return observedEvents;
}

void DeviceIdentifierPatch::evaluate(IPatchEvaluationContext& ctx) const {
  std::string deviceIdentifier;
  if (const auto& deviceInfo = ctx.config()->deviceInfo()) {
    deviceIdentifier = deviceInfo->deviceIdentifier();
  }

  ctx.writeLoop(Ports::DeviceIdentifier, Loop{std::move(deviceIdentifier)});
}

Patch DeviceIdentifierPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DEVICE_IDENTIFIER,
      .name = "Device Identifier",
      .prototype = "builtin.deviceIdentifier",
      .outputs =
          {
              Port{
                  .name = "",
                  .tag = Ports::DeviceIdentifier,
                  .typeInfo = {Type::STRING},
                  .editorData =
                      PortEditorData{
                          .hiddenName = true,
                      },
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagHidden,
                          },
                      .category = kEditorDataLibraryInfoCategoryDevice,
                      .availableInComponentsOnly = true,
                  },
          },
  };
};
} // namespace diamond::engine
