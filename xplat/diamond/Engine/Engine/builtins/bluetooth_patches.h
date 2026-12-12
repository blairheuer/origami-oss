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

#include <diamond/foundation/Bluetooth_generated.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/type_classes.h>

#include "../util/DataChannelUtils.h"
#include "PatchState.h"
#include "prototype.h"

namespace diamond::engine {

#pragma mark - Manager Patch
#pragma region Manager Patch

class BTManagerPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    // Inputs
    SCAN = 101,
    // Outputs
    SCANNING = 201,
    STATUS = 202,
    DEVICES = 203,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma endregion

#pragma mark - Device Patch
#pragma region Device Patch

class BTDevicePatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    // Inputs
    CONNECT = 101,
    DEVICE = 102,
    // Outputs
    CONNECTION = 201,
    ERROR = 202,
    CONNECTED = 203,
  };

  PATCH_PROTOTYPE_USES_STATE

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
  [[nodiscard]] bool providesDataChannelConnection(void) const override;

 private:
  /// Override to specify data channel response observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

#pragma endregion

#pragma mark - Send Patch
#pragma region Send Patch

class BTSendPatch final : public PatchMultiPrototype<BTSendPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_bluetooth);

  enum Ports : PortTag {
    // Inputs
    CONNECTION = 101,
    CHARACTERISTIC = 102,
    SEND = 103,
    MESSAGE = 104,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    // Do not process unless is the primary evaluator.
    if (!ctx.isPrimaryEvaluator()) {
      return;
    }

    // We always just grab the zeroth connection because we do not support
    // looping the connection to match the connect and receive patches. We
    // will still read the other inputs looped and send those to this one
    // connection.
    const Loop& inputLoopConnection = ctx.readLoop(Ports::CONNECTION);
    const PatchIndexPath connectionID =
        valueAtLoopIndex(inputLoopConnection, 0);
    if (connectionID.empty()) {
      // No connection to send to and currently no error output, so we
      // just have to ignore this attempt to send.
      return;
    }

    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopSend = ctx.readLoop(Ports::SEND);
    const Loop& inputLoopCharacteristic = ctx.readLoop(Ports::CHARACTERISTIC);
    const Loop& inputLoopMessage = ctx.readLoop(Ports::MESSAGE);

    const std::string kCharacteristicUUIDKey =
        EnumNameBTMapKeys(BTMapKeys::kCharacteristicUUID);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      if (valueAtLoopIndex(inputLoopSend, loopIndex) &&
          ctx.isDirtyAtLoopIndex(Ports::SEND, loopIndex)) {
        // We always send/receive RawData.
        // so the type conversion is done here:
        DataChannelContent content;
        content.type = DataChannelContentType::RAW_DATA;
        if (T == Type::STRING) {
          std::unique_ptr<folly::IOBuf> buf = folly::IOBuf::copyBuffer(
              static_cast<std::string>(
                  valueAtLoopIndex(inputLoopMessage, loopIndex)));
          content.rawData = RawData(std::move(buf));
        } else if (T == Type::RAW_DATA) {
          content.rawData = static_cast<RawData>(
              valueAtLoopIndex(inputLoopMessage, loopIndex));
        } else {
          DEReportCStringMustFix(
              "Unsupported Bluetooth Send patch content type.");
          continue;
        }

        // Add the send request.
        ctx.addDataChannelRequest({
            .context =
                {
                    .connectionID = connectionID,
                    .event = DataChannelEvent::SEND,
                },
            .channelSpecificInfo =
                Unstructured::Map{
                    {kCharacteristicUUIDKey,
                     static_cast<std::string>(
                         valueAtLoopIndex(inputLoopCharacteristic, loopIndex))},
                },
            .send =
                {
                    .content = std::move(content),
                },
        });
      }
    }
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    return Patch{
        .builtin = Builtin::BLUETOOTH_SEND,
        .name = "Bluetooth Send",
        .inputs =
            {
                Port{
                    .name = "Connection",
                    .tag = Ports::CONNECTION,
                    .typeInfo =
                        {Type::PATCH_INDEX_PATH,
                         SubtypePatchIndexPath::Connection},
                    .defaultValue = emptyPatchIndexPath(),
                    .loopBehavior = PortLoopBehavior::InputPassthrough,
                },
                Port{
                    .name = "Characteristic",
                    .tag = Ports::CHARACTERISTIC,
                    .typeInfo = Type::STRING,
                    .defaultValue = "",
                },
                Port{
                    .name = "Send",
                    .tag = Ports::SEND,
                    .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                    .defaultValue = false,
                },
                Port{
                    .name = "Message",
                    .tag = Ports::MESSAGE,
                    .typeInfo = {T, S},
                    .defaultValue = Value::defaultValue(T),
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
            },
        .outputs = {},
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryData,
                        .isDefaultVariant = (T == Type::STRING),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }
};

#pragma endregion

#pragma mark - Receive Patch
#pragma region Receive Patch

namespace {
struct BTReceivePatchState : PatchState {
  bool isDeviceConnected = false;
};
} // namespace

class BTReceivePatch final : public PatchMultiPrototype<BTReceivePatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_bluetooth);

  enum Ports : PortTag {
    // Inputs
    CONNECTION = 101,
    CHARACTERISTIC = 102,
    // Outputs
    MESSAGE = 201,
  };

  PATCH_PROTOTYPE_USES_STATE

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    // Do not process unless is the primary evaluator.
    if (!ctx.isPrimaryEvaluator()) {
      return;
    }

    // This patch is not allowed to be looped. This will always just read the
    // information in the zeroth loop. This is because we can output a loop
    // for the connection, so if we have multiple connections, we would have
    // to have a loop of loop or concatenate loops and then things get
    // confusing for users.
    const LoopIndex loopIndex = 0;

    // Get the connection to receive from.
    const Loop& inputLoopConnection = ctx.readLoop(Ports::CONNECTION);
    const Loop& inputLoopCharacteristic = ctx.readLoop(Ports::CHARACTERISTIC);
    const PatchIndexPath connectionID =
        valueAtLoopIndex(inputLoopConnection, loopIndex);

    // Update based on whether the connection changed.
    if (ctx.isDirtyAtLoopIndex(Ports::CONNECTION, loopIndex)) {
      if (connectionID.empty()) {
        ctx.clearObservedConnection(loopIndex);
        // Also make sure to clear the output of any messages.
        ctx.writeLoop(Ports::MESSAGE, {Value::defaultValue(T)});
      } else {
        ctx.setObservedConnection(connectionID, loopIndex);
      }
    }

    // No connection, nothing to receive.
    if (connectionID.empty()) {
      return;
    }

    const std::string kCharacteristicUUIDKey =
        EnumNameBTMapKeys(BTMapKeys::kCharacteristicUUID);

    const std::string characteristic = static_cast<std::string>(
        valueAtLoopIndex(inputLoopCharacteristic, loopIndex));

    const auto connResponses =
        ctx.dataChannelResponses(connectionID, DataChannelEvent::CONNECTION);
    const auto info = connectionResponseInfo(connResponses);

    auto* const state =
        static_cast<BTReceivePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    // Check if the bluetooth device patch has just connected
    bool hasJustConnected = false;
    if (info.connected.has_value()) {
      // If prev state was not connected and now we are moving to connected then
      // "has just connected" should trigger a subscribe request.
      hasJustConnected = (!state->isDeviceConnected && *info.connected);
      state->isDeviceConnected = *info.connected;
    }

    if (!characteristic.empty() && state->isDeviceConnected &&
        (ctx.isDirtyAtLoopIndex(Ports::CHARACTERISTIC, loopIndex) ||
         ctx.isDirtyAtLoopIndex(Ports::CONNECTION, loopIndex) ||
         hasJustConnected)) {
      // Add the subscribe request.
      ctx.addDataChannelRequest({
          .context =
              {
                  .connectionID = connectionID,
                  .event = DataChannelEvent::SUBSCRIBE,
              },
          .channelSpecificInfo =
              Unstructured::Map{
                  {kCharacteristicUUIDKey,
                   static_cast<std::string>(
                       valueAtLoopIndex(inputLoopCharacteristic, loopIndex))},
              },
      });
    }

    // Get responses and make sure we have any. If none, we can return as we
    // leave any previous responses as the output until we get new ones.
    const auto responses =
        ctx.dataChannelResponses(connectionID, DataChannelEvent::RECEIVE);
    if (responses.empty()) {
      return;
    }

    // Pull messages that match our type out of responses.
    Loop outputMessageLoop = {};
    for (const auto& response : responses) {
      // This response is missing its characteristic, ignore.
      const auto& jsonMap = response.channelSpecificInfo.asMap();
      if (!jsonMap.contains(kCharacteristicUUIDKey)) {
        continue;
      }

      auto characteristicUUID = jsonMap.at(kCharacteristicUUIDKey).asString();

      // If the characteristic doesn't match, skip
      if (characteristicUUID != characteristic) {
        continue;
      }

      // All data always comes as Raw Data, and here we make the conversion
      // (if needed)
      if (T == Type::STRING) {
        outputMessageLoop.emplace_back(
            response.receive.content.rawData.toString());
      } else if (T == Type::RAW_DATA) {
        outputMessageLoop.emplace_back(response.receive.content.rawData);
      } else {
        DEReportCStringMustFix(
            "Unsupported Bluetooth Receive patch content type.");
        continue;
      }
    }

    // If we had any messages, then replace the existing messages.
    if (!outputMessageLoop.empty()) {
      // Because a Bluetooth device could send the same message twice, we want
      // to force mark these as dirty, so that it will be seen as dirty if
      // passed to a Pulse On Change patch.
      const auto frameNumber = ctx.frameNumber();
      for (auto& outputMessageValue : outputMessageLoop) {
        outputMessageValue.setForcedDirtyOnFrameNumber(frameNumber);
      }
      ctx.writeLoop(Ports::MESSAGE, std::move(outputMessageLoop));
    }
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    return Patch{
        .builtin = Builtin::BLUETOOTH_RECEIVE,
        .name = "Bluetooth Receive",
        .inputs =
            {
                Port{
                    .name = "Connection",
                    .tag = Ports::CONNECTION,
                    .typeInfo =
                        {Type::PATCH_INDEX_PATH,
                         SubtypePatchIndexPath::Connection},
                    .defaultValue = emptyPatchIndexPath(),
                    .loopBehavior = PortLoopBehavior::InputPassthrough,
                },
                Port{
                    .name = "Characteristic",
                    .tag = Ports::CHARACTERISTIC,
                    .typeInfo = Type::STRING,
                    .defaultValue = "",
                },
            },
        .outputs =
            {
                Port{
                    .name = "Message",
                    .tag = Ports::MESSAGE,
                    .typeInfo = {T, S},
                    .defaultValue = Value::defaultValue(T),
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryData,
                        .isDefaultVariant = (T == Type::STRING),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }

 private:
  /// Override to specify data channel response observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

#pragma endregion

} // namespace diamond::engine
