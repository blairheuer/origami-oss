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

#include "web_socket_patches.h"

#include <diamond/foundation/LoopUtils.h>

#include "../util/DataChannelUtils.h"
#include "PatchState.h"

namespace diamond::engine {

#pragma mark - Connect

namespace {
struct WebSocketConnectPatchState : PatchState {
  /// Whether we are connected.
  bool inputConnectOn = false;

  /// Whether this is the first evalation of this patch.
  bool isFirstEvaluation = true;
};
} // namespace

std::unique_ptr<PatchState> WebSocketConnectPatch::initialState() const {
  return std::make_unique<WebSocketConnectPatchState>();
}

bool WebSocketConnectPatch::providesDataChannelConnection(void) const {
  return true;
}

void WebSocketConnectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  // This patch is not allowed to be looped. This will always just read the
  // information in the zeroth loop. This is because we do not want to create
  // loop of connections as we do not want to loop receive patches so that their
  // output can be sanely looped.
  const LoopIndex loopIndex = 0;
  auto* const state =
      static_cast<WebSocketConnectPatchState*>(ctx.stateAtLoopIndex(loopIndex));

  // The connection id is just the PatchIndexPath for this.
  auto connectionID = ctx.patchIndexPathAtLoopIndex(loopIndex);

  // Observed connection cannot change because it identifies this patch,
  // so set it only on the first evaluation and also set on output.
  if (state->isFirstEvaluation) {
    ctx.setObservedConnection(connectionID, loopIndex);
    ctx.writeLoop(Ports::Connection, {connectionID});
    state->isFirstEvaluation = false;
  }

  // Hear me out. This logic is a bit crazy, but there is an issue where
  // requests sent back on the first frame get dropped when you restart
  // a prototype because those come back and then we restart things.
  //
  // We also want to avoid sending a disconnect when we first start.
  //
  // So to handle this, we totally ignore the first frame and only start
  // looking at things on the second frame. So then we make sure to also
  // look at this on the second frame and any subsequent frame with changes.
  // Then we only send the request if we are connecting or if we are not
  // connecting and it isn't the second frame.
  //
  // Once we figure out how to have the restart clear things out before
  // requests sent back are processed, then this can become a lot simpler.

  // Connect port changed, so connect or disconnect.
  if (ctx.isFirstFrame()) {
    ctx.scheduleOnRunLoopNextFrame();
  } else if (
      ctx.isDirtyAtLoopIndex(Ports::Connect, loopIndex) ||
      ctx.frameNumber() == 2) {
    const Loop& inputLoopConnect = ctx.readLoop(Ports::Connect);
    const bool connect = valueAtLoopIndex(inputLoopConnect, loopIndex);

    // Read state so we can know to only fire if the input value and the last
    // known state are different. We have to do this because the input could be
    // looped, so it could be seen as changed when the value for this loop index
    // has not changed and then we try to connect/disconnect again.
    if (connect != state->inputConnectOn) {
      // Update state so that we will know what we have set this to.
      state->inputConnectOn = connect;

      std::string address;
      Unstructured channelSpecificInfo = Unstructured::emptyMap();
      if (connect) {
        // Grab the url
        const Loop& inputLoopURL = ctx.readLoop(Ports::URL);
        address =
            static_cast<std::string>(valueAtLoopIndex(inputLoopURL, loopIndex));

        // Grab the headers and stick into the channelSpecificInfo.
        const Loop& inputLoopHeaders = ctx.readLoop(Ports::Headers);
        const auto configValue = valueAtLoopIndex(inputLoopHeaders, loopIndex);
        const auto configUnstructured = configValue.asUnstructuredRefOrCopy();
        channelSpecificInfo = configUnstructured.unstructured;
      }

      // Send request to connect or disconnect.
      ctx.addDataChannelRequest({
          .context =
              {
                  .connectionID = connectionID,
                  .event = DataChannelEvent::CONNECTION,
              },
          .channelSpecificInfo = std::move(channelSpecificInfo),
          .connection =
              DataChannelConnectionRequest{
                  .service = DataChannelService::WEBSOCKET,
                  .address = address,
                  .action = connect ? DataChannelConnectionAction::CONNECT
                                    : DataChannelConnectionAction::DISCONNECT,
              },
      });
    }
  }

  if (const auto responses =
          ctx.dataChannelResponses(connectionID, DataChannelEvent::CONNECTION);
      !responses.empty()) {
    auto info = connectionResponseInfo(responses);

    // If we saw a change in connected value, then update it.
    if (info.connected.has_value()) {
      ctx.writeLoop(Ports::Connected, {*info.connected});
    }
    // If we saw a change in error value, then update it.
    if (info.error.has_value()) {
      ctx.writeLoop(Ports::Error, {std::move(*info.error)});
    }
  }
}

Patch WebSocketConnectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::WEBSOCKET_CONNECT,
      .name = "WebSocket Connection",
      .prototype = "builtin.webSocket.connect",
      .inputs =
          {
              Port{
                  .name = "Connect",
                  .tag = Ports::Connect,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
                  .loopBehavior = PortLoopBehavior::InputPassthrough,
              },
              Port{
                  .name = "URL",
                  .tag = Ports::URL,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
                  .loopBehavior = PortLoopBehavior::InputPassthrough,
              },
              Port{
                  .name = "Headers",
                  .tag = Ports::Headers,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = {},
                  .loopBehavior = PortLoopBehavior::InputPassthrough,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Connection",
                  .tag = Ports::Connection,
                  .typeInfo =
                      {Type::PATCH_INDEX_PATH,
                       SubtypePatchIndexPath::Connection},
                  .defaultValue = emptyPatchIndexPath(),
              },
              Port{
                  .name = "Connected",
                  .tag = Ports::Connected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Error",
                  .tag = Ports::Error,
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

const folly::F14FastSet<PatchObservedEvent>&
WebSocketConnectPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::DataChannelResponses,
  };
  return observedEvents;
}

const folly::F14FastSet<PatchObservedEvent>&
WebSocketReceivePatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::DataChannelResponses,
  };
  return observedEvents;
}

} // namespace diamond::engine
