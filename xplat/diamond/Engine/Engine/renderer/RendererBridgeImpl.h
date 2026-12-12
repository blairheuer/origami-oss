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

#include <list>
#include <memory>

#include <EngineAPI/renderer_bridge.h>
#include <EngineAPI/wire_renderer.h>
#include <EngineConfig/EngineConfig.h>
#include <diamond/foundation/RenderLayersDiff.h>
#include <diamond/utils/xlog.h>
#include <folly/SharedMutex.h>
#include <folly/container/F14Map.h>

// This is the bridge between the engine and the renderer. It's considered part
// of the engine

namespace diamond {
namespace engine { // should this move to renderer?
class IRendererBridgeEvaluator;
class IRendererBridgeEvalClientState;
class ResourceManager;

class RendererBridgeImpl final
    : public IRendererBridge,
      public std::enable_shared_from_this<RendererBridgeImpl> {
 public:
  RendererBridgeImpl(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      std::shared_ptr<ResourceManager> resourceManager,
      std::shared_ptr<IRendererBridgeEvalClientState> evalClientState,
      std::shared_ptr<EngineConfig> config);

  void addChannel(const ChannelPtr& channel);
  void removeChannel(const ChannelPtr& channel);

  uint64_t identifier();

 private:
  void onReceive(
      const ID clientID,
      const std::shared_ptr<const WireRendererRequest>& request);
  void onDisconnect(const ID clientID);

  void processRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const std::shared_ptr<const WireRendererRequest>& request,
      const ID clientID,
      const ChannelPtr& channel);

  void processGetLayersRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetLayersRequest& request,
      WireGetLayersResponse& response,
      const ChannelPtr& channel);
  void processGetSoundsRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetSoundsRequest& request,
      WireGetSoundsResponse& response);
  void processGetMediaCapturesRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetMediaCapturesRequest& request,
      WireGetMediaCapturesResponse& response);
  void processGetGPSSettingsRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetGPSSettingsRequest& request,
      WireGetGPSSettingsResponse& response);
  void processGetMotionDataInfoRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetMotionDataInfoRequest& request,
      WireGetMotionDataInfoResponse& response);
  void processGetMouseCursorRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetMouseCursorRequest& request,
      WireGetMouseCursorResponse& response);
  void processDataChannelRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetDataChannelInfoRequest& request,
      WireGetDataChannelInfoResponse& response);
  void processBluetoothRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetBluetoothInfoRequest& request,
      WireGetBluetoothInfoResponse& response);
  void processSpeechSynthesisRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetSpeechSynthesisInfoRequest& request,
      WireGetSpeechSynthesisInfoResponse& response);
  void processWorldTrackingRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetWorldTrackingInfoRequest& request,
      WireGetWorldTrackingInfoResponse& response);
  void processGetResourceRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetResourceRequest& request,
      WireGetResourceResponse& response);
  void processPutResourceRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WirePutResourceRequest& request,
      WirePutResourceResponse& response);
  void processStepRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireStepRequest& request,
      WireStepResponse& response);
  void processUpdateInputRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireRendererUpdateInputRequest& request,
      WireRendererSetTouchesResponse& response,
      const ID clientID);
  void processGetConfigRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetConfigRequest& request,
      WireGetConfigResponse& response);
  void processSetRenderDisabledArtboardsRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireSetRenderDisabledArtboardsRequest& request);
  void processObserveExecution(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireEvaluatorObserveExecutionRequest& request,
      WireEvaluatorObserveExecutionResponse& response);
  void processStopObservingExecution(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator);
  void processSnapshotExecution(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireEvaluatorSnapshotExecutionRequest& request,
      WireEvaluatorSnapshotExecutionResponse& response);
  void processGetOpenURLRequest(
      const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
      const WireGetOpenURLRequest& request,
      WireGetOpenURLResponse& response);

  // End of the list is the primary for updates
  mutable folly::SharedMutex channelsClientsMutex_;
  std::list<ID> clients_;
  folly::F14FastMap<ID, ChannelPtr> channels_;

  const std::weak_ptr<IRendererBridgeEvaluator> weakEvaluator_;
  const std::shared_ptr<ResourceManager> resourceManager_;
  std::shared_ptr<IRendererBridgeEvalClientState> evalClientState_;
  std::shared_ptr<EngineConfig> config_;
};
} // namespace engine

// Returns malloced memory by reference in outBuf that you must free
extern bool serialize(
    const engine::WireRendererRequest& request,
    size_t& outBytes,
    unsigned char*& outBuf);
extern bool serialize(
    const engine::WireRendererResponse& response,
    size_t& outBytes,
    unsigned char*& outBuf);

extern bool deserialize(
    engine::WireRendererRequest& outRequest,
    size_t inBytes,
    const unsigned char* inBuf);
extern bool deserialize(
    engine::WireRendererResponse& outResponse,
    size_t inBytes,
    const unsigned char* inBuf);
} // namespace diamond
