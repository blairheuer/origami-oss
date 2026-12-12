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

#include "DeviceInfoPatch.h"

#include <EngineConfig/EvalDeviceInfo.h>
#include <EngineConfig/IPatchEvaluationContextEngineConfig.h>
#include <diamond/foundation/device_info_generated.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
const folly::F14FastSet<PatchObservedEvent>& DeviceInfoPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ConfigDeviceInfo,
      PatchObservedEvent::ClientDeviceAppearance,
      PatchObservedEvent::ClientDeviceOrientation,
  };
  return observedEvents;
}

void DeviceInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  Float screenScale = 0;
  Float deviceCornerRadius = 0;
  FloatVec2 screenSize = FloatVec2Zero;
  FloatVec4 safeArea = FloatVec4Zero;
  bool mouseInput = false;
  std::string deviceName;
  DeviceOrientation defaultDeviceOrientation =
      DeviceOrientation::DevicePortrait;

  if (const auto& deviceInfo = ctx.config()->deviceInfo()) {
    screenScale = deviceInfo->screenScale();
    deviceCornerRadius = deviceInfo->deviceCornerRadius();
    if (!ctx.isPrimaryEvaluator() && deviceInfo->isResizableWindow()) {
      screenSize = deviceInfo->defaultInterfaceOrientationScreenSize();
    } else {
      screenSize = deviceInfo->screenSize();
    }
    mouseInput = deviceInfo->mouseInput();
    deviceName = deviceInfo->displayName();
    defaultDeviceOrientation = deviceInfo->defaultDeviceOrientation();
    safeArea = deviceInfo->safeArea();
  }

  Float defaultDeviceOrientationDegrees = 0; // Portrait or invalid
  switch (defaultDeviceOrientation) {
    case DeviceOrientation::DevicePortrait:
      defaultDeviceOrientationDegrees = 0;
      break;
    case DeviceOrientation::DeviceLandscapeRight:
      defaultDeviceOrientationDegrees = 90;
      break;
    case DeviceOrientation::DevicePortraitUpsideDown:
      defaultDeviceOrientationDegrees = 180;
      break;
    case DeviceOrientation::DeviceLandscapeLeft:
      defaultDeviceOrientationDegrees = 270;
      break;
  }

  DeviceOrientation deviceOrientation = ctx.deviceOrientation();
  if (deviceOrientation == DeviceOrientationInvalid) {
    deviceOrientation = defaultDeviceOrientation;
  }
  Float deviceOrientationDegrees = 0;
  switch (deviceOrientation) {
    case DeviceOrientation::DevicePortrait:
      deviceOrientationDegrees = 0;
      break;
    case DeviceOrientation::DeviceLandscapeRight:
      deviceOrientationDegrees = 90;
      break;
    case DeviceOrientation::DevicePortraitUpsideDown:
      deviceOrientationDegrees = 180;
      break;
    case DeviceOrientation::DeviceLandscapeLeft:
      deviceOrientationDegrees = 270;
      break;
  }
  deviceOrientationDegrees -= defaultDeviceOrientationDegrees;
  if (deviceOrientationDegrees < 0) {
    deviceOrientationDegrees += 360;
  }

  DeviceAppearance deviceAppearance = ctx.deviceAppearance();
  if (deviceAppearance == DeviceAppearance::Undefined) {
    deviceAppearance = DeviceAppearance::Light; // Set Light as the default.
  }

  ctx.writeLoop(Ports::ScreenScale, Loop{screenScale});
  ctx.writeLoop(Ports::Radius, Loop{deviceCornerRadius});
  ctx.writeLoop(Ports::ScreenSize, Loop{screenSize});
  ctx.writeLoop(Ports::SafeArea, Loop{safeArea});
  ctx.writeLoop(Ports::MouseInput, Loop{mouseInput});
  ctx.writeLoop(Ports::DeviceName, Loop{std::move(deviceName)});
  ctx.writeLoop(Ports::Orientation, Loop{deviceOrientationDegrees});
  ctx.writeLoop(
      Ports::Appearance, Loop{static_cast<Integer>(deviceAppearance)});
}

Patch DeviceInfoPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DEVICE_INFO,
      .name = "Device Info",
      .prototype = "builtin.deviceInfo",
      .outputs =
          {
              Port{
                  .name = "Screen Size",
                  .tag = Ports::ScreenSize,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
              },
              Port{
                  .name = "Screen Scale",
                  .tag = Ports::ScreenScale,
                  .typeInfo = {Type::FLOAT},
              },
              Port{
                  .name = "Orientation",
                  .tag = Ports::Orientation,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Rotation},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Uses a Mouse",
                  .tag = Ports::MouseInput,
                  .typeInfo = {Type::BOOLEAN},
              },
              Port{
                  .name = "Device",
                  .tag = Ports::DeviceName,
                  .typeInfo = {Type::STRING},
              },
              Port{
                  .name = "Appearance",
                  .tag = Ports::Appearance,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = static_cast<Integer>(DeviceAppearance::Light),
                  .editorData =
                      PortEditorData{.enumOptions = {"Light", "Dark"}},
              },
              Port{
                  .name = "Safe Area",
                  .tag = Ports::SafeArea,
                  .typeInfo = TypeInfo{Type::VEC4, SubtypeFloat::Edges},
              },
              Port{
                  .name = "Radius",
                  .tag = Ports::Radius,
                  .typeInfo = {Type::FLOAT},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
};
} // namespace diamond::engine
