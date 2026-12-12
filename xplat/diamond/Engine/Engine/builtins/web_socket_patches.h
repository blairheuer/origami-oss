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

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/type_classes.h>
#include "prototype.h"

namespace diamond::engine {

#pragma mark - Connect

class WebSocketConnectPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    // Inputs
    Connect = 101,
    URL = 102,
    Headers = 103,
    // Outputs
    Connection = 201,
    Error = 202,
    Connected = 203,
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

#pragma mark - Send

class WebSocketSendPatch final
    : public PatchMultiPrototype<WebSocketSendPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_websocket);

  enum Ports : PortTag {
    // Inputs
    Connection = 101,
    Send = 102,
    Message = 103,
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    return Patch{
        .builtin = Builtin::WEBSOCKET_SEND,
        .name = "WebSocket Send",
        .inputs =
            {
                Port{
                    .name = "Connection",
                    .tag = Ports::Connection,
                    .typeInfo =
                        {Type::PATCH_INDEX_PATH,
                         SubtypePatchIndexPath::Connection},
                    .defaultValue = emptyPatchIndexPath(),
                    .loopBehavior = PortLoopBehavior::InputPassthrough,
                },
                Port{
                    .name = "Send",
                    .tag = Ports::Send,
                    .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                    .defaultValue = false,
                },
                Port{
                    .name = "Message",
                    .tag = Ports::Message,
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
                        .isDefaultVariant = (T == Type::UNSTRUCTURED),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    // Do not process on preview evaluators.
    if (ctx.isPreviewEvaluator()) {
      return;
    }

    // We always just grab the zeroth connection because we do not support
    // looping the connection to match the connect and receive patches. We will
    // still read the other inputs looped and send those to this one connection.
    const Loop& inputLoopConnection = ctx.readLoop(Ports::Connection);
    const PatchIndexPath connectionID =
        valueAtLoopIndex(inputLoopConnection, 0);
    if (connectionID.empty()) {
      // No connection to send to and currently no error output, so we
      // just have to ignore this attempt to send.
      return;
    }

    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopSend = ctx.readLoop(Ports::Send);
    const Loop& inputLoopMessage = ctx.readLoop(Ports::Message);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      if (valueAtLoopIndex(inputLoopSend, loopIndex) &&
          ctx.isDirtyAtLoopIndex(Ports::Send, loopIndex)) {
        // Get the content to send.
        DataChannelContent content;
        if (T == Type::STRING) {
          content.type = DataChannelContentType::TEXT;
          content.text = static_cast<std::string>(
              valueAtLoopIndex(inputLoopMessage, loopIndex));
        } else if (T == Type::UNSTRUCTURED) {
          content.type = DataChannelContentType::JSON;
          content.json = static_cast<Unstructured>(
              valueAtLoopIndex(inputLoopMessage, loopIndex));
        } else if (T == Type::RAW_DATA) {
          content.type = DataChannelContentType::RAW_DATA;
          content.rawData = static_cast<RawData>(
              valueAtLoopIndex(inputLoopMessage, loopIndex));
        } else {
          DEReportCStringMustFix(
              "Unsupported WebSocket Send patch content type.");
          continue;
        }

        // Add the send request.
        ctx.addDataChannelRequest({
            .context =
                {
                    .connectionID = connectionID,
                    .event = DataChannelEvent::SEND,
                },
            .send =
                {
                    .content = std::move(content),
                },
        });
      }
    }
  }
};

#pragma mark - Receive

class WebSocketReceivePatch final
    : public PatchMultiPrototype<WebSocketReceivePatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_websocket);

  enum Ports : PortTag {
    // Inputs
    Connection = 101,
    // Outputs
    Message = 201,
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    return Patch{
        .builtin = Builtin::WEBSOCKET_RECEIVE,
        .name = "WebSocket Receive",
        .inputs =
            {
                Port{
                    .name = "Connection",
                    .tag = Ports::Connection,
                    .typeInfo =
                        {Type::PATCH_INDEX_PATH,
                         SubtypePatchIndexPath::Connection},
                    .defaultValue = emptyPatchIndexPath(),
                    .loopBehavior = PortLoopBehavior::InputPassthrough,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Message",
                    .tag = Ports::Message,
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
                        .isDefaultVariant = (T == Type::UNSTRUCTURED),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    // Do not process on preview evaluators.
    if (ctx.isPreviewEvaluator()) {
      return;
    }

    // This patch is not allowed to be looped. This will always just read the
    // information in the zeroth loop. This is because we can output a loop for
    // the connection, so if we have multiple connections, we would have to have
    // a loop of loop or concatenate loops and then things get confusing for
    // users.
    const LoopIndex loopIndex = 0;

    // Get the connection to receive from.
    const Loop& inputLoopConnection = ctx.readLoop(Ports::Connection);
    const PatchIndexPath connectionID =
        valueAtLoopIndex(inputLoopConnection, loopIndex);

    // Update based on whether the connection changed.
    if (ctx.isDirtyAtLoopIndex(Ports::Connection, loopIndex)) {
      if (connectionID.empty()) {
        ctx.clearObservedConnection(loopIndex);
        // Also make sure to clear the output of any messages.
        ctx.writeLoop(Ports::Message, {Value::defaultValue(T)});
      } else {
        ctx.setObservedConnection(connectionID, loopIndex);
      }
    }

    // No connection, nothing to receive.
    if (connectionID.empty()) {
      return;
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
      switch (response.receive.content.type) {
        case DataChannelContentType::UNKNOWN:
          // Ignore messages with an unknown type.
          break;
        case DataChannelContentType::TEXT:
          // Add messages that match this type.
          if (T == Type::STRING) {
            outputMessageLoop.emplace_back(response.receive.content.text);
          }
          break;
        case DataChannelContentType::JSON:
          // Add messages that match this type.
          if (T == Type::UNSTRUCTURED) {
            outputMessageLoop.emplace_back(response.receive.content.json);
          }
          break;
        case DataChannelContentType::RAW_DATA:
          // Add messages that match this type.
          if (T == Type::RAW_DATA) {
            outputMessageLoop.emplace_back(
                Value(response.receive.content.rawData));
          }
      }
    }

    // If we had any messages, then replace the existing messages.
    if (!outputMessageLoop.empty()) {
      // Because a WebSocket could send the same message twice, we want to force
      // mark these as dirty, so that it will be seen as dirty if passed to a
      // Pulse On Change patch.
      const auto frameNumber = ctx.frameNumber();
      for (auto& outputMessageValue : outputMessageLoop) {
        outputMessageValue.setForcedDirtyOnFrameNumber(frameNumber);
      }

      ctx.writeLoop(Ports::Message, std::move(outputMessageLoop));
    }
  }

 private:
  /// Override to specify data channel response observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
