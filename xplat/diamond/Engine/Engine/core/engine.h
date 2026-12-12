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

#include <EngineAPI/message_channel.h>
#include <EngineAPI/renderer_bridge.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include <mutex>
#include "../bridge/editor_bridge.h"
#include "../builtins/BuiltinRegistry.h"
#include "../composition/composition.h"
#include "../evaluator/EvaluatorType.h"
#include "IEngineDebugInfo.h"
#include "IEngineEvaluators.h"
#include "IEngineValues.h"
#include "type.h"

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::engine {
class ComponentReference;
class EngineConfig;
class EngineState;
class Evaluator;
class ExecComposition;
class ResourceManager;
struct RenderState;

// The identifier of the default Evaluator.
static const ID DefaultEvaluatorID = 0;

class Engine final : public IEngineEvaluators,
                     public IEngineValues,
                     public IEngineDebugInfo,
                     public std::enable_shared_from_this<Engine> {
 public:
  /// Creates an engine.
  explicit Engine(const EngineType type);

  /// Returns the type of engine.
  EngineType type(void) const;

  /// Connects engine to an editor via specified channel.
  void connectToEditorChannel(const EditorServerChannel::Ptr& channel);

  /// Resets the engine and all state within it.
  void reset(void);

  void addArtboard(const PatchID artboardID);
  void removeArtboard(const PatchID artboardID);

  /// Lays out once, as the canvas draws it, the root (`mainID` IDInvalid) or
  /// the main of the document component `mainID`, with the artboard
  /// `artboardID` (IDInvalid for none) and `forceEnabledLayerIDs` laid out even
  /// when disabled, and returns that render state, or null when there is no
  /// such component. It runs one frame in a temporary evaluator, Stasis like
  /// the canvas's or a Component one, so layers nothing draws (artboards that
  /// are not presented, disabled layers and what they hold, component mains)
  /// can be measured.
  std::shared_ptr<RenderState> layOutOnce(
      const PatchID mainID,
      const PatchID artboardID,
      folly::F14FastSet<PatchID> forceEnabledLayerIDs);

  /// Returns the renderer bridge for the specified Evaluator in the engine.
  std::shared_ptr<IRendererBridge> rendererBridgeForEvaluatorID(
      const ID evaluatorID) const;

#pragma mark - IEngineDebugInfo

  const std::shared_ptr<const BuiltinRegistry>& builtinRegistry(
      void) const override;
  const std::shared_ptr<Composition>& composition(void) const override;
  const std::shared_ptr<ExecComposition>& execComposition(void) const override;
  void iterateDebugEvaluators(
      std::function<void(const ID evaluatorID, IDebugEvaluator* evaluator)> fn)
      const override;

#pragma mark - IEngineEvaluators

  bool createEvaluator(const ID evaluatorID) override;
  bool deleteEvaluator(const ID evaluatorID) override;
  bool createComponentEvaluator(
      const ID evaluatorID,
      std::string componentPrototype,
      ComponentReference componentReference) override;
  const IEditorBridgeEvaluator* editorBridgeEvaluator(
      const ID evaluatorID) const override;
  IDebugEvaluator* debugEvaluator(const ID evaluatorID) const override;
  ITestEvaluator* testEvaluator(const ID evaluatorID) const override;

#pragma mark - IEngineValues

  void setValues(const DValueMap& values) override;
  void addValues(const DValueMap& values) override;
  void replaceValue(const Value& oldValue, const Value& newValue) override;
  void clearValue(const PortID portID) override;

 private:
  const EngineType type_;
  std::unique_ptr<EditorBridge> editorBridge_;
  std::shared_ptr<const BuiltinRegistry> builtinRegistry_;
  std::shared_ptr<EngineConfig> engineConfig_;
  std::shared_ptr<EngineState> engineState_;
  std::shared_ptr<diamond::network::INetworkRequestManager>
      networkRequestManager_;
  std::shared_ptr<ResourceManager> resourceManager_;
  std::shared_ptr<Composition> composition_;
  std::shared_ptr<ExecComposition> execComposition_;

  /// Map of Evaluators by identifier. Mutated only on the engine queue, under
  /// `evaluatorsMutex_`, which lookups from other threads also take.
  folly::F14FastMap<ID, std::shared_ptr<Evaluator>> evaluators_;
  mutable std::mutex evaluatorsMutex_;

  /// Creates an Evaluator and returns whether successful.
  bool createEvaluatorWithType(
      const EvaluatorType type,
      const ID evaluatorID,
      std::string componentKey,
      ComponentReference componentReference);

  /// Returns the Evaluator with the given ID, or null when there is none.
  std::shared_ptr<Evaluator> findEvaluator(const ID evaluatorID) const;

  /// Returns the Evaluator with the given ID.
  std::shared_ptr<Evaluator> evaluator(const ID evaluatorID) const;
};
} // namespace diamond::engine
