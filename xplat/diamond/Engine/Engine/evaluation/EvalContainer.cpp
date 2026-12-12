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

#include "EvalContainer.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Set.h>
#include "../builtins/BuiltinRegistry.h"
#include "../execution/ExecBuiltinInstance.h"
#include "../execution/ExecComponent.h"
#include "../execution/ExecComponentInstance.h"
#include "../execution/ExecPatchContainer.h"
#include "../execution/IExecComponentByPrototypeProvider.h"
#include "../execution/IExecComponentByReferenceProvider.h"
#include "EvalBuiltinInstance.h"
#include "EvalContainerInstance.h"
#include "EvaluationObserver.h"

namespace diamond::engine {
EvalContainer::EvalContainer(
    const FrameNumber currentFrame,
    const std::shared_ptr<const ExecPatch>& mainExecPatch,
    PatchIndexPath patchIndexPath,
    EvalContainerInstance* const containerInstance,
    const IStaticValueProvider* const staticValueProvider)
    : patchIndexPath_(std::move(patchIndexPath)),
      containerInputOutputPlaceholder_(
          mainExecPatch ? std::make_unique<EvalBuiltinInstance>(
                              mainExecPatch,
                              nullptr,
                              containerInstance,
                              this,
                              staticValueProvider,
                              currentFrame,
                              nullptr // This does not use the runLoop but may
                                      // eventually need to
                              )
                        : nullptr),
      runLoop_(EvalContainerRunLoop(containerInstance)),
      firstFrameThatThisHasExisted_(currentFrame) {}

LoopIndex EvalContainer::loopIndex(void) const {
  return patchIndexPath_.lastLoopIndex();
}

const PatchIndexPath& EvalContainer::patchIndexPath(void) const {
  return patchIndexPath_;
}

bool EvalContainer::isFirstFrameThatThisHasExisted(
    const FrameNumber currentFrame) const {
  return firstFrameThatThisHasExisted_ == currentFrame;
}

#pragma mark - Values

void EvalContainer::recursivelyMarkChangedStaticPortsAsDirty(
    const folly::F14FastSet<PortID>& portIDs,
    const EvalContainerInstance* const containerInstance,
    const IStaticValueProvider* const compositionStaticValueManager,
    EvaluationObserver* const evaluationObserver,
    const FrameNumber frameNumber) {
  // See if the evaluation observer is observing this container and pass to
  // direct children, if it is.
  EvaluationObserver* const containerEvaluationObserver =
      (evaluationObserver && evaluationObserver->isObservingContainer(this))
      ? evaluationObserver
      : nullptr;

  // Handle all child builtin instances
  for (auto& [key, childBuiltinInstance] : childBuiltinInstances_) {
    // Mark ports directly on the instance
    childBuiltinInstance->markEvalPortsAsDirtyFromEditorStaticValuesChange(
        portIDs,
        containerInstance,
        this,
        compositionStaticValueManager,
        containerEvaluationObserver,
        frameNumber);
  }

  // Handle all child container instances
  for (auto& [key, childContainerInstance] : childContainerInstances_) {
    childContainerInstance->markEvalPortsAsDirtyFromEditorStaticValuesChange(
        portIDs,
        containerInstance,
        this,
        compositionStaticValueManager,
        containerEvaluationObserver,
        frameNumber);

    // Recurse into the container
    childContainerInstance->recursivelyMarkChangedStaticPortsAsDirty(
        portIDs,
        compositionStaticValueManager,
        evaluationObserver,
        frameNumber);
  }
}

#pragma mark - Child Instances

void EvalContainer::beginUpdatingChildInstances(
    const FrameNumber currentFrame) {
  updatingChildInstances_ = true;

  // Let the run loop know that we will be updating child instances.
  runLoop_.willUpdateChildInstances();
}

void EvalContainer::endUpdatingChildInstances(
    const folly::F14FastSet<PatchID>& currentSubpatchIDs,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber) {
  // Let the run loop know that we are done updating child instances.
  // Make sure to call before pruneChildInstances removes the underlying
  // instances!
  runLoop_.didEndUpdatingChildInstances(currentSubpatchIDs, frameNumber);

  // Remove any previous subpatches that are no longer referenced.
  // Make sure to call AFTER letting the runLoop_ remove references!
  pruneChildInstances(
      currentSubpatchIDs, builtinInstanceLifecycleObserver, frameNumber);

  updatingChildInstances_ = false;
}

void EvalContainer::connectChildInstanceEvalPorts(
    const std::shared_ptr<const ExecPatchContainer>& execContainer,
    const EvalContainerInstance* const containerInstance,
    const IStaticValueProvider* const staticValueProvider,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers,
    const FrameNumber currentFrame) {
  const auto& containerMainExecPatch = execContainer->execPatch();

  // Update the evalPorts on the input/output placeholder
  if (containerInputOutputPlaceholder_) {
    containerInputOutputPlaceholder_->updateMain(
        containerMainExecPatch,
        containerInstance,
        this,
        staticValueProvider,
        currentFrame,
        patchesThatNeedEvalPortPointers);
  }

  const auto portLookup = [this](const ExecPort* execPort) -> EvalPort* {
    if (execPort) {
      return childEvalPort(
          execPort->patchID(), execPort->identifier(), execPort->isInput());
    } else {
      return nullptr;
    }
  };

  // Now link them all up, according to the "readsFrom" info
  if (containerInputOutputPlaceholder_) {
    // The evalPorts in containerInputOutputPlaceholder represent the
    // inputs/outputs to this container (if we are a component)
    containerInputOutputPlaceholder_->linkupEvalPorts(portLookup);
  }
  for (const auto& childBuiltinInstance : childBuiltinInstances_) {
    if (!patchesThatNeedEvalPortPointers ||
        patchesThatNeedEvalPortPointers->contains(
            childBuiltinInstance.second->identifier())) {
      childBuiltinInstance.second->linkupEvalPorts(portLookup);
    }
  }
  for (const auto& childContainerInstance : childContainerInstances_) {
    if (!patchesThatNeedEvalPortPointers ||
        patchesThatNeedEvalPortPointers->contains(
            childContainerInstance.second->identifier())) {
      childContainerInstance.second->linkupEvalPorts(portLookup);
    }
  }

  // Rebuild the multimap of ports to their delayed source.
  delayedSourcePortToPorts_.clear();
  folly::F14FastMap<ID, ID> delayedPortIDsToSourcePortID;
  if (const auto& execDelayedSourceMap =
          execContainer->portToDelayedSourceMap();
      !execDelayedSourceMap->empty()) {
    for (const auto& it : *execDelayedSourceMap) {
      // Port
      const ExecPort* execPort = it.first;
      EvalPort* evalPort = portLookup(execPort);
      // Delayed Source
      const ExecPort* execDelayedSourcePort = it.second;
      EvalPort* evalDelayedSourcePort = portLookup(execDelayedSourcePort);

      if (evalPort && evalDelayedSourcePort) {
        auto insertIt = delayedSourcePortToPorts_.find(evalDelayedSourcePort);
        if (insertIt != delayedSourcePortToPorts_.end()) {
          // Already in map, so append.
          insertIt->second.emplace_back(evalPort);
        } else {
          // Not in map, so insert vector with this port.
          delayedSourcePortToPorts_[evalDelayedSourcePort] = {evalPort};
        }
        // Check if this port is newly delayed by the given source port. If this
        // is the case, then we need to mark the source port as dirty, so that
        // its value will be copied to this port, or else it might never get the
        // delayed value. Note that this will potentially try to copy the value
        // to other ports that have the same source, but those will be no-ops
        // and this is the simplest way to reliably trigger this behavior.
        const auto evalPortID = evalPort->execPort()->identifier();
        const auto evalDelayedSourcePortID =
            evalDelayedSourcePort->execPort()->identifier();
        auto previousIt =
            previouslyDelayedPortIDsToSourcePortID_.find(evalPortID);
        if (previousIt == previouslyDelayedPortIDsToSourcePortID_.end() ||
            previousIt->second != evalDelayedSourcePortID) {
          evalDelayedSourcePort->markAsDirty(currentFrame);
        }
        // Track association for next time to be able to do this check.
        delayedPortIDsToSourcePortID[evalPortID] = evalDelayedSourcePortID;
      } else {
        DEReportMustFix(
            "Unable to find the EvalPorts for the delayed source port map");
      }
    }
  }
  previouslyDelayedPortIDsToSourcePortID_ =
      std::move(delayedPortIDsToSourcePortID);
}

EvalBuiltinInstance* EvalContainer::containerInputOutputPlaceholder(
    void) const {
  return containerInputOutputPlaceholder_.get();
}

void EvalContainer::callObserverForBuiltinRemovalRecursively(
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber) {
  if (builtinInstanceLifecycleObserver == nullptr) {
    return;
  }

  // Call directly on all builtins.
  for (auto& [key, childBuiltinInstance] : childBuiltinInstances_) {
    builtinInstanceLifecycleObserver->onBuiltinInstanceRemoved(
        childBuiltinInstance.get(), this, frameNumber);
  }

  // Recurse on all child container instances
  for (auto& [key, childContainerInstance] : childContainerInstances_) {
    childContainerInstance->callObserverForBuiltinRemovalRecursively(
        builtinInstanceLifecycleObserver, frameNumber);
  }
}

const folly::F14FastMap<const EvalPort*, folly::fbvector<EvalPort*>>&
EvalContainer::delayedSourcePortToPorts(void) const {
  return delayedSourcePortToPorts_;
}

void EvalContainer::recordDelayedWrite(EvalPort* writeToPort, Loop loop) {
  // Note: It might be tempting to keep the writeToPort pointer, but that gets
  // rebuilt on any changes to the container at the moment, and keeping it
  // updated is harder than just looking it up. Eventually would be nice to
  // keep!
  if (writeToPort->readLoop() != loop) {
    delayedWrites_.push_back({
        .patchID = writeToPort->patch()->identifier(),
        .portID = writeToPort->execPort()->identifier(),
        .loop = std::move(loop),
    });
  }
}

void EvalContainer::flushDelayedWrites(
    const FrameNumber frameNumber,
    EvaluationObserver* const evaluationObserver) {
  if (!delayedWrites_.empty()) {
    for (auto& it : delayedWrites_) {
      if (EvalPort* const writeToPort =
              childEvalPort(it.patchID, it.portID, true)) {
        writeToPort->writeLoop(
            std::move(it.loop), frameNumber, evaluationObserver);
      }
    }
    delayedWrites_.clear();
  }
}

bool EvalContainer::hasDelayedWrites(const FrameNumber frameNumber) const {
  if (!delayedWrites_.empty()) {
    return true;
  }

  for (const auto& it : delayedSourcePortToPorts_) {
    if (it.first->isDirty(frameNumber)) {
      return true;
    }
  }
  return false;
}

EvalContainerRunLoop* EvalContainer::runLoop(void) {
  return &runLoop_;
}

void EvalContainer::processedChildInstance(EvalPatchInstance* const instance) {
  if (instance != nullptr) {
    // Add to set of instances to always evaluate if desired.
    if (instance->alwaysIncludeInEvaluationRunLoop()) {
      runLoop_.alwaysScheduleChildInstance(instance);
    }
  }
}

[[nodiscard]] EvalBuiltinInstance* EvalContainer::builtinInstanceWithID(
    const PatchID mainID) const {
  static std::unique_ptr<EvalBuiltinInstance> nullInstance = nullptr;
  if (updatingChildInstances_) {
    DEReportMustFix(
        "Do not call this version of EvalContainer::builtinInstanceWithID while updating child instances.");
    return nullptr;
  }
  return folly::get_ref_default(childBuiltinInstances_, mainID, nullInstance)
      .get();
}

[[nodiscard]] EvalBuiltinInstance* EvalContainer::builtinInstanceWithID(
    const PatchID mainID,
    const ExecBuiltinInstance* const builtin,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber currentFrame) {
  static std::unique_ptr<EvalBuiltinInstance> nullInstance = nullptr;
  if (!updatingChildInstances_) {
    DEReportMustFix(
        "Only call this version of EvalContainer::builtinInstanceWithID while updating child instances.");
    return nullptr;
  }

  const auto& subpatchInstance =
      folly::get_ref_default(childBuiltinInstances_, mainID, nullInstance);
  if (!builtin) {
    // Nothing to do with result if no builtin to generate or update.
    processedChildInstance(subpatchInstance.get());
    return subpatchInstance.get();
  }

  if (subpatchInstance) {
    // If found, then make sure main is updated.
    subpatchInstance->updateMain(
        builtin->mainExecPatch(),
        containerInstance,
        container,
        staticValueProvider,
        currentFrame,
        patchesThatNeedEvalPortPointers);
    processedChildInstance(subpatchInstance.get());
    return subpatchInstance.get();
  }

  // If not found, then create.
  auto [insertionIt, inserted] = childBuiltinInstances_.emplace(
      mainID,
      std::make_unique<EvalBuiltinInstance>(
          builtin->mainExecPatch(),
          builtin->patchPrototype(),
          containerInstance,
          container,
          staticValueProvider,
          currentFrame,
          &runLoop_));

  if (inserted) {
    const auto& insertedSubpatchInstance = insertionIt->second;
    processedChildInstance(insertedSubpatchInstance.get());
    if (patchesThatNeedEvalPortPointers) {
      patchesThatNeedEvalPortPointers->insert(
          insertedSubpatchInstance->identifier());
    }
    if (builtinInstanceLifecycleObserver) {
      builtinInstanceLifecycleObserver->onBuiltinInstanceAdded(
          insertedSubpatchInstance.get(), this, currentFrame);
    }
    return insertedSubpatchInstance.get();
  }

  // Not found or created.
  return nullptr;
}

EvalPatchInstance* EvalContainer::childInstanceWithID(
    const PatchID patchID) const {
  if (auto* builtin = builtinInstanceWithID(patchID)) {
    return builtin;
  } else if (auto* container = patchContainerInstanceWithID(patchID)) {
    return container;
  } else {
    return nullptr;
  }
}

void EvalContainer::eachChildInstance(
    const std::function<void(EvalPatchInstance* const)>& eachFn) const {
  // Handle all child builtin instances
  for (const auto& [key, childBuiltinInstance] : childBuiltinInstances_) {
    eachFn(childBuiltinInstance.get());
  }

  // Handle all child container instances
  for (const auto& [key, childContainerInstance] : childContainerInstances_) {
    eachFn(childContainerInstance.get());
  }
}

EvalPort* EvalContainer::childEvalPort(
    const PatchID patchID,
    const PortID portID,
    const bool isInput) const {
  if (auto* builtin = builtinInstanceWithID(patchID)) {
    return builtin->portWithIdentifer(portID, isInput);
  } else if (auto* container = patchContainerInstanceWithID(patchID)) {
    return container->portWithIdentifer(portID, isInput);
  } else if (
      containerInputOutputPlaceholder_ &&
      containerInputOutputPlaceholder_->identifier() == patchID) {
    return containerInputOutputPlaceholder_->portWithIdentifer(portID, isInput);
  }
  return nullptr;
}

static std::shared_ptr<const ExecComponent> componentForPrototype(
    const std::string& prototype,
    const std::shared_ptr<const ExecPatchContainer>& mainExecPatchContainer) {
  const auto& componentByPrototypeProvider =
      mainExecPatchContainer->componentByPrototypeProvider();
  if (!componentByPrototypeProvider) {
    DEReportMustFix("Unable to get component main provider.");
    return nullptr;
  }

  const auto subpatchMainExecComponent =
      componentByPrototypeProvider->componentForPrototype(prototype);
  if (!subpatchMainExecComponent) {
    DEReportMustFix(
        "Unable to get main for patch prototype: %s", prototype.c_str());
    return nullptr;
  }

  return subpatchMainExecComponent;
}

EvalContainerInstance* EvalContainer::patchContainerInstanceWithID(
    const PatchID mainID) const {
  static std::unique_ptr<EvalContainerInstance> nullInstance = nullptr;
  if (updatingChildInstances_) {
    DEReportMustFix(
        "Do not call this version of EvalContainer::patchContainerInstanceWithID while updating child instances.");
    return nullptr;
  }
  return folly::get_ref_default(childContainerInstances_, mainID, nullInstance)
      .get();
}

EvalContainerInstance* EvalContainer::patchContainerInstanceWithID(
    const PatchID mainID,
    const std::shared_ptr<const ExecComponentInstance>& component,
    const std::shared_ptr<const ExecPatchContainer>& mainExecPatchContainer,
    const EvalContainerInstance* const containerInstance,
    const IStaticValueProvider* const compositionStaticValueManager,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers,
    const FrameNumber currentFrame) {
  static std::unique_ptr<EvalContainerInstance> nullInstance = nullptr;
  if (!updatingChildInstances_) {
    DEReportMustFix(
        "Only call this version of EvalContainer::patchContainerInstanceWithID while updating child instances.");
    return nullptr;
  }

  const auto& subpatchInstance =
      folly::get_ref_default(childContainerInstances_, mainID, nullInstance);
  if (!component) {
    // Nothing to do with result if no builtin to generate or update.
    processedChildInstance(subpatchInstance.get());
    return subpatchInstance.get();
  }

  std::shared_ptr<const ExecComponent> subpatchMainExecComponent = nullptr;
  if (preferences::enableComponentReferenceReads2()) {
    const auto& componentReference = component->componentReference();
    subpatchMainExecComponent =
        compositionComponentByReferenceProvider->componentForReference(
            componentReference);
    if (!subpatchMainExecComponent) {
      DEReportMustFix(
          "Unable to get main for component with component reference: %s.",
          componentReference.description().c_str());
      processedChildInstance(subpatchInstance.get());
      return subpatchInstance.get();
    }
  } else {
    const auto& prototype = component->prototype();
    subpatchMainExecComponent =
        componentForPrototype(prototype, mainExecPatchContainer);
    if (!subpatchMainExecComponent) {
      DEReportMustFix(
          "Unable to get main for component with prototype: %s.",
          prototype.c_str());
      processedChildInstance(subpatchInstance.get());
      return subpatchInstance.get();
    }
  }

  if (subpatchInstance) {
    // If found, then make sure main is updated.
    subpatchInstance->updateMain(subpatchMainExecComponent, currentFrame);
    subpatchInstance->updateExecComponentInstance(
        component,
        containerInstance,
        this,
        compositionStaticValueManager,
        currentFrame,
        patchesThatNeedEvalPortPointers);
    processedChildInstance(subpatchInstance.get());
    return subpatchInstance.get();
  }

  // If not found, then create.
  auto [insertionIt, inserted] = childContainerInstances_.emplace(
      mainID,
      std::make_unique<EvalContainerInstance>(
          subpatchMainExecComponent,
          component,
          containerInstance,
          this,
          compositionStaticValueManager,
          patchIndexPath_,
          currentFrame,
          &runLoop_));

  if (inserted) {
    const auto& insertedSubpatchInstance = insertionIt->second;
    processedChildInstance(insertedSubpatchInstance.get());
    if (patchesThatNeedEvalPortPointers) {
      patchesThatNeedEvalPortPointers->insert(
          insertedSubpatchInstance->identifier());
    }
    return insertedSubpatchInstance.get();
  }

  // Not found or created.
  return nullptr;
}

void EvalContainer::pruneChildInstances(
    const folly::F14FastSet<PatchID>& subpatchIDs,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber) {
  // Remove any instances from pending writes!
  for (auto it = delayedWrites_.begin(); it != delayedWrites_.end();) {
    if (subpatchIDs.contains(it->patchID)) {
      ++it;
    } else {
      it = delayedWrites_.erase(it);
    }
  }

  // Remove any instances in childBuiltinInstances that are not in the new main.
  for (auto it = childBuiltinInstances_.begin();
       it != childBuiltinInstances_.end();) {
    if (subpatchIDs.contains(it->first)) {
      ++it;
    } else {
      if (builtinInstanceLifecycleObserver != nullptr) {
        builtinInstanceLifecycleObserver->onBuiltinInstanceRemoved(
            it->second.get(), this, frameNumber);
      }
      it = childBuiltinInstances_.erase(it);
    }
  }

  // Remove any instances in childContainerInstances_ that are not in the new
  // main.
  for (auto it = childContainerInstances_.begin();
       it != childContainerInstances_.end();) {
    if (subpatchIDs.contains(it->first)) {
      ++it;
    } else {
      if (builtinInstanceLifecycleObserver != nullptr) {
        it->second->callObserverForBuiltinRemovalRecursively(
            builtinInstanceLifecycleObserver, frameNumber);
      }
      it = childContainerInstances_.erase(it);
    }
  }
}

#pragma mark - Child Eval Layers

/// Marks the beginning of updating child eval layers.
void EvalContainer::beginUpdatingChildEvalLayers(void) {
  updatingChildEvalLayers_ = true;
}

/// Marks the end of updating child eval layers.
void EvalContainer::endUpdatingChildEvalLayers(
    const folly::F14FastSet<PatchID>& evalLayerIDs) {
  // Remove any child eval layer builtin instances that are not in the new main.
  for (auto it = childEvalLayerBuiltinInstances_.begin();
       it != childEvalLayerBuiltinInstances_.end();) {
    if (evalLayerIDs.contains(it->first)) {
      ++it;
    } else {
      it = childEvalLayerBuiltinInstances_.erase(it);
    }
  }

  // Remove any child eval layer component instances that are not in the new
  // main.
  for (auto it = childEvalLayerComponentInstances_.begin();
       it != childEvalLayerComponentInstances_.end();) {
    if (evalLayerIDs.contains(it->first)) {
      ++it;
    } else {
      it = childEvalLayerComponentInstances_.erase(it);
    }
  }

  updatingChildEvalLayers_ = false;
}

EvalLayerBuiltinInstance* EvalContainer::evalLayerBuiltinInstanceWithID(
    const PatchID mainID) {
  if (updatingChildEvalLayers_) {
    DEReportMustFix(
        "Do not call this version of EvalContainer::evalLayerBuiltinInstanceWithID while updating child eval layers.");
    return nullptr;
  }
  return folly::get_ptr(childEvalLayerBuiltinInstances_, mainID);
}

EvalLayerBuiltinInstance*
EvalContainer::ensureEvalLayerBuiltinInstanceWithInstance(
    EvalBuiltinInstance* const builtinInstance,
    const FrameNumber currentFrame) {
  if (!updatingChildEvalLayers_) {
    DEReportMustFix(
        "Only call this version of EvalContainer::ensureEvalLayerBuiltinInstanceWithInstance while updating child eval layers.");
    return nullptr;
  }

  const PatchID mainID = builtinInstance->identifier();

  // Return if we already have a copy.
  if (auto* evalLayer =
          folly::get_ptr(childEvalLayerBuiltinInstances_, mainID)) {
    return evalLayer;
  }

  // If not found, then create.
  auto [insertionIt, inserted] = childEvalLayerBuiltinInstances_.try_emplace(
      mainID, builtinInstance, currentFrame);

  if (inserted) {
    return &(insertionIt->second);
  } else {
    return nullptr;
  }
}

EvalLayerComponentInstance* EvalContainer::evalLayerComponentInstanceWithID(
    const PatchID mainID) {
  if (updatingChildEvalLayers_) {
    DEReportMustFix(
        "Do not call this version of EvalContainer::evalLayerComponentInstanceWithID while updating child eval layers.");
    return nullptr;
  }
  return folly::get_ptr(childEvalLayerComponentInstances_, mainID);
}

EvalLayerComponentInstance*
EvalContainer::ensureEvalLayerComponentInstanceWithInstance(
    EvalContainerInstance* const containerInstance,
    const FrameNumber currentFrame) {
  if (!updatingChildEvalLayers_) {
    DEReportMustFix(
        "Only call this version of EvalContainer::ensureEvalLayerComponentInstanceWithInstance while updating child eval layers.");
    return nullptr;
  }

  const PatchID mainID = containerInstance->identifier();

  // Return if we already have a copy.
  if (auto* evalLayer =
          folly::get_ptr(childEvalLayerComponentInstances_, mainID)) {
    return evalLayer;
  }

  // If not found, then create.
  auto [insertionIt, inserted] = childEvalLayerComponentInstances_.try_emplace(
      mainID, containerInstance, currentFrame);

  if (inserted) {
    return &(insertionIt->second);
  } else {
    return nullptr;
  }
}
} // namespace diamond::engine
