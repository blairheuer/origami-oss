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

#include "bluetooth_patches.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/enum_schema_helpers.h>

namespace diamond::engine {

static Unstructured servicesToUnstructured(
    const std::vector<diamond::engine::BTService>& services) {
  Unstructured::Array array;
  array.reserve(services.size());
  std::vector<diamond::engine::BTCharacteristic> characteristics;
  for (const auto& service : services) {
    Unstructured s = Unstructured::Map{
        {"identifier", service.identifier},
    };
    array.push_back(std::move(s));
  }
  return array;
}

static Unstructured peripheralsToUnstructured(
    const std::vector<diamond::engine::BTPeripheral>& peripherals) {
  Unstructured::Array array;
  array.reserve(peripherals.size());
  for (const auto& peripheral : peripherals) {
    Unstructured p = Unstructured::Map{
        {"identifier", peripheral.identifier},
        {"name", peripheral.name},
        {"rssi", peripheral.rssi},
        {"isConnected", Unstructured(peripheral.isConnected)},
        {"isConnectable", Unstructured(peripheral.isConnectable)},
        {"txPower", peripheral.txPower},
        {"services", servicesToUnstructured(peripheral.services)},
    };
    array.push_back(std::move(p));
  }
  return array;
}

static std::vector<std::string> BTStatusNames(void) {
  static std::once_flag t;
  static std::vector<std::string> names;
  std::call_once(t, [&]() {
    const auto& methods = EnumValuesBTServiceStatus();
    for (const auto method : methods) {
      names.emplace_back(EnumNameBTServiceStatus(method));
    }
  });
  return names;
}

#pragma mark - Manager Patch
#pragma region Manager Patch

void BTManagerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // Do not process unless is the primary evaluator.
  if (!ctx.isPrimaryEvaluator()) {
    return;
  }

  // This patch is not allowed to be looped.
  const LoopIndex loopIndex = 0;
  const Loop& inputLoopScan = ctx.readLoop(Ports::SCAN);
  const bool scan = valueAtLoopIndex(inputLoopScan, loopIndex);
  ctx.setScanBTPeripherals(scan);
  const auto& info = ctx.bluetoothInfo();

  ctx.writeLoop(Ports::SCANNING, {info.isScanning && scan});
  ctx.writeLoop(Ports::STATUS, {to_underlying(info.status)});
  ctx.writeLoop(Ports::DEVICES, {peripheralsToUnstructured(info.peripherals)});

  // If scanning we need to keep updating, but probably we need a better
  // mechanism because we can (rarely) get an update on the bt status outside
  // the scanning.
  if (scan) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch BTManagerPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::BLUETOOTH_MANAGER,
      .name = "Bluetooth Manager",
      .prototype = "builtin.bluetooth.manager",
      .inputs =
          {
              Port{
                  .name = "Scan",
                  .tag = Ports::SCAN,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
                  .loopBehavior = PortLoopBehavior::InputPassthrough,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Scanning",
                  .tag = Ports::SCANNING,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Status",
                  .tag = Ports::STATUS,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = 0,
                  .editorData = PortEditorData{.enumOptions = BTStatusNames()},
              },
              Port{
                  .name = "Devices",
                  .tag = Ports::DEVICES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured::empty(),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

#pragma endregion

#pragma mark - Device Patch
#pragma region Device Patch

namespace {
struct BTDevicePatchState : PatchState {
  /// Whether we are connected.
  bool inputConnectOn = false;

  /// Whether this is the first evalation of this patch.
  bool isFirstEvaluation = true;
};
} // namespace

std::unique_ptr<PatchState> BTDevicePatch::initialState() const {
  return std::make_unique<BTDevicePatchState>();
}

bool BTDevicePatch::providesDataChannelConnection(void) const {
  return true;
}

void BTDevicePatch::evaluate(IPatchEvaluationContext& ctx) const {
  // Do not process unless is the primary evaluator.
  if (!ctx.isPrimaryEvaluator()) {
    return;
  }

  // This patch is not allowed to be looped. This will always just read the
  // information in the zeroth loop. This is because we do not want to create
  // loop of connections as we do not want to loop receive patches so that their
  // output can be sanely looped.
  const LoopIndex loopIndex = 0;
  auto* const state =
      static_cast<BTDevicePatchState*>(ctx.stateAtLoopIndex(loopIndex));

  // The connection id is just the PatchIndexPath for this.
  auto connectionID = ctx.patchIndexPathAtLoopIndex(loopIndex);

  // Observed connection cannot change because it identifies this patch,
  // so set it only on the first evaluation and also set on output.
  if (state->isFirstEvaluation) {
    ctx.setObservedConnection(connectionID, loopIndex);
    ctx.writeLoop(Ports::CONNECTION, {connectionID});
    state->isFirstEvaluation = false;
  }

  // This logic and reasoning is described in web_socket_patches.cpp
  if (ctx.isFirstFrame()) {
    ctx.scheduleOnRunLoopNextFrame();
  } else if (
      ctx.isDirtyAtLoopIndex(Ports::CONNECT, loopIndex) ||
      ctx.frameNumber() == 2) {
    const Loop& inputLoopConnect = ctx.readLoop(Ports::CONNECT);
    const bool connect = valueAtLoopIndex(inputLoopConnect, loopIndex);

    // Read state so we can know to only fire if the input value and the last
    // known state are different. We have to do this because the input could be
    // looped, so it could be seen as changed when the value for this loop index
    // has not changed and then we try to connect/disconnect again.
    if (connect != state->inputConnectOn) {
      // Update state so that we will know what we have set this to.
      state->inputConnectOn = connect;

      std::string deviceUUID;
      Unstructured channelSpecificInfo = Unstructured::emptyMap();
      if (connect) {
        // Grab the url
        const Loop& inputLoopDeviceUUID = ctx.readLoop(Ports::DEVICE);
        deviceUUID = static_cast<std::string>(
            valueAtLoopIndex(inputLoopDeviceUUID, loopIndex));
      }

      // Send request to connect or disconnect.
      ctx.addDataChannelRequest({
          .context =
              {
                  .connectionID = connectionID,
                  .event = DataChannelEvent::CONNECTION,
              },
          .connection =
              DataChannelConnectionRequest{
                  .service = DataChannelService::BLUETOOTH,
                  .address = deviceUUID,
                  .action = connect ? DataChannelConnectionAction::CONNECT
                                    : DataChannelConnectionAction::DISCONNECT,
              },
      });
    }
  }

  const auto responses =
      ctx.dataChannelResponses(connectionID, DataChannelEvent::CONNECTION);
  auto info = connectionResponseInfo(responses);
  // If we saw a change in connected value, then update it.
  if (info.connected.has_value()) {
    ctx.writeLoop(Ports::CONNECTED, {*info.connected});
  }
  // If we saw a change in error value, then update it.
  if (info.error.has_value()) {
    ctx.writeLoop(Ports::ERROR, {std::move(*info.error)});
  }
}

Patch BTDevicePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::BLUETOOTH_DEVICE,
      .name = "Bluetooth Device",
      .prototype = "builtin.bluetooth.device",
      .inputs =
          {
              Port{
                  .name = "Connect",
                  .tag = Ports::CONNECT,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
                  .loopBehavior = PortLoopBehavior::InputPassthrough,
              },
              Port{
                  .name = "Device UUID",
                  .tag = Ports::DEVICE,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
                  .loopBehavior = PortLoopBehavior::InputPassthrough,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Connection",
                  .tag = Ports::CONNECTION,
                  .typeInfo =
                      {Type::PATCH_INDEX_PATH,
                       SubtypePatchIndexPath::Connection},
                  .defaultValue = emptyPatchIndexPath(),
              },
              Port{
                  .name = "Connected",
                  .tag = Ports::CONNECTED,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Error",
                  .tag = Ports::ERROR,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

const folly::F14FastSet<PatchObservedEvent>& BTDevicePatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::DataChannelResponses,
  };
  return observedEvents;
}

#pragma endregion

#pragma mark - Receive Patch
#pragma region Receive Patch

std::unique_ptr<PatchState> BTReceivePatch::initialState() const {
  return std::make_unique<BTReceivePatchState>();
}

const folly::F14FastSet<PatchObservedEvent>& BTReceivePatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::DataChannelResponses,
  };
  return observedEvents;
}

#pragma endregion

} // namespace diamond::engine
