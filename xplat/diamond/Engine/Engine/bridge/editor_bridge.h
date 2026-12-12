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

#include <memory>

#include <EngineAPI/basic_message_channel.h>
#include <EngineAPI/message_channel.h>
#include <EngineConfig/EngineConfig.h>
#include "../composition/composition.h"
#include "../resource/ResourceManager.h"

namespace diamond::engine {
class Engine;
class ExecComposition;
class IEditorBridgeEvaluator;

class EditorBridge final {
 public:
  EditorBridge(
      const std::shared_ptr<Engine>& engine,
      std::shared_ptr<EngineConfig> config,
      std::shared_ptr<Composition> composition,
      std::shared_ptr<ResourceManager> resourceManager,
      std::shared_ptr<ExecComposition> execComposition);

  void setChannel(const EditorServerChannel::Ptr& channel);

 private:
  void processRequest(
      const std::shared_ptr<Engine>& engine,
      const std::shared_ptr<const WireTransactionRequest>& request);

#pragma mark - macOS and iOS Request Handlers

  void processSetConfig(
      const std::shared_ptr<Engine>& engine,
      const WireSetConfigRequest& request,
      WireSetConfigResponse& response);
  void processDeserialize(
      const std::shared_ptr<Engine>& engine,
      const WireDeserializeRequest& request,
      WireDeserializeResponse& response);
  void processReset(const std::shared_ptr<Engine>& engine);
  void processSetValues(
      const std::shared_ptr<Engine>& engine,
      const WireSetValuesRequest& request,
      WireSetValuesResponse& response);
  void processUpdatePatch(
      const std::shared_ptr<Engine>& engine,
      const WireUpdatePatchRequest& request,
      WireUpdatePatchResponse& response);
  void processUpdateDocumentComponents(
      const std::shared_ptr<Engine>& engine,
      const WireUpdateDocumentComponentsRequest& request,
      WireUpdateDocumentComponentsResponse& response);
  void processUpdateExternalComponents(
      const std::shared_ptr<Engine>& engine,
      const WireUpdateExternalComponentsRequest& request,
      WireUpdateExternalComponentsResponse& response);

#pragma mark - Studio-only Request Handlers

#if ORIGAMI_TARGET_STUDIO
  void processClearValue(
      const std::shared_ptr<Engine>& engine,
      const WireClearValueRequest& request,
      WireClearValueResponse& response);
  void processUpdateResource(
      const std::shared_ptr<Engine>& engine,
      const WireUpdateResourceRequest& request,
      WireUpdateResourceResponse& response);
  void processGetResource(
      const std::shared_ptr<Engine>& engine,
      const WireEditorGetResourceRequest& request,
      WireEditorGetResourceResponse& response);
  void processSerialize(
      const std::shared_ptr<Engine>& engine,
      const WireSerializeRequest& request,
      WireSerializeResponse& response);
  void processGetLayers(
      const std::shared_ptr<Engine>& engine,
      const WireEditorGetLayersRequest& request,
      WireEditorGetLayersResponse& response);
  void processUpdateDesignSystem(
      const std::shared_ptr<Engine>& engine,
      const WireUpdateDesignSystemsRequest& request,
      WireUpdateDesignSystemsResponse& response);
  void processUpdateComponentSourceUUID(
      const std::shared_ptr<Engine>& engine,
      const WireUpdateComponentSourceUUIDRequest& request,
      WireUpdateComponentSourceUUIDResponse& response);
#endif

  EditorServerChannel::Ptr channel_;

  const std::weak_ptr<Engine> weakEngine_;
  const std::shared_ptr<EngineConfig> config_;
  const std::shared_ptr<Composition> composition_;
  const std::shared_ptr<ResourceManager> resourceManager_;
  const std::shared_ptr<ExecComposition> execComposition_;
};
} // namespace diamond::engine
