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

#include "Evaluator.h"

#include <EngineAPI/renderer_bridge.h>
#include <EngineConfig/EngineConfig.h>
#include <EngineConfig/EvalDeviceInfo.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier_component_mapping.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/LayerValueUtils.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/client_state.h>
#include <diamond/foundation/current_time.h>
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include <diamond/network/INetworkRequestManager.h>
#include <diamond/performance/Trace.h>
#include <folly/FBVector.h>
#include <folly/MapUtil.h>
#include "../builtins/BuiltinRegistry.h"
#include "../composition/composition.h"
#include "../core/EngineState.h"
#include "../core/IStaticValueProvider.h"
#include "../execution/ExecBuiltinInstance.h"
#include "../execution/ExecComponent.h"
#include "../execution/ExecComponentInstance.h"
#include "../execution/ExecComposition.h"
#include "../execution/ExecPatchContainer.h"
#include "../execution/ExecRoot.h"
#include "../renderer/RenderStateBuilderConfig.h"
#include "../renderer/RendererBridgeImpl.h"
#include "../resource/ResourceManager.h"
#include "CopyPortValueUtils.h"
#include "EvalBuiltinInstance.h"
#include "EvalClientState.h"
#include "EvalCompositionStaticValueManager.h"
#include "EvalContainer.h"
#include "EvalContainerOutputCombiner.h"
#include "EvalContainerRunLoop.h"
#include "EvalTreeBuilder.h"
#include "IEvalBuiltinInstanceLifecycleObserver.h"
#include "ITimeProvider.h"
#include "PatchEvaluationContext.h"
#include "VirtualSublayerUtils.h"

namespace diamond::engine {
#pragma mark - Helpers

/// Makes sure that the looping layer(s) associated with the instance is in sync
/// in EvalEventManager.
inline static void syncPatchInstanceLoopingLayerPaths(
    EvalBuiltinInstance* const instance,
    EvalContainer* const container,
    EvalContainerInstance* const containerInstance,
    const PatchPrototype* prototype,
    EvalEventManager& evalEventManager,
    const FrameNumber currentFrame) {
  const PortTag layerPortTag = prototype->loopedByLayerPortTag();
  if (layerPortTag == IDInvalid) {
    return; // Not associated with a layer.
  }

  const EvalPort* const input = instance->inputPortWithTag(layerPortTag);
  if (input == nullptr) {
    return; // No port for layer port tag.
  }

  if (!input->isDirty(currentFrame)) {
    return; // Not changed, so nothing to update.
  }

  // Make sure that loop count gets recomputed with whatever new association it
  // has.
  instance->invalidateLoopCount();

  // Clear any existing associated layer with the patch instance.
  evalEventManager.clearPatchInstanceLoopingLayerPaths(instance);

  // We only read the 0th loop index. Sorry!
  const Value& layerValue = input->readValue(0);
  const PatchID subpatchID = patchIDForLayerValue(layerValue);

  // Mark that this is looped by a virtual sublayer so we can adjust for it.
  const bool isVirtualSublayer =
      containerInstance->isVirtualSublayerID(subpatchID) &&
      containerInstance->execComponentInstance();
  instance->setIsLoopedByVirtualSublayer(isVirtualSublayer, currentFrame);

  // We do not associate with the virtual sublayer as it actually represents
  // one or more other layers. We could associate with all of those layers,
  // but then we also need to know when that set of layers changes, which is
  // non-trivial, so for now any instances looped by virtual sublayers have to
  // update their loop count manually every frame.
  if (isVirtualSublayer) {
    return;
  }

  // Note: The layerValue should already be a PatchIndexPath, assuming the
  // port is a layer port, if not, it would come back as some other value.
  // Force this to a PatchIndexPath just to be safe; it will be a no-op if
  // it is already one.
  const PatchIndexPath layerPatchIndexPath = patchIndexPathForLayerValue(
      layerValue,
      container->patchIndexPath(),
      containerInstance->containerRootLayerIDs(),
      containerInstance->isLoopable());

  // Set the associated layer with the patch instance.
  evalEventManager.associatePatchInstanceWithLoopingLayerPath(
      instance, layerPatchIndexPath);
}

/// The loop count for the builtin instance.
inline static LoopCount builtinInstanceLoopCount(
    EvalBuiltinInstance* const instance,
    EvalContainer* const container,
    EvalContainerInstance* const containerInstance,
    const IRenderStateProvider* const renderStateProvider,
    const PatchPrototype* prototype,
    const LoopCount previousLoopCount,
    EvalContainer* const parentContainer) {
  // Some patches are not allowed to be looped inside their container. If this
  // is one of them, return non-looped. See comment on method.
  if (!containerInstance->canLoopSubpatch(
          instance->mainExecPatch()->identifier)) {
    return 1;
  }

  // If the prototype has a looped layer port tag, then find the count for that
  // layer from the render state.
  if (const PortTag layerPortTag = prototype->loopedByLayerPortTag()) {
    if (const EvalPort* const input =
            instance->inputPortWithTag(layerPortTag)) {
      // We only read the 0th loop index. Sorry!
      const Value& layerValue = input->readValue(0);
      const PatchID subpatchID = patchIDForLayerValue(layerValue);

      if (containerInstance->isVirtualSublayerID(subpatchID) &&
          containerInstance->execComponentInstance()) {
        return virtualSublayersLoopCount(
            containerInstance->execComponentInstance()->sublayerIDs(),
            parentContainer);
      }

      // Confirm that the specified layer is one that can be looped in this
      // container. If this is not, then return non-looped. See comment on
      // method.
      if (!containerInstance->canLoopSubpatch(subpatchID)) {
        return 1;
      }

      // Note: The layerValue should already be a PatchIndexPath, assuming the
      // port is a layer port, if not, it would come back as some other value.
      // Force this to a PatchIndexPath just to be safe; it will be a no-op if
      // it is already one.
      const PatchIndexPath layerPatchIndexPath = patchIndexPathForLayerValue(
          layerValue,
          container->patchIndexPath(),
          containerInstance->containerRootLayerIDs(),
          containerInstance->isLoopable());

      // If we are referencing our container, then we do not want to get the
      // actual loop count of our container, but rather see our container as not
      // looped.
      if (containerInstance->isLoopable() &&
          layerPatchIndexPath == container->patchIndexPath()) {
        return 1;
      }

      // Return the loop count for this layer, falling back to the previous loop
      // count so that loop counts are persisted for layers that are disabled or
      // not currently rendered due to being in a disabled layer hierarchy.
      return renderStateProvider->layerLoopCount(
          layerPatchIndexPath, previousLoopCount);
    }
    // No layer port found, so just return previous loop count.
    return previousLoopCount;
  }

  return instance->maxInputLoopSize();
}

/// Helper that copies outputs from one set of ports/reader to the
/// output combiner to combine outputs for looped components.
inline static void combineOutputPortValues(
    const folly::fbvector<EvalPort>& readFromPorts,
    folly::fbvector<EvalPort>& writeToPorts,
    EvalContainerOutputCombiner& outputCombiner,
    const FrameNumber currentFrame) {
  // NOTE: This assumes the port counts match (which come from the instance and
  // main), so we can walk the two vectors to have the corresponding ports. This
  // should be true, but just noting the assumption.
  if (readFromPorts.size() != writeToPorts.size()) {
    DEReportMustFix("Different number of readFromPorts and writeToPorts.");
  }

  // Iterate over the ports together, so we can read from one port and write to
  // the other.
  const auto* readFromPortIt = readFromPorts.begin();
  auto* writeToPortIt = writeToPorts.begin();
  for (; readFromPortIt != readFromPorts.end() &&
       writeToPortIt != writeToPorts.end();
       ++readFromPortIt, ++writeToPortIt) {
    // Get dirty state from read port/reader.
    const bool dirty = readFromPortIt->isDirty(currentFrame);
    // Get the loop from the port.
    const auto& loop = readFromPortIt->readLoop();
    // Combine the value on the write port/output combiner including dirty
    // state.
    outputCombiner.combineLoop(&(*writeToPortIt), loop, dirty);
  }
}

#pragma mark - Evaluator

Evaluator::Evaluator(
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
    std::shared_ptr<ITimeProvider> timeProvider)
    : evaluatorType_(evaluatorType),
      evaluatorID_(evaluatorID),
      execComposition_(std::move(execComposition)),
      config_(std::move(config)),
      networkRequestManager_(std::move(networkRequestManager)),
      resourceManager_(std::move(resourceManager)),
      evalClientState_(std::make_shared<EvalClientState>()),
      evalFrameState_(std::move(timeProvider)),
      evalCompositionStaticValueManager_(
          std::make_shared<EvalCompositionStaticValueManager>(composition)),
      engineState_(std::move(engineState)),
      componentPrototype_(std::move(componentPrototype)),
      componentReference_(std::move(componentReference)),
      runLoop_(nullptr) // Root run loop created with no container instance
{
  // Subscribe to get config updates and call to sync config initially.
  configObserveHandle_ = config_->addObserver(
      ConfigEvent::CONFIG_UPDATED, [this](EngineConfig* updatedConfig) -> void {
        this->updateFromConfig();
      });
  // Always start with a reset so reset is the same as start
  reset();
}

Evaluator::~Evaluator() {
  config_->removeObserver(ConfigEvent::CONFIG_UPDATED, configObserveHandle_);
}

#pragma mark - Getters

ID Evaluator::evaluatorID(void) const {
  return evaluatorID_;
}

EvaluatorType Evaluator::evaluatorType(void) const {
  return evaluatorType_;
}

const std::shared_ptr<EvalCompositionStaticValueManager>&
Evaluator::compositionStaticValueManager(void) const {
  return evalCompositionStaticValueManager_;
}

void Evaluator::setupRendererBridge(void) {
  rendererBridge_ = std::make_shared<RendererBridgeImpl>(
      std::dynamic_pointer_cast<IRendererBridgeEvaluator>(shared_from_this()),
      resourceManager_,
      evalClientState_,
      config_);
}

const std::shared_ptr<IRendererBridge>& Evaluator::rendererBridge(void) const {
#if DEBUG
  if (rendererBridge_ == nullptr) {
    DEReportMustFix(
        "Must call Evaluator::setupRendererBridge() before Evaluator::rendererBridge().");
  }
#endif
  return rendererBridge_;
}

#pragma mark - Setters

void Evaluator::reset(void) {
  // Reset back to frame 0
  evalFrameState_.reset();

  // if resetOnNextStep_ is true is because the restart patch set this variable,
  // only in that case we reset the shared engine state here. otherwise when the
  // reset is caused by the Viewer for instance, the engineState has already
  // been cleared.
  if (resetOnNextStep_) {
    engineState_->reset();
  }

  // Blow away the old instance and then reset the container graph version
  // so that it will rebuild the container and the instance when stepped.
  instance_ = nullptr;
  containerGraphVersion_ = 0;
  runLoop_.reset();

  // Reset state
  evalCompositionStaticValueManager_->reset();
  evalClientState_->reset();
  rendererPatchInfo_ = std::make_unique<RendererPatchInfo>();
  errorPatches_.clear();
  rendererTextInputStatus_ = {};
  renderStateBuilder_ = std::make_unique<RenderStateBuilder>();
  evalEventManager_.reset();
  updateFromConfig();

  if (evaluationObserver_) {
    evaluationObserver_->reset();
  }
}

void Evaluator::updateFromConfig(void) {
  lastFrameNumberConfigUpdated_ = frameNumber();
  isPreviewEvaluator_ = config_->preview();
  isPaused_ = config_->paused();
  evalDeviceInfo_ = config_->deviceInfo();
  evalFrameState_.setIsPaused(isPaused_);
  evalFrameState_.setFrameRate(config_->frameRate());
}

void Evaluator::setObservedValueContext(
    const ID evaluatorID,
    const PatchIndexPath& instancePath,
    const LoopIndex loopIndex,
    const folly::F14FastSet<PortID>& fullLoopPortIDs) {
  // If not for this evaluator, then just make sure to clear out and stop.
  if (evaluatorID != evaluatorID_) {
    evaluationObserver_ = nullptr;
    return;
  }

  // If we had an evaluation observer and it is for a different instance of loop
  // index, clear it out so that we will make a new one.
  if (evaluationObserver_ &&
      (evaluationObserver_->instancePath() != instancePath ||
       evaluationObserver_->loopIndex() != loopIndex)) {
    evaluationObserver_ = nullptr;
  }

  // If we have an evaluation observer, then it is for the instance
  // identifier/loop index that we are observing, otherwise, we need to create a
  // new one.
  if (!evaluationObserver_) {
    evaluationObserver_ =
        std::make_unique<EvaluationObserver>(instancePath, loopIndex);
  }

  // Set the full loop port identifiers in case they have changed.
  evaluationObserver_->setFullLoopPortIDs(fullLoopPortIDs);

  // If we need to collect current values or full loops, then find the instance
  // and collect. This will happen during frame evaluation, if it does not find
  // the instance here.
  // TODO: Determine if we can just remove this logic here to
  // simplify things.
  if (evaluationObserver_->collectNeedsToBeCalled()) {
    const auto [observedContainerInstance, observedContainer] =
        containerAtInstancePath(instancePath);
    // If we found the observed containerInstance/container, then collect
    // values.
    if (observedContainerInstance && observedContainer) {
      collectObservedValuesIfNeeded(
          evaluationObserver_.get(),
          observedContainerInstance,
          observedContainer,
          static_cast<const IRenderStateProvider* const>(
              renderStateBuilder_.get()));
    }
  }
}

std::pair<EvalContainerInstance*, EvalContainer*>
Evaluator::containerAtInstancePath(const PatchIndexPath& instancePath) const {
  if (!instance_) {
    return {nullptr, nullptr};
  }
  // Start with the root instance and the container for the zeroth loop index
  // because the root cannot be looped and an empty path is observing the
  // root.
  EvalContainerInstance* observedContainerInstance = instance_.get();
  EvalContainer* observedContainer =
      observedContainerInstance->evalContainer(0);
  // Now enumerate through the path to find the observed
  // containerInstance/container.
  instancePath.enumerate(
      [&observedContainerInstance, &observedContainer](
          const PatchID patchID,
          const LoopIndex loopIndex,
          const size_t depth) -> bool {
        // Grab the container instance in the current container.
        observedContainerInstance =
            observedContainer->patchContainerInstanceWithID(patchID);
        // If we found the container instance, then grab the container for the
        // desired loop index.
        if (observedContainerInstance) {
          // The path could have a loop count larger than the actual loop
          // count, or we could have none, yet, so use the existing eval
          // container count to modulo the loop index.
          if (const LoopCount containerLoopCount =
                  observedContainerInstance->existingEvalContainerCount()) {
            observedContainer = observedContainerInstance->evalContainer(
                loopIndex % containerLoopCount);
          }
        }
        // Keep going as long as we have been able to find the
        // containerInstance/container along the path.
        return observedContainerInstance && observedContainer;
      });
  if (!observedContainerInstance || !observedContainer) {
    return {nullptr, nullptr};
  }
  return {observedContainerInstance, observedContainer};
}

std::optional<ObservedValuesSnapshot> Evaluator::snapshotObservedValues(
    const ID evaluatorID,
    const PatchIndexPath& instancePath,
    const LoopIndex loopIndex,
    const folly::F14FastSet<PortID>& fullLoopPortIDs) const {
  if (evaluatorID != evaluatorID_) {
    return std::nullopt;
  }
  const auto [containerInstance, container] =
      containerAtInstancePath(instancePath);
  if (!containerInstance || !container) {
    return std::nullopt;
  }
  // A throwaway observer: collecting only reads port values, so the editor's
  // observer keeps its pending changes and nothing else in the evaluator moves.
  EvaluationObserver observer(instancePath, loopIndex);
  observer.setFullLoopPortIDs(fullLoopPortIDs);
  observer.collect(
      containerInstance,
      container,
      static_cast<const IRenderStateProvider* const>(renderStateBuilder_.get()),
      false);
  ObservedValuesSnapshot snapshot;
  folly::F14FastSet<PortID> removedValues;
  std::vector<Connection> backwardsEdges;
  folly::F14FastMap<PatchID, Float> evaluationTimes;
  observer.transferChangedValues(
      snapshot.portValues,
      removedValues,
      snapshot.loopedPortIDs,
      snapshot.fullLoopValues,
      snapshot.patchLoopCounts,
      snapshot.layerLoopCounts,
      backwardsEdges,
      evaluationTimes);
  return snapshot;
}

void Evaluator::collectObservedValuesIfNeeded(
    EvaluationObserver* const containerObserver,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IRenderStateProvider* const renderStateProvider,
    const bool containerMainHasBeenUpdated) const {
  // If the instance has changed, then get everything again.
  // TODO: We only really need to do this *again* if connections
  // change and then only for those connections, but we don't have a good way to
  // do this currently, so we will just get everything again.
  if (containerMainHasBeenUpdated ||
      containerObserver->collectNeedsToBeCalled()) {
    containerObserver->collect(
        containerInstance,
        container,
        renderStateProvider,
        containerMainHasBeenUpdated);
  }
}

void Evaluator::removeValueObserver(void) {
  evaluationObserver_ = nullptr;
}

void Evaluator::transferObservedValues(
    DValueMap& changedContainer,
    folly::F14FastSet<PortID>& removedContainer,
    folly::F14FastSet<PortID>& loopedPortIDs,
    DLoopMap& fullLoopValues,
    folly::F14FastMap<ID, LoopCount>& patchLoopCounts,
    folly::F14FastMap<ID, LoopCount>& layerLoopCounts,
    std::vector<Connection>& backwardsEdges,
    folly::F14FastMap<PatchID, Float>& evaluationTimes) {
  if (evaluationObserver_) {
    evaluationObserver_->transferChangedValues(
        changedContainer,
        removedContainer,
        loopedPortIDs,
        fullLoopValues,
        patchLoopCounts,
        layerLoopCounts,
        backwardsEdges,
        evaluationTimes);
  }
}

const folly::F14FastSet<PortID>& Evaluator::getErrorPatches() const {
  return errorPatches_;
}

#pragma mark - Run

/// Inputs to evaluation, should be passed in as const reference.
struct _EvaluationInputs {
  FrameNumber currentFrame;
  IRenderStateProvider* const renderStateProvider;
};

/// Outputs from evaluation, should be passed in as a mutable reference.
struct _EvaluationOutputs {
  std::unique_ptr<RendererPatchInfo> nextRendererPatchInfo = nullptr;
  folly::F14FastSet<PortID> nextErrorPatches{};
  EvalStatistics statistics;
};

void Evaluator::stepFrame(void) {
  performance::TraceScope Trace("Engine");
  // Check and handle flag for reseting on next step.
  if (resetOnNextStep_) {
    reset();
    resetOnNextStep_ = false;
  }

  // Increment frame number up front, so everything on this step has the right
  // frame number.
  evalFrameState_.step();

  // Setup inputs to pass down into methods
  const _EvaluationInputs evaluationInputs = {
      .currentFrame = frameNumber(),
      .renderStateProvider = renderStateBuilder_.get(),
  };

  // Setup outputs to pass down into methods.
  _EvaluationOutputs evaluationOutputs = {
      .nextRendererPatchInfo = std::make_unique<RendererPatchInfo>(),
      .nextErrorPatches = {},
      .statistics = {.enabled = shouldCollectStatistics_},
  };

  beginFrame(evaluationInputs, evaluationOutputs);
  evaluateFrame(evaluationInputs, evaluationOutputs);
  endFrame(evaluationInputs, evaluationOutputs);
}

void Evaluator::beginFrame(
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // Make sure that we have the most up to date container.
  ExecCompositionGraphVersion graphVersion = execComposition_->graphVersion();
  if (graphVersion != containerGraphVersion_) {
    // Store current graph version and note that we are changed on this frame.
    containerGraphVersion_ = graphVersion;
    containerSameAsLastFrame_ = false;

    // Grab the updated container.
    std::shared_ptr<const ExecPatchContainer> updatedContainer = nullptr;
    if (evaluatorType_ == EvaluatorType::Component) {
      std::shared_ptr<const ExecComponent> componentMain = nullptr;
      if (preferences::enableComponentReferenceReads2()) {
        componentMain =
            execComposition_->componentForReference(componentReference_);
      } else {
        componentMain =
            execComposition_->componentForPrototype(componentPrototype_);
      }
      if (componentMain == nullptr) {
        // TODO: This is just a warning because it can happen when
        // deleting a component because the component will be removed from the
        // composition, but the evaluator for the main component renderer lives
        // on a bit longer. Major lifecycle changes need to happen to avoid
        // this.
        DEReportWarning(
            "Unable to find component main for component evaluator.");
      }
      updatedContainer =
          std::dynamic_pointer_cast<const ExecPatchContainer>(componentMain);
    } else {
      updatedContainer = std::dynamic_pointer_cast<const ExecPatchContainer>(
          execComposition_->root());
    }
    updateContainer(updatedContainer, evaluationInputs, evaluationOutputs);
  } else {
    // Version is the same, so the container is unchanged.
    containerSameAsLastFrame_ = true;
  }

  // Step state
  evalCompositionStaticValueManager_->beginFrame();
  evalClientState_->step();

  // Static values only change when the editor changes them, so most frames this
  // is empty. When there is a change we walk the eval tree so that any matching
  // ports can mark themselves as dirty.
  const auto& dirtyPortIDs = evalCompositionStaticValueManager_->dirtyPortIDs();
  if (!dirtyPortIDs.empty() && instance_ != nullptr) {
    instance_->recursivelyMarkChangedStaticPortsAsDirty(
        dirtyPortIDs,
        evalCompositionStaticValueManager_.get(),
        evaluationObserver_.get(),
        currentFrame);
  }

  // Allow EvalEventManager to update with any changes to the RenderState.
  evalEventManager_.updateWithRenderStateProvider(
      evaluationInputs.renderStateProvider, currentFrame);

  // Allow EvalEventManager to update with any changes to ClientState
  evalEventManager_.updateWithClientState(
      evalClientState_->clientState(), currentFrame);

  // Allow EvalEventManager to update with any changes to TextInputStatus
  evalEventManager_.updateWithTextInputStatus(
      rendererTextInputStatus_, currentFrame);

  // Allow EvalEventManager to update with any changes to EngineConfig
  evalEventManager_.updateWithConfig(
      lastFrameNumberConfigUpdated_, currentFrame);

  // We do not observe evaluation every frame, but due to the run loop, it is
  // possible that nothing will run on the frame we observe, which the frontend
  // cannot distinguish from a frame without observation, so we will always send
  // back an empty time, so that the frontend will see a data point and update.
  if (evaluationObserver_ &&
      evaluationObserver_->shouldMeasurePerformance(frameNumber())) {
    evaluationObserver_->recordTime(IDInvalid, 0.);
  }
}

void Evaluator::updateContainer(
    const std::shared_ptr<const ExecPatchContainer>& container,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // NOTE: This is only called when the container could have changed, which
  // could be due to a dependency changing, so we should not bail if this
  // container itself is unchanged to make sure that any recursive changes are
  // updated.
  container_ = container;

  // Build/update container instance recursively using EvalTreeBuilder.
  runLoop_.willUpdateChildInstances();

  // Build/update container instance recursively using EvalTreeBuilder.
  EvalTreeBuilder::buildRootContainerInstance(
      instance_,
      container_,
      rootEvalLayer_,
      &runLoop_,
      evalCompositionStaticValueManager_.get(),
      execComposition_.get(),
      static_cast<IEvalBuiltinInstanceLifecycleObserver*>(this),
      currentFrame);

  folly::F14FastSet<PatchID> childInstances = {};

  // Schedule and note the instance, if it exists. It can be nullptr if the
  // main for this was deleted.
  if (instance_ != nullptr) {
    childInstances.emplace(instance_->identifier());
  }

  runLoop_.didEndUpdatingChildInstances(childInstances, currentFrame);
}

void Evaluator::evaluateFrame(
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  // If we do not have a container instance, we have nothing to step. This
  // should be created whenever the container is updated.
  if (instance_ == nullptr) {
    return;
  }

  // Process the root run loop to run the root instance, if needed.
  runLoop_.setActivelyProcessingRunLoop(true);
  while (auto* nextChildInstance = runLoop_.nextChildInstanceForEvaluation()) {
    processContainerInstance(
        nextChildInstance->asContainerInstance(),
        nullptr, // no parent container instance
        nullptr, // no parent container
        nullptr, // no parent container observer
        evaluationInputs,
        evaluationOutputs);
  }
  runLoop_.setActivelyProcessingRunLoop(false);
}

void Evaluator::processContainerInstance(
    EvalContainerInstance* const containerInstance,
    EvalContainerInstance* const parentContainerInstance,
    EvalContainer* const parentContainer,
    EvaluationObserver* const parentContainerObserver,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  const bool shouldGatherStatistics = evaluationOutputs.statistics.enabled;

  // Grab start time if measuring statistics.
  const double evaluationStartTime =
      shouldGatherStatistics ? currentTime() : 0.;

  // Begin processing this container instance.
  processContainerInstanceBegin(
      containerInstance,
      parentContainer,
      parentContainerObserver,
      parentContainerInstance,
      evaluationInputs,
      evaluationOutputs);

  auto outputCombiner = EvalContainerOutputCombiner(); // TODO: pass in size

  // We need to track whether this container instance needs scheduling on the
  // next frame. This can be updated by various things below before ending
  // processing this.
  bool containerInstanceNeedsSchedulingOnRunLoop = false;

  // If we are in a parent (i.e. not the root) and the container instance has a
  // virtual sublayer, there is logic inside and outside that we cannot
  // currently know well whether it needs to run, so just always run it.
  if (parentContainer && containerInstance->main()->virtualSublayer()) {
    containerInstanceNeedsSchedulingOnRunLoop = true;
  }

  const LoopCount containerLoopCount = containerInstance->evaluationLoopCount();
  for (LoopIndex containerLoopIndex = 0;
       containerLoopIndex < containerLoopCount;
       ++containerLoopIndex) {
    // Grab the container for this loop index
    auto* container = containerInstance->evalContainer(containerLoopIndex);
    if (container == nullptr) {
      DEReportMustFix(
          "Unable to get EvalContainer for loopIndex %zu", containerLoopIndex);
      continue;
    }

    // Get the run loop and mark that we are processing it.
    EvalContainerRunLoop* const runLoop = container->runLoop();
    runLoop->setActivelyProcessingRunLoop(true);

    // If we are observing this container, then use the evaluation observer,
    // otherwise we want to pass a null observer to all writes.
    EvaluationObserver* const containerObserver = evaluationObserver_ &&
            evaluationObserver_->isObservingContainer(container)
        ? evaluationObserver_.get()
        : nullptr;

    // Begin processing this container.
    processContainerBegin(
        container,
        containerObserver,
        containerInstance,
        parentContainer,
        parentContainerObserver,
        evaluationInputs,
        evaluationOutputs);

    // Process all the children of this container in evaluation order.
    while (auto* nextChildInstance =
               runLoop->nextChildInstanceForEvaluation()) {
      if (auto* childContainerInstance =
              nextChildInstance->asContainerInstance()) {
        // Recurse on child container instance
        processContainerInstance(
            childContainerInstance,
            containerInstance,
            container,
            containerObserver,
            evaluationInputs,
            evaluationOutputs);
      } else if (
          auto* childBuiltinInstance = nextChildInstance->asBuiltinInstance()) {
        processBuiltinInstance(
            childBuiltinInstance,
            containerInstance,
            container,
            containerObserver,
            parentContainer,
            evaluationInputs,
            evaluationOutputs);
      } else {
        DEReportMustFix(
            "Unexpected child instance that was neither a builtin or a component. Ignored!");
      }
    }

    // End processing this container.
    processContainerEnd(
        container,
        containerObserver,
        containerInstance,
        parentContainer,
        parentContainerObserver,
        parentContainerInstance,
        outputCombiner,
        containerLoopCount,
        evaluationInputs,
        evaluationOutputs);

    // Note that we are done processing the run loop.
    runLoop->setActivelyProcessingRunLoop(false);

    // Check if this container needs to force the container instance to run on
    // the next frame.
    if (!containerInstanceNeedsSchedulingOnRunLoop &&
        (runLoop->hasInstancesForEvaluation() ||
         container->hasDelayedWrites(currentFrame))) {
      containerInstanceNeedsSchedulingOnRunLoop = true;
    }
  }

  // End processing this container instance.
  processContainerInstanceEnd(
      containerInstance,
      parentContainer,
      parentContainerObserver,
      parentContainerInstance,
      outputCombiner,
      containerLoopCount,
      containerInstanceNeedsSchedulingOnRunLoop,
      evaluationInputs,
      evaluationOutputs);

  // Collect stats for this instance if enabled and this is a component (i.e.
  // not the root).
  if (shouldGatherStatistics) {
    if (const auto execComponentInstance =
            containerInstance->execComponentInstance()) {
      auto& componentStats =
          evaluationOutputs.statistics
              .componentStatistics[execComponentInstance->prototype()];
      componentStats.instanceCount++;
      componentStats.loopCount += containerLoopCount;
      componentStats.evaluationTime += (currentTime() - evaluationStartTime);
    }
  }
}

void Evaluator::endFrame(
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  // Update render state after evaluation.
  updateRenderState(
      evaluationInputs, evaluationOutputs, !containerSameAsLastFrame_);

  // Let the evaluation observer get changed layer loop counts.
  if (evaluationObserver_) {
    evaluationObserver_->recordLayerLoopCountChanges(
        evaluationInputs.renderStateProvider);
  }

  // Tell other state that the frame ended.
  evalCompositionStaticValueManager_->endFrame();

  // Update renderer patch info based on existence of patches.
  if (evalEventManager_.anyBuiltinObservesEvent(
          PatchObservedEvent::ClientPhotoLibrary)) {
    evaluationOutputs.nextRendererPatchInfo->setNeedsPhotoLibrary();
  }

  // Grab final statistics
  if (evaluationOutputs.statistics.enabled) {
    evaluationOutputs.statistics.totalLayerCount =
        evaluationInputs.renderStateProvider->totalLayerCount();
  }

  // Add any connection disconnect requests to output.
  if (!connectionDisconnectRequests_.empty()) {
    for (auto request : connectionDisconnectRequests_) {
      evaluationOutputs.nextRendererPatchInfo->addDataChannelRequest(
          std::move(request));
    }
    connectionDisconnectRequests_.clear();
  }

  // Store information from EvaluationOutputs
  rendererPatchInfo_ = std::move(evaluationOutputs.nextRendererPatchInfo);
  errorPatches_ = std::move(evaluationOutputs.nextErrorPatches);
  if (shouldCollectStatistics_) {
    std::lock_guard<std::mutex> l(statisticsMutex_);
    evalStatistics_ = std::move(evaluationOutputs.statistics);
  }
}

void Evaluator::updateRenderState(
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs,
    const bool forceUpdate) {
  // Grab the container size, may adjust if a component main
  FloatVec2 containerSize = evalDeviceInfo_->screenSize();

  // Special checks/adjustments if this is a main component.
  const bool rootIsMainComponent = EvaluatorType::Component == evaluatorType();
  if (rootIsMainComponent) {
    const auto* execComponent =
        dynamic_cast<const ExecComponent*>(container_.get());
    if (!execComponent) {
      DEReportMustFix("Unable to get main container for instance.");
      return;
    }

    // If this is a component and is not a layer, then there is no render state
    // to update.
    if (!execComponent->isLayerComponent()) {
      return;
    }

    const FloatVec2 canvasContainerSize = execComponent->canvasContainerSize();
    if (canvasContainerSize.x > 0) {
      containerSize.x = canvasContainerSize.x;
    }
    if (canvasContainerSize.y > 0) {
      containerSize.y = canvasContainerSize.y;
    }
  }

  RenderStateBuilderConfig config = (RenderStateBuilderConfig){
      .containerSize = containerSize,
      .containerHasLayout = rootIsMainComponent,
      .screenScale = evalDeviceInfo_->screenScale(),
      .shouldRenderDisabledArtboards =
          shouldRenderDisabledArtboards_ && !rootIsMainComponent,
      .forceEnabledLayerIDs = &forceEnabledLayerIDs_,
      .isPrimaryEvaluator = isPrimaryEvaluator(),
      // Enable occlusion culling for Viewer (primary evaluator) when the
      // preference is enabled. Canvas (non-primary) keeps culling disabled
      // so layers remain selectable.
      .enableOcclusionCulling =
          isPrimaryEvaluator() && preferences::enableOcclusionCulling(),
  };

  evaluationInputs.renderStateProvider->computeRenderState(
      instance_.get(),
      rootEvalLayer_.get(),
      resourceManager_,
      config,
      static_cast<const ILayerIsInteractiveProvider* const>(&evalEventManager_),
      static_cast<const ILayerIsHoverableProvider* const>(&evalEventManager_),
      engineState_->artboardIDs(),
      forceUpdate,
      evaluationInputs.currentFrame);
}

void Evaluator::processBuiltinInstance(
    EvalBuiltinInstance* const instance,
    EvalContainerInstance* const containerInstance,
    EvalContainer* const container,
    EvaluationObserver* const containerObserver,
    EvalContainer* const parentContainer,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // Determine what statistics to gather here.
  const bool shouldGatherStatistics = evaluationOutputs.statistics.enabled;
  const bool evaluationObserverWantsPerformance = containerObserver &&
      containerObserver->shouldMeasurePerformance(currentFrame);
  const bool shouldMeasureEvaluationTime =
      shouldGatherStatistics || evaluationObserverWantsPerformance;

  // Grab start time if measuring statistics.
  const Float evaluationStartTime =
      shouldMeasureEvaluationTime ? currentTime() : 0.;

  // Load the prototype for this builtin.
  const PatchPrototype* const prototype = instance->patchPrototype();
  if (!prototype) {
    // This builtin has no prototype, so nothing to evaluate.
    return;
  }

  // Sync the associated looping layer for the instance, if it has changed.
  syncPatchInstanceLoopingLayerPaths(
      instance,
      container,
      containerInstance,
      prototype,
      evalEventManager_,
      currentFrame);

  // Determine loop count.
  const LoopCount previousLoopCount = instance->loopCount();
  LoopCount loopCount = previousLoopCount;
  if (instance->loopCountNeedsToBeComputed()) {
    loopCount = builtinInstanceLoopCount(
        instance,
        container,
        containerInstance,
        evaluationInputs.renderStateProvider,
        prototype,
        previousLoopCount,
        parentContainer);
    instance->setLoopCount(loopCount, containerObserver, currentFrame);
  }

  // Skip evaluation step if never needs evaluate. Note that maybe we still need
  // the loop count logic above, so things still go on the run loop to be
  // visited/adjusted.
  if (prototype->evaluationCondition() != PatchEvaluationCondition::Never) {
    // Create the PatchEvaluationContext for evaluation.
    auto ctx = PatchEvaluationContext(
        instance->identifier(),
        container->patchIndexPath(),
        containerInstance,
        parentContainer,
        containerObserver,
        instance,
        this,
        evalClientState_->clientState(),
        &evalFrameState_,
        &evalEventManager_,
        evaluationInputs.renderStateProvider,
        evaluationOutputs.nextRendererPatchInfo.get(),
        resourceManager_.get(),
        evaluationOutputs.nextErrorPatches,
        loopCount,
        previousLoopCount);

    // Evaluate with PatchEvaluationContext.
    prototype->evaluate(ctx);
  }

  // Record time measurements, if desired, as we have finished with this
  // builtin.
  if (shouldMeasureEvaluationTime) {
    const Float evaluationTime = currentTime() - evaluationStartTime;
    if (shouldGatherStatistics) {
      auto& builtinStats =
          evaluationOutputs.statistics.builtinStatistics[instance->builtin()];
      builtinStats.instanceCount++;
      builtinStats.loopCount += loopCount;
      builtinStats.evaluationTime += evaluationTime;
    }
    if (evaluationObserverWantsPerformance) {
      containerObserver->recordTime(instance->identifier(), evaluationTime);
    }
  }
}

void Evaluator::processContainerInstanceBegin(
    EvalContainerInstance* const containerInstance,
    EvalContainer* const parentContainer,
    EvaluationObserver* const parentContainerObserver,
    EvalContainerInstance* const parentContainerInstance,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // If we are in the observed container, record our start time.
  if (parentContainerObserver &&
      parentContainerObserver->shouldMeasurePerformance(currentFrame)) {
    parentContainerObserver->recordTimeStart(containerInstance->identifier());
  }

  if (parentContainerInstance &&
      containerInstance->loopCountNeedsToBeComputed()) {
    // Set the loop count for the container instance.
    // NOTE: Components do not currently support being looped by a layer port
    // like builtins, so if you need that, something will need to be updated.
    const LoopCount loopCount = containerInstance->maxInputLoopSize();
    containerInstance->setLoopCount(
        loopCount, parentContainerObserver, currentFrame);
  }

  // Make sure that we have EvalContainers for all loops.
  containerInstance->ensureEvalContainersForLoopCount(
      evalCompositionStaticValueManager_.get(),
      execComposition_.get(),
      static_cast<IEvalBuiltinInstanceLifecycleObserver*>(this),
      currentFrame);
}

void Evaluator::processContainerBegin(
    EvalContainer* const container,
    EvaluationObserver* const containerObserver,
    EvalContainerInstance* const containerInstance,
    EvalContainer* const parentContainer,
    EvaluationObserver* const parentContainerObserver,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // Record start time if we should measure performance.
  if (containerObserver &&
      containerObserver->shouldMeasurePerformance(currentFrame)) {
    containerObserver->recordTimeStart(containerInstance->containerID());
  }

  // Check if we need to collect for observation of this container instance.
  if (containerObserver) {
    collectObservedValuesIfNeeded(
        containerObserver,
        containerInstance,
        container,
        evaluationInputs.renderStateProvider,
        containerInstance->mainHasBeenUpdated(currentFrame));
  }

  // Updates delayed ports in the container at the start, so that they will have
  // the value from the previous frame (or be initialized on the first frame).
  // This means writing the value from the source ports to the delayed ports
  // manually.
  {
    // We want to know if it was dirty since the last frame, so we go minus one.
    // Note that we start at frame 1 and ports start as dirty, so this should be
    // true initially and the minus one should be okay.
    const auto previousFrame = currentFrame - 1;
    for (const auto& it : container->delayedSourcePortToPorts()) {
      // Read from delayed source if it was dirty last frame.
      const EvalPort* delayedSourcePort = it.first;
      if (delayedSourcePort->isDirty(previousFrame)) {
        const Loop& loop = delayedSourcePort->readLoop();
        // Write to each delayed port
        for (const auto& writeIt : it.second) {
          writeIt->writeLoop(loop, currentFrame, containerObserver);
        }
      }
    }
  }

  // Also flush any delayed writes at the same time we handle delayed ports.
  // These can come from things like virtual sublayers writing to sublayers.
  container->flushDelayedWrites(currentFrame, containerObserver);

  if (parentContainer) {
    // Copy values from container instance inputs into container, if any.
    if (containerInstance->inputIsDirtyOrMainHasChanged(currentFrame)) {
      copyPortValues(
          containerInstance->inputs(), // Instance inputs used in parent
          container->containerInputOutputPlaceholder()
              ->inputs(), // Main inputs used in container
          containerObserver,
          currentFrame,
          // Force dirty if this is the first frame that this container has
          // existed or if any of the inputs have changed default values, in
          // which case we need to copy inside.
          container->isFirstFrameThatThisHasExisted(currentFrame) ||
              containerInstance->hasChangedInputs(currentFrame),
          // Do not copy single values from looped ports if not using loop
          // behavior
          containerInstance->usesInputLoopBehaviors() ? container->loopIndex()
                                                      : LoopMaxCount);
    }

    if (const auto* virtualSublayer =
            containerInstance->main()->virtualSublayer()) {
      if (auto* virtualSublayerInstance =
              container->childInstanceWithID(virtualSublayer->identifier())) {
        // Copy port values from sublayers to matching virtual sublayer outputs,
        // if any.
        copyPortValuesToVirtualLayerFromSublayers(
            containerInstance->execComponentInstance()->sublayerIDs(),
            parentContainer,
            virtualSublayerInstance,
            containerObserver,
            currentFrame);
      }
    }
  } else if (containerInstance->hasChangedInputs(currentFrame)) {
    // If we do not have a parent, but we do have changed inputs, we are likely
    // a main component itself and need to make sure that the default values on
    // our inputs are reflected inside of us. Just write the default values from
    // our inputs into our container port value manager.
    if (const auto& inputOutputPlaceholder =
            container->containerInputOutputPlaceholder()) {
      for (auto& input : inputOutputPlaceholder->inputs()) {
        // Write the loop directly on the write port/write port value manager.
        input.writeLoop(
            Loop{input.execPort()->defaultValue()},
            currentFrame,
            containerObserver);
      }
    }
  }
}

void Evaluator::processContainerInstanceEnd(
    EvalContainerInstance* const containerInstance,
    EvalContainer* const parentContainer,
    EvaluationObserver* const parentContainerObserver,
    EvalContainerInstance* const parentContainerInstance,
    EvalContainerOutputCombiner& outputCombiner,
    const LoopCount containerLoopCount,
    const bool containerInstanceNeedsSchedulingOnRunLoop,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // The container instance needs to schedule itself on the next frame
  // if any of its containers need to run on the next frame.
  if (containerInstanceNeedsSchedulingOnRunLoop) {
    containerInstance->scheduleOnRunLoopNextFrame(currentFrame);
  }

  // If there is a parent container, then check for writing outputs.
  if (parentContainer) {
    if (containerLoopCount == 1) {
      // Non-looped containers write directly to the parent, so we do nothing
      // here.
    } else {
      // Looped containers may have pending outputs, so flush them to the parent
      // here.
      const auto combinedLoops = outputCombiner.combinedLoops(
          containerInstance->loopCountHasChanged(currentFrame));
      for (const auto& pair : combinedLoops) {
        pair.first->writeLoop(
            pair.second, currentFrame, parentContainerObserver);
      }
    }
  }

  // If we are in the observed container, record our end time.
  if (parentContainerObserver &&
      parentContainerObserver->shouldMeasurePerformance(currentFrame)) {
    parentContainerObserver->recordTimeEnd(containerInstance->identifier());
  }
}

void Evaluator::processContainerEnd(
    EvalContainer* container,
    EvaluationObserver* const containerObserver,
    EvalContainerInstance* const containerInstance,
    EvalContainer* const parentContainer,
    EvaluationObserver* const parentContainerObserver,
    EvalContainerInstance* const parentContainerInstance,
    EvalContainerOutputCombiner& outputCombiner,
    const LoopCount containerLoopCount,
    const _EvaluationInputs& evaluationInputs,
    _EvaluationOutputs& evaluationOutputs) {
  const auto currentFrame = evaluationInputs.currentFrame;

  // If there is a parent container, then check for writing outputs.
  if (parentContainer) {
    if (const auto* virtualSublayer =
            containerInstance->main()->virtualSublayer()) {
      if (const auto* virtualSublayerInstance =
              container->childInstanceWithID(virtualSublayer->identifier())) {
        // Record virtual sublayer (if any) ports to the component instance
        // sublayers. Note that these are recorded and always written delayed on
        // the next frame.
        recordWritesFromVirtualLayerToSublayers(
            virtualSublayerInstance,
            containerInstance->execComponentInstance()->sublayerIDs(),
            parentContainer,
            parentContainerInstance,
            currentFrame);
      }
    }

    if (containerLoopCount == 1) {
      // Non-looped containers should write directly to the parent.
      copyPortValues(
          container->containerInputOutputPlaceholder()
              ->outputs(), // Main outputs used inside instance
          containerInstance
              ->outputs(), // Instance outputs used in parent/output combiner
          parentContainerObserver,
          currentFrame);
    } else {
      // Looped containers will combine their outputs to be flushed together
      // later.
      combineOutputPortValues(
          container->containerInputOutputPlaceholder()
              ->outputs(), // Main outputs used in instance
          containerInstance
              ->outputs(), // Instance outputs used in output combiner
          outputCombiner,
          currentFrame);
    }
  }

  // Record end time if we should measure performance.
  if (containerObserver &&
      containerObserver->shouldMeasurePerformance(currentFrame)) {
    containerObserver->recordTimeEnd(containerInstance->containerID());
  }
}

#pragma mark - IPatchEvaluationContextEvaluator

void Evaluator::setTextInputStatus(
    RendererTextInputStatus textInput,
    const FrameNumber currentFrame) {
  // Update last changed frame for layer path, if changed, otherwise persist
  // previous value.
  if (rendererTextInputStatus_.editingTextLayerPath !=
      textInput.editingTextLayerPath) {
    textInput.editingTextLayerPathLastChangedFrame = currentFrame;
  } else {
    textInput.editingTextLayerPathLastChangedFrame =
        rendererTextInputStatus_.editingTextLayerPathLastChangedFrame;
  }

  rendererTextInputStatus_ = textInput;
}

const RendererTextInputStatus& Evaluator::textInputStatus(void) const {
  return rendererTextInputStatus_;
}

const EngineConfig* const Evaluator::engineConfig(void) const {
  return config_.get();
}

bool Evaluator::isPrimaryEvaluator(void) const {
  return evaluatorType_ == EvaluatorType::Primary;
}

bool Evaluator::isPreviewEvaluator(void) const {
  return isPreviewEvaluator_;
}

bool Evaluator::paused(void) const {
  return isPaused_;
}

void Evaluator::shouldResetOnNextStep(void) {
  resetOnNextStep_ = true;
}

void Evaluator::addVirtualTouchesForNextFrame(std::vector<Touch> touches) {
  evalClientState_->addVirtualTouchesForNextFrame(std::move(touches));
}

void Evaluator::addConsoleLogMessage(WireConsoleMessage message) {
  message.frame = evalFrameState_.frameNumber();
  message.time = evalFrameState_.frameTime();
  engineState_->addConsoleLogMessage(std::move(message));
}

void Evaluator::addConsoleLogMessages(
    const std::vector<WireConsoleMessage>& logs) {
  for (const WireConsoleMessage& log : logs) {
    addConsoleLogMessage(log);
  }
}

std::vector<WireConsoleMessage> Evaluator::getConsoleLogMessages(void) {
  return engineState_->getConsoleLogMessages();
}

void Evaluator::addCapturedResource(
    const PatchIndexPath& recorderPath,
    const uint16_t captureRequestNum,
    const ID resourceID) {
  engineState_->addCapturedResource(
      recorderPath, captureRequestNum, resourceID);
}

const ID Evaluator::capturedResource(
    const PatchIndexPath& recorderPath,
    const uint16_t captureRequestNum) const {
  return engineState_->capturedResource(recorderPath, captureRequestNum);
}

DeviceOrientationState Evaluator::getDeviceOrientationState(void) const {
  const auto clientState = evalClientState_->clientState();
  return (DeviceOrientationState){
      .deviceOrientation = clientState->deviceOrientation,
      .interfaceOrientation = clientState->interfaceOrientation,
      .supportedInterfaceOrientations =
          rendererPatchInfo_->supportedInterfaceOrientations(),
      .defaultInterfaceOrientation =
          rendererPatchInfo_->defaultInterfaceOrientation(),
      .supportedDeviceOrientations =
          evalDeviceInfo_->supportedDeviceOrientationMask(),
  };
}

void Evaluator::setForceEnabledLayerIDs(folly::F14FastSet<PatchID> layerIDs) {
  forceEnabledLayerIDs_ = std::move(layerIDs);
}

void Evaluator::setShouldRenderDisabledArtboards(
    bool shouldRenderDisabledArtboards) {
  shouldRenderDisabledArtboards_ = shouldRenderDisabledArtboards;
}

#pragma mark - IEditorBridgeEvaluator

RenderState Evaluator::renderState(void) const {
  return sparseRenderStateSinceFrame(0);
}

std::shared_ptr<RenderState> Evaluator::renderStatePtr(void) const {
  return sparseRenderStateSinceFramePtr(0);
}

#pragma mark - IRendererBridgeEvaluator

RenderState Evaluator::sparseRenderStateSinceFrame(
    const FrameNumber frameNumber) const {
  return renderStateBuilder_->getSparseRenderState(frameNumber);
}

std::shared_ptr<RenderState> Evaluator::sparseRenderStateSinceFramePtr(
    const FrameNumber frameNumber) const {
  return std::make_shared<RenderState>(
      renderStateBuilder_->getSparseRenderState(frameNumber));
}

FrameNumber Evaluator::frameNumber(void) const {
  return evalFrameState_.frameNumber();
}

const RendererPatchInfo& Evaluator::rendererPatchInfo(void) const {
  return *(rendererPatchInfo_.get());
}

#pragma mark - ITestEvaluator

const Loop& Evaluator::test_readLoopOrDefaultFromRootValueStore(
    const ExecPort& port,
    const bool isInput) const {
  // Check that we have root instance to get values from.
  if (instance_ == nullptr) {
    // Some tests check values before stepping a frame, so no instance_,
    // but we can try to get from static values which will fall back to default.
    return evalCompositionStaticValueManager_->readStaticLoopOrDefault(
        port.identifier(), port.defaultValue());
  }

  // NOTE: The tests are grabbing values from the root and the root is never
  // looped.
  auto* container = instance_->evalContainer(0);

  // Some tests are reading off ports on the root, so also check if this port
  // belongs to that, then find the patch instance in the root.
  const auto* patchInstance = instance_->identifier() == port.patchID()
      ? instance_.get()
      : container->childInstanceWithID(port.patchID());

  if (patchInstance) {
    const PortID portID = port.identifier();
    if (isInput) {
      for (const auto& input : patchInstance->inputs()) {
        if (input.execPort()->identifier() == portID) {
          return input.readLoop();
        }
      }
    } else {
      for (const auto& output : patchInstance->outputs()) {
        if (output.execPort()->identifier() == portID) {
          return output.readLoop();
        }
      }
    }
  }

  DEReportMustFix("Unable to find eval port, falling back to default.");
  return port.defaultValue();
}

void Evaluator::test_setFrameRate(const Float frameRate) {
  evalFrameState_.setFrameRate(frameRate);
}

void Evaluator::test_setTimeProvider(
    std::shared_ptr<ITimeProvider> timeProvider) {
  evalFrameState_.setTimeProvider(std::move(timeProvider));
}

void Evaluator::test_setMapViewOutputs(const MapViewOutputMap& mapViewOutputs) {
  ClientState clientState;
  clientState.mapViewOutputs = mapViewOutputs;
  evalClientState_->setClientState(1, clientState);
}

EvalLayerRootInstance* Evaluator::test_getEvalLayerRootInstance(void) const {
  return rootEvalLayer_.get();
}

EvalContainerInstance* Evaluator::test_getEvalRootInstance(void) const {
  return instance_.get();
}

ITestRenderStateBuilder* Evaluator::test_getRenderStateBuilder(void) const {
  return renderStateBuilder_.get();
}

bool Evaluator::test_forceUpdateRenderStateBuilder(void) const {
  // Same logic as in Evaluator::endFrame for forceUpdate.
  return !containerSameAsLastFrame_;
}

#pragma mark - IPatchEvaluationContextEvaluator

js::JSIRuntime* Evaluator::javascriptRuntime(void) const {
  return engineState_->javascriptRuntime();
}

SharedAsyncPromiseStore* Evaluator::sharedAsyncPromiseStore(void) const {
  return engineState_->sharedAsyncPromiseStore();
}

const std::shared_ptr<ResourceManager>& Evaluator::resourceManager(void) const {
  return resourceManager_;
}

const std::shared_ptr<diamond::network::INetworkRequestManager>&
Evaluator::networkRequestManager(void) const {
  return networkRequestManager_;
}

#pragma mark - IEvalBuiltinInstanceLifecycleObserver

void Evaluator::onBuiltinInstanceAdded(
    EvalBuiltinInstance* const instance,
    const EvalContainer* const container,
    const FrameNumber frameNumber) {
  // Forward to EvalEventManager
  evalEventManager_.onBuiltinInstanceAdded(instance, container, frameNumber);
}

void Evaluator::onBuiltinInstanceRemoved(
    EvalBuiltinInstance* const instance,
    const EvalContainer* const container,
    const FrameNumber frameNumber) {
  // Forward to EvalEventManager
  evalEventManager_.onBuiltinInstanceRemoved(instance, container, frameNumber);

  // Clear any connections, if needed.
  if (instance->providesDataChannelConnection()) {
    for (LoopIndex loopIndex = 0; loopIndex < instance->loopCount();
         ++loopIndex) {
      connectionDisconnectRequests_.push_back({
          .context =
              {
                  .connectionID = container->patchIndexPath().child(
                      instance->identifier(), loopIndex),
                  .event = diamond::engine::DataChannelEvent::CONNECTION,
              },
          .connection =
              {
                  .action =
                      diamond::engine::DataChannelConnectionAction::DISCONNECT,
              },
      });
    }
  }
}

#pragma mark - IDebugEvaluator

void Evaluator::setShouldCollectStatistics(const bool shouldCollectStatistics) {
  shouldCollectStatistics_ = shouldCollectStatistics;
}

const EvalStatistics Evaluator::statistics(void) const {
  // Return a copy since we might mutate it on another thread.
  std::lock_guard<std::mutex> l(statisticsMutex_);
  return evalStatistics_;
}
} // namespace diamond::engine
