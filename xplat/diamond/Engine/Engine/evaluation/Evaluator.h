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
#include <mutex>
#include <unordered_set>

#include <diamond/foundation/ComponentReference.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/render_text_input_generated.h>
#include <diamond/foundation/renderer_text_input.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "../evaluator/EvaluatorType.h"
#include "../evaluator/IDebugEvaluator.h"
#include "../evaluator/IEditorBridgeEvaluator.h"
#include "../evaluator/IRendererBridgeEvaluator.h"
#include "../evaluator/ITestEvaluator.h"
#include "../execution/ExecComposition.h"
#include "../renderer/RenderStateBuilder.h"
#include "../renderer/RendererPatchInfo.h"
#include "EvalContainerInstance.h"
#include "EvalContainerRunLoop.h"
#include "EvalEventManager.h"
#include "EvalFrameState.h"
#include "EvalLayerRootInstance.h"
#include "EvalStatistics.h"
#include "EvaluationObserver.h"
#include "IPatchEvaluationContextEvaluator.h"

namespace diamond::js {
class JSIRuntime;
}

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::engine {
class EngineConfig;
class EngineState;
class EvalBuiltinInstance;
class EvalClientState;
class EvalCompositionStaticValueManager;
class EvalContainer;
class EvalContainerOutputCombiner;
class EvalDeviceInfo;
class EvalPatchInstance;
class EvalPort;
class ExecBuiltinInstance;
class ExecComponentInstance;
class ExecComposition;
class ExecPatchContainer;
class IRendererBridge;
class IRenderStateProvider;
class IStaticValueProvider;
class ITimeProvider;
class PatchPrototype;
class ResourceManager;
struct DeviceOrientationState;
struct ExecPatch;
struct ExecPort;
struct PatchIndexPath;
struct RenderState;
struct WireConsoleMessage;
struct _EvaluationInputs;
struct _EvaluationOutputs;

/**
 * The Evaluator is responsible for taking an ExecComposition (a shared,
 * "compiled" version of the Composition) and walking it each frame to create or
 * update the corresponding Eval* instances. For example, a component would have
 * one ExecComponent, but every instance would have an EvalContainerInstance. In
 * Objective-C this is almost like a Class vs an Instance. Eval* classes contain
 * the mutable state inside a patch that changes every frame.
 *
 * The pieces of stepping a frame are roughly:
 *  1. We are told to step.
 *  2. We get the EvalContainerInstance for the root of the Evaluator
 *  3. EvalTreeBuilder will have built out the Eval* objects, so starting with
 * the EvalContainer in the root we: 3a. Evaluate the instance if it is an
 * EvalBuiltinInstance 3b. Enter/exit the instance if it is an
 * EvalContainerInstance and recurse on each EvalContainer inside 3b. Follow
 * nextPatchInEvaluationOrder() to the next instance until no more found, then
 * exit the current EvalContainerInstance
 *  4. RenderStateBuilder generates next RenderState
 *
 */
class Evaluator final : public IPatchEvaluationContextEvaluator,
                        public IEditorBridgeEvaluator,
                        public IRendererBridgeEvaluator,
                        public IDebugEvaluator,
                        public ITestEvaluator,
                        public IEvalBuiltinInstanceLifecycleObserver,
                        public std::enable_shared_from_this<Evaluator> {
 public:
  Evaluator(
      const EvaluatorType evaluatorType,
      const ID evaluatorID,
      const std::shared_ptr<Composition>& composition,
      std::shared_ptr<ExecComposition> execComposition,
      std::shared_ptr<EngineConfig> config,
      std::shared_ptr<diamond::network::INetworkRequestManager>
          networkRequestManager,
      std::shared_ptr<ResourceManager> resourceManager,
      std::shared_ptr<EngineState> engineState,
      std::string componentPrototype,
      ComponentReference componentReference,
      std::shared_ptr<ITimeProvider> timeProvider = nullptr);
  ~Evaluator();

  /// The identifier for this evaluator.
  ID evaluatorID(void) const;

  /// The type of evaluator.
  EvaluatorType evaluatorType(void) const override;

  /// Returns the composition static value manager for this evaluator.
  const std::shared_ptr<EvalCompositionStaticValueManager>&
  compositionStaticValueManager(void) const override;

  /// You must call this after creating an Evaluator to setup the renderer
  /// bridge since it needs a shared_ptr to this which cannot be created in the
  /// constructor.
  void setupRendererBridge(void);

  /// Returns the renderer bridge for this evaluator.
  const std::shared_ptr<IRendererBridge>& rendererBridge(void) const;

  /// Resets evaluation.
  void reset(void);

  /// Called on initialization and whenever config updates.
  void updateFromConfig(void);

#pragma mark - IEditorBridgeEvaluator

  RenderState renderState(void) const override;
  std::shared_ptr<RenderState> renderStatePtr(void) const override;

#pragma mark - IRendererBridgeEvaluator

  bool paused(void) const override;
  void stepFrame(void) override;
  FrameNumber frameNumber(void) const override;
  void addCapturedResource(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum,
      const ID resourceID) override;
  void setShouldRenderDisabledArtboards(
      bool shouldRenderDisabledArtboards) override;
  /// Lays out these layers even when they are disabled, so they can be
  /// measured (Engine::layOutOnce).
  void setForceEnabledLayerIDs(folly::F14FastSet<PatchID> layerIDs);
  const RendererPatchInfo& rendererPatchInfo(void) const override;
  DeviceOrientationState getDeviceOrientationState(void) const override;
  const RendererTextInputStatus& textInputStatus() const override;
  const folly::F14FastSet<PortID>& getErrorPatches() const override;
  std::vector<WireConsoleMessage> getConsoleLogMessages(void) override;

  RenderState sparseRenderStateSinceFrame(
      const FrameNumber frameNumber) const override;
  std::shared_ptr<RenderState> sparseRenderStateSinceFramePtr(
      const FrameNumber frameNumber) const override;

  void setObservedValueContext(
      const ID evaluatorID,
      const PatchIndexPath& instancePath,
      const LoopIndex loopIndex,
      const folly::F14FastSet<PortID>& fullLoopPortIDs) override;
  void removeValueObserver(void) override;
  void transferObservedValues(
      DValueMap& changedContainer,
      folly::F14FastSet<PortID>& removedContainer,
      folly::F14FastSet<PortID>& loopedPortIDs,
      DLoopMap& fullLoopValues,
      folly::F14FastMap<ID, LoopCount>& patchLoopCounts,
      folly::F14FastMap<ID, LoopCount>& layerLoopCounts,
      std::vector<Connection>& backwardsEdges,
      folly::F14FastMap<PatchID, Float>& evaluationTimes) override;
  std::optional<ObservedValuesSnapshot> snapshotObservedValues(
      const ID evaluatorID,
      const PatchIndexPath& instancePath,
      const LoopIndex loopIndex,
      const folly::F14FastSet<PortID>& fullLoopPortIDs) const override;
  void collectObservedValuesIfNeeded(
      EvaluationObserver* const containerObserver,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IRenderStateProvider* const renderStateProvider,
      const bool containerMainHasBeenUpdated = false) const;

#pragma mark - IPatchEvaluationContextEvaluator

  js::JSIRuntime* javascriptRuntime(void) const override;
  SharedAsyncPromiseStore* sharedAsyncPromiseStore(void) const override;
  const std::shared_ptr<diamond::network::INetworkRequestManager>&
  networkRequestManager(void) const override;
  const std::shared_ptr<ResourceManager>& resourceManager(void) const override;

#pragma mark - IEvalBuiltinInstanceLifecycleObserver

  void onBuiltinInstanceAdded(
      EvalBuiltinInstance* const instance,
      const EvalContainer* const container,
      const FrameNumber frameNumber) override;
  void onBuiltinInstanceRemoved(
      EvalBuiltinInstance* const instance,
      const EvalContainer* const container,
      const FrameNumber frameNumber) override;

#pragma mark - IDebugEvaluator

  void setShouldCollectStatistics(const bool shouldCollectStatistics) override;
  const EvalStatistics statistics(void) const override;

#pragma mark - ITestEvaluator
  const Loop& test_readLoopOrDefaultFromRootValueStore(
      const ExecPort& port,
      const bool isInput) const override;
  void test_setFrameRate(const Float frameRate) override;
  void test_setTimeProvider(
      std::shared_ptr<ITimeProvider> timeProvider) override;
  void test_setMapViewOutputs(const MapViewOutputMap& mapViewOutputs) override;
  EvalLayerRootInstance* test_getEvalLayerRootInstance(void) const override;
  EvalContainerInstance* test_getEvalRootInstance(void) const override;
  ITestRenderStateBuilder* test_getRenderStateBuilder(void) const override;
  bool test_forceUpdateRenderStateBuilder(void) const override;

 private:
  /// The container instance at the path from the root and its container for the
  /// path's last loop index (modulo the instance's loop count), or nulls when
  /// the root is not set up or the path leads nowhere.
  std::pair<EvalContainerInstance*, EvalContainer*> containerAtInstancePath(
      const PatchIndexPath& instancePath) const;

  /// Call to begin evaluating a frame.
  void beginFrame(
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Call to actually evaluate a frame.
  void evaluateFrame(
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Call to end evaluating a frame.
  void endFrame(
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Sets or updates the container for evaluation.
  void updateContainer(
      const std::shared_ptr<const ExecPatchContainer>& container,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Called recursively to evaluate container instances.
  void processContainerInstance(
      EvalContainerInstance* const containerInstance,
      EvalContainerInstance* const parentContainerInstance,
      EvalContainer* const parentContainer,
      EvaluationObserver* const parentContainerObserver,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Called to process a builtin instance.
  void processBuiltinInstance(
      EvalBuiltinInstance* const instance,
      EvalContainerInstance* const containerInstance,
      EvalContainer* const container,
      EvaluationObserver* const containerObserver,
      EvalContainer* const parentContainer,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Called to begin processing a container instance.
  void processContainerInstanceBegin(
      EvalContainerInstance* const containerInstance,
      EvalContainer* const parentContainer,
      EvaluationObserver* const parentContainerObserver,
      EvalContainerInstance* const parentContainerInstance,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Called to begin processing a container (inside of a container instance).
  void processContainerBegin(
      EvalContainer* const container,
      EvaluationObserver* const containerObserver,
      EvalContainerInstance* const containerInstance,
      EvalContainer* const parentContainer,
      EvaluationObserver* const parentContainerObserver,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Called to end processing a container instance.
  void processContainerInstanceEnd(
      EvalContainerInstance* const containerInstance,
      EvalContainer* const parentContainer,
      EvaluationObserver* const parentContainerObserver,
      EvalContainerInstance* const parentContainerInstance,
      EvalContainerOutputCombiner& outputCombiner,
      const LoopCount containerLoopCount,
      const bool containerInstanceNeedsSchedulingOnRunLoop,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  /// Called to end processing a container (inside of a container instance).
  void processContainerEnd(
      EvalContainer* container,
      EvaluationObserver* const containerObserver,
      EvalContainerInstance* const containerInstance,
      EvalContainer* const parentContainer,
      EvaluationObserver* const parentContainerObserver,
      EvalContainerInstance* const parentContainerInstance,
      EvalContainerOutputCombiner& outputCombiner,
      const LoopCount containerLoopCount,
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs);

  // The type of evaluator.
  const EvaluatorType evaluatorType_ = EvaluatorType::Primary;

  // The unique identifier for this evaluator.
  const ID evaluatorID_ = IDInvalid;

  // The global ExecComposition that is kept up to date with any mutations.
  const std::shared_ptr<ExecComposition> execComposition_;

  // The global engine configuration.
  const std::shared_ptr<EngineConfig> config_;

  // Identifier for config observation to stopping observation.
  int configObserveHandle_ = 0;

  // The network request manager for this composition.
  const std::shared_ptr<diamond::network::INetworkRequestManager>
      networkRequestManager_;

  // The resource manager for this composition.
  const std::shared_ptr<ResourceManager> resourceManager_;

  // The evaluation client state for this evaluator.
  const std::shared_ptr<EvalClientState> evalClientState_;

  /// The renderer bridge for this evaluator. You must call
  /// setupRendererBridge() to have this populated.
  std::shared_ptr<IRendererBridge> rendererBridge_;

  // The frame state for this evaluator.
  EvalFrameState evalFrameState_;

  // The composition static value manager for this Evaluator.
  const std::shared_ptr<EvalCompositionStaticValueManager>
      evalCompositionStaticValueManager_;

  /// The layer event manager for this Evaluator.
  EvalEventManager evalEventManager_ = {};

  // A reference to the EngineState for state global across the engine.
  const std::shared_ptr<EngineState> engineState_;

  /// If for a specific component, this is the prototype of that component.
  const std::string componentPrototype_;

  /// If for a specific component, this is the component reference of that
  /// component.
  const ComponentReference componentReference_;

  /// The root EvalLayer for the evaluator.
  std::unique_ptr<EvalLayerRootInstance> rootEvalLayer_ = nullptr;

  // The container instance from which start evaluation. This could be the
  // document root or a component.
  std::shared_ptr<const ExecPatchContainer> container_;

  // Whether the container was updated since the last frame.
  bool containerSameAsLastFrame_ = false;

  // The graph version from the ExecComposition for the current container.
  ExecCompositionGraphVersion containerGraphVersion_ = 0;

  // The instance for the container.
  std::unique_ptr<EvalContainerInstance> instance_;

  // The run loop for the container.
  EvalContainerRunLoop runLoop_;

  // Whether to reset on the next step of evaluation.
  bool resetOnNextStep_ = false;

  // The current evaluation observer.
  std::unique_ptr<EvaluationObserver> evaluationObserver_;

  /// The RendererPatchInfo to pass along to the renderer.
  std::unique_ptr<const RendererPatchInfo> rendererPatchInfo_;

  // Patches with errors during the last frame.
  folly::F14FastSet<PortID> errorPatches_;

  /// Cached information about the device from config.
  std::shared_ptr<const EvalDeviceInfo> evalDeviceInfo_ = nullptr;

  /// Disconnect requests to add to the output based on deleted instances.
  std::vector<DataChannelRequest> connectionDisconnectRequests_;

#pragma mark - IPatchEvaluationContextEvaluator

  // Stores the current text input status.
  RendererTextInputStatus rendererTextInputStatus_;

  void setTextInputStatus(
      RendererTextInputStatus textInput,
      const FrameNumber currentFrame) override;

  // The last frame on which config was updated.
  FrameNumber lastFrameNumberConfigUpdated_ = 0;

  const EngineConfig* const engineConfig(void) const override;
  bool isPrimaryEvaluator(void) const override;

  // Whether this is a preview evaluator, updated from config.
  bool isPreviewEvaluator_ = false;
  bool isPreviewEvaluator(void) const override;

  // Whether the evaluator is paused, updated from config.
  bool isPaused_ = false;

  void shouldResetOnNextStep(void) override;
  void addVirtualTouchesForNextFrame(std::vector<Touch> touches) override;
  void addConsoleLogMessage(WireConsoleMessage message) override;
  void addConsoleLogMessages(
      const std::vector<WireConsoleMessage>& logs) override;
  const ID capturedResource(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum) const override;

  /// Whether to render disabled artboards. Used to update RenderState.
  bool shouldRenderDisabledArtboards_ = false;
  folly::F14FastSet<PatchID> forceEnabledLayerIDs_;

  /// Called to update the render state after evaluation.
  void updateRenderState(
      const _EvaluationInputs& evaluationInputs,
      _EvaluationOutputs& evaluationOutputs,
      const bool forceUpdate);

  /// Builder used to update render state.
  std::unique_ptr<RenderStateBuilder> renderStateBuilder_;

#pragma mark - Statistics
  /// The mutex used to safely read/write statistics as it can be updated on the
  /// engine thread and read on the main thread.
  mutable std::mutex statisticsMutex_;

  /// Whether to collect statistics.
  bool shouldCollectStatistics_ = false;

  /// Statistics gathered during the last frame of evaluation.
  EvalStatistics evalStatistics_ = {};
};
} // namespace diamond::engine
