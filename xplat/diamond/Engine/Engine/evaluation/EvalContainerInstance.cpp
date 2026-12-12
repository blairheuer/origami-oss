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

#include "EvalContainerInstance.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier_component_mapping.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/ExecPatchEvaluationPriority.h>
#include <folly/container/F14Set.h>
#include "../builtins/BuiltinRegistry.h"
#include "../core/IStaticValueProvider.h"
#include "../execution/ExecComponent.h"
#include "../execution/ExecComponentInstance.h"
#include "../execution/ExecPatchContainer.h"
#include "../execution/ExecPatchInstance.h"
#include "EvalLayerComponentInstance.h"
#include "EvalTreeBuilder.h"

namespace diamond::engine {
inline static ExecPatchEvaluationPriority _evaluationPriority(
    const std::shared_ptr<const ExecComponentInstance>& execComponentInstance) {
  if (execComponentInstance == nullptr) {
    return {};
  } else {
    return execComponentInstance->instanceExecPatch()->evaluationPriority;
  }
}

EvalContainerInstance::EvalContainerInstance(
    const std::shared_ptr<const ExecPatchContainer>& main,
    const std::shared_ptr<const ExecComponentInstance>& execComponentInstance,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const compositionStaticValueManager,
    std::optional<PatchIndexPath> parentPatchIndexPath,
    const FrameNumber currentFrame,
    EvalContainerRunLoop* const runLoop)
    : EvalPatchInstance(
          currentFrame,
          runLoop,
          _evaluationPriority(execComponentInstance)),
      isRootContainerInstance_(execComponentInstance == nullptr),
      parentPatchIndexPath_(std::move(parentPatchIndexPath)),
      inputsLastChangedFrame_(currentFrame) {
  updateMain(main, currentFrame);
  updateExecComponentInstance(
      execComponentInstance,
      containerInstance,
      container,
      compositionStaticValueManager,
      currentFrame,
      nullptr);

  // Initialize with the zeroth loopIndex which will always exist.
  evalContainers_.push_back(makeEvalContainerForLoopIndex(
      0, compositionStaticValueManager, currentFrame));

  // Make sure that this is always scheduled on the first frame.
  scheduleOnRunLoop(currentFrame);
}

#pragma mark - Properties

PatchID EvalContainerInstance::identifier(void) const {
  // If we have an ExecComponentInstance then this exists inside another
  // container and thus the main that we want is the identifer from that.
  // Otherwise, this exists by itself, and we should just return the identifier
  // on our container which is our mainID in this case.
  if (execComponentInstance_) {
    return execComponentInstance_->identifier();
  } else {
    return containerID();
  }
}

PatchID EvalContainerInstance::containerID(void) const {
  // The identifier of our container is the identifier for the main of our root
  // or component, which lives on our ExecPatchContainer. This is different from
  // our mainID which is the identifier of this instance in the main that
  // contains it.
  return mainExecPatchContainer_->identifier();
}

bool EvalContainerInstance::alwaysIncludeInEvaluationRunLoopHelper(void) const {
  // Components use the run loop dynamically, so do not need to be always
  // included.
  return false;
}

EvalBuiltinInstance* EvalContainerInstance::asBuiltinInstance(void) {
  return nullptr;
}

EvalContainerInstance* EvalContainerInstance::asContainerInstance(void) {
  return this;
}

bool EvalContainerInstance::hasChangedInputs(
    const FrameNumber frameNumber) const {
  return inputsLastChangedFrame_ >= frameNumber;
}

const std::shared_ptr<const ExecPatchContainer>& EvalContainerInstance::main(
    void) const {
  return mainExecPatchContainer_;
}

const std::shared_ptr<const ExecPatch>& EvalContainerInstance::mainExecPatch(
    void) const {
  return mainExecPatchContainer_->execPatch();
}

const std::shared_ptr<const ExecPatch>&
EvalContainerInstance::instanceExecPatch(void) const {
  if (!execComponentInstance_) {
    DEReportMustFix(
        "The instance ExecPatch is not set in the root and you should never try to access it in contexts where it would not be set.");
    // Return a null instance if execComponentInstance has not being set.
    static std::shared_ptr<const ExecPatch> nullInstanceExecPatch;
    return nullInstanceExecPatch;
  }
  return execComponentInstance_->instanceExecPatch();
}

const std::shared_ptr<const ExecComponentInstance>&
EvalContainerInstance::execComponentInstance(void) const {
  return execComponentInstance_;
}

void EvalContainerInstance::inputConnectionValueChanged(
    const EvalPort* input,
    const Loop& loop,
    const FrameNumber frameNumber) {
  EvalPatchInstance::inputConnectionValueChanged(input, loop, frameNumber);

  // Propagate change to the layer.
  if (evalLayerContainerInstance_) {
    evalLayerContainerInstance_->portValueChanged(
        input, loop, true, frameNumber);
  }
}

LoopCount EvalContainerInstance::evaluationLoopCount(void) const {
  // If this container is loopable, then it will be looped by the loop count.
  // If not, then it will only evaluate once.
  return usesInputLoopBehaviors() ? loopCount() : 1;
}

bool EvalContainerInstance::setLoopCount(
    const LoopCount loopCount,
    EvaluationObserver* const evaluationObserver,
    const FrameNumber frameNumber) {
  const bool changed = EvalPatchInstance::setLoopCount(
      loopCount, evaluationObserver, frameNumber);

  /// Respond when loop count changes.
  if (changed) {
    // If we have a layer instance, then notify it of change.
    if (evalLayerContainerInstance_) {
      evalLayerContainerInstance_->loopCountDidChangeOnFrame(frameNumber);
    }
  }

  return changed;
}

bool EvalContainerInstance::usesInputLoopBehaviors(void) const {
  return mainExecPatch()->usesInputLoopBehaviors;
}

void EvalContainerInstance::computeContainerRootLayerIDs(void) {
  // Defines the set of layer identifiers that should be remapped to refer to
  // the container itself.

  // These only matter when inside another container, so skip if the root.
  if (isRootContainerInstance_) {
    return;
  }

  // Initialize with all the root sublayer identifiers as the first enabled one
  // of these will be used as the container itself, so anything referring to
  // them should refer to the container.
  containerRootLayerIDs_ = main()->rootSublayerIDs();
  // Should include the identifier, for cases where we reference the container
  // we are in.
  containerRootLayerIDs_.insert(identifier());
  // Should include the identifier of the container, for old comps that may have
  // set this.
  containerRootLayerIDs_.insert(containerID());
}

const folly::F14FastSet<PatchID>& EvalContainerInstance::containerRootLayerIDs(
    void) const {
  return containerRootLayerIDs_;
}

EvalContainer* EvalContainerInstance::evalContainer(
    const LoopIndex loopIndex) const {
  if (loopIndex >= evalContainers_.size()) {
    return nullptr;
  }
  return evalContainers_.at(loopIndex).get();
}

LoopCount EvalContainerInstance::existingEvalContainerCount(void) const {
  return evalContainers_.size();
}

void EvalContainerInstance::ensureEvalContainersForLoopCount(
    const IStaticValueProvider* const compositionStaticValueManager,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber currentFrame,
    const bool forceBuildAllEvalContainers) {
  const LoopCount currentLoopCount = evaluationLoopCount();
  const size_t currentContainerCount = evalContainers_.size();

  // Track whether we need to build the eval containers. If we force build all
  // then we definitely do.
  bool shouldBuildEvalContainers = forceBuildAllEvalContainers;

  if (currentLoopCount == currentContainerCount) {
    // Loop count and container count agree, nothing to do.
  } else if (currentLoopCount < currentContainerCount) {
    // Call the remove callback on the observer on all the containers that will
    // be removed.
    if (builtinInstanceLifecycleObserver != nullptr) {
      for (LoopIndex loopIndex = currentLoopCount;
           loopIndex < currentContainerCount;
           ++loopIndex) {
        auto& evalContainer = evalContainers_.at(loopIndex);
        evalContainer->callObserverForBuiltinRemovalRecursively(
            builtinInstanceLifecycleObserver, currentFrame);
      }
    }
    // More containers than loops, so resize to drop extra containers.
    evalContainers_.resize(currentLoopCount);
  } else {
    // More loops than containers, so add containers.
    evalContainers_.reserve(currentLoopCount);
    for (LoopIndex loopIndex = currentContainerCount;
         loopIndex < currentLoopCount;
         ++loopIndex) {
      evalContainers_.push_back(makeEvalContainerForLoopIndex(
          loopIndex, compositionStaticValueManager, currentFrame));
    }
    // Mark that we need to build the new eval containers.
    shouldBuildEvalContainers = true;
  }

  // See if we have an eval layer for a *component* instance and pass loop count
  // along.
  auto* const evalLayerComponentInstance =
      dynamic_cast<EvalLayerComponentInstance*>(evalLayerContainerInstance_);
  if (evalLayerComponentInstance) {
    evalLayerComponentInstance->setContainerLoopCount(
        currentLoopCount, currentFrame);
  }

  if (shouldBuildEvalContainers) {
    // If we want to force build all eval containers then start at 0, otherwise
    // build from the current loop count.
    const LoopIndex startLoopIndex =
        forceBuildAllEvalContainers ? 0 : currentContainerCount;
    const auto* const componentStaticValueProvider =
        staticValueProvider(compositionStaticValueManager);
    for (LoopIndex loopIndex = startLoopIndex; loopIndex < currentLoopCount;
         ++loopIndex) {
      EvalTreeBuilder::buildEvalContainer(
          evalContainers_.at(loopIndex).get(),
          this,
          main(),
          componentStaticValueProvider,
          compositionStaticValueManager,
          compositionComponentByReferenceProvider,
          builtinInstanceLifecycleObserver,
          currentFrame);
    }

    // If we need to build EvalContainers, we may also need to build the
    // EvalContainerLayers. If we are force building, then this is part of
    // EvalTreeBuilder and the layers will be built after building the
    // containers, so skip in that case. Should only run when the loop count
    // increases during runtime.
    if (evalLayerComponentInstance && !forceBuildAllEvalContainers) {
      const auto& sublayers = main()->sublayers();
      for (LoopIndex loopIndex = startLoopIndex; loopIndex < currentLoopCount;
           ++loopIndex) {
        EvalTreeBuilder::buildEvalContainerLayers(
            evalContainers_.at(loopIndex).get(),
            sublayers,
            evalLayerComponentInstance->containerForLoopIndex(loopIndex),
            evalLayerComponentInstance,
            currentFrame);
      }
    }
  }
}

const IStaticValueProvider* const EvalContainerInstance::staticValueProvider(
    const IStaticValueProvider* const compositionStaticValueManager) const {
  // If the instance's main has a static value provider, use it (this will be
  // the case for external components), otherwise, we use the composition static
  // value manager as the static value provider.
  return main()->staticValueProvider().get() ?: compositionStaticValueManager;
}

bool EvalContainerInstance::canLoopSubpatch(const PatchID layerID) const {
  // Cannot loop if this component is loopable and the layer is a root layer
  // identifier, since that layer could be used in place of this component and
  // be looped outside.
  return !(isLoopable() && containerRootLayerIDs_.contains(layerID));
}

bool EvalContainerInstance::isVirtualSublayerID(const PatchID layerID) const {
  if (const auto& virtualSublayer =
          mainExecPatchContainer_->virtualSublayer()) {
    return virtualSublayer->identifier() == layerID;
  }
  return false;
}

void EvalContainerInstance::callObserverForBuiltinRemovalRecursively(
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber) {
  if (builtinInstanceLifecycleObserver == nullptr) {
    return;
  }

  // Recurse on all containers in this container instance.
  for (auto& evalContainer : evalContainers_) {
    evalContainer->callObserverForBuiltinRemovalRecursively(
        builtinInstanceLifecycleObserver, frameNumber);
  }
}

void EvalContainerInstance::setEvalLayerContainerInstance(
    EvalLayerContainerInstance* const instance) {
  evalLayerContainerInstance_ = instance;
}

void EvalContainerInstance::didRebuildEvalPorts(const FrameNumber frameNumber) {
  if (evalLayerContainerInstance_) {
    evalLayerContainerInstance_->evalPortsChanged(frameNumber);
  }
}

#pragma mark - Values

void EvalContainerInstance::recursivelyMarkChangedStaticPortsAsDirty(
    const folly::F14FastSet<PortID>& portIDs,
    const IStaticValueProvider* const compositionStaticValueManager,
    EvaluationObserver* const evaluationObserver,
    const FrameNumber frameNumber) {
  // Recurse on each container
  for (auto& container : evalContainers_) {
    container->recursivelyMarkChangedStaticPortsAsDirty(
        portIDs,
        this,
        compositionStaticValueManager,
        evaluationObserver,
        frameNumber);
  }
}

#pragma mark - Mutation

void EvalContainerInstance::updateMain(
    const std::shared_ptr<const ExecPatchContainer>& main,
    const FrameNumber frameNumber) {
  // If the main is the same, bail here to avoid invalidation.
  if (mainExecPatchContainer_ == main) {
    return;
  }

  auto oldMain = mainExecPatchContainer_;

  mainExecPatchContainer_ = main;

  // Update main ExecPatch.
  onMainExecPatchUpdated(
      mainExecPatchContainer_ ? mainExecPatchContainer_->execPatch() : nullptr,
      oldMain ? oldMain->execPatch() : nullptr,
      frameNumber);
}

void EvalContainerInstance::updateExecComponentInstance(
    const std::shared_ptr<const ExecComponentInstance>& execComponentInstance,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const compositionStaticValueProvider,
    const FrameNumber frameNumber,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers) {
  if (execComponentInstance_ != nullptr &&
      execComponentInstance_->identifier() !=
          execComponentInstance->identifier()) {
    DEReportMustFix(
        "You should never update an instance with a completely different execComponentInstance.");
  }

  if (execComponentInstance_ == execComponentInstance) {
    return;
  }

  auto oldExecComponentInstance = execComponentInstance_;
  execComponentInstance_ = execComponentInstance;

  // Update container root layer ids.
  computeContainerRootLayerIDs();

  onInstanceExecPatchUpdated(
      execComponentInstance_ ? execComponentInstance_->instanceExecPatch()
                             : nullptr,
      oldExecComponentInstance ? oldExecComponentInstance->instanceExecPatch()
                               : nullptr,
      containerInstance,
      container,
      containerInstance->staticValueProvider(compositionStaticValueProvider),
      frameNumber,
      patchesThatNeedEvalPortPointers);
}

void EvalContainerInstance::onMainExecPatchUpdated(
    const std::shared_ptr<const ExecPatch>& newMainExecPatch,
    const std::shared_ptr<const ExecPatch>& oldMainExecPatch,
    const FrameNumber frameNumber) {
  EvalPatchInstance::onMainExecPatchUpdated(
      newMainExecPatch, oldMainExecPatch, frameNumber);

  // Update whether we have changed inputs.
  bool hasChangedInputs = false;
  const auto& newInputs = newMainExecPatch->inputs();
  if (inputsLastChangedFrame_ == frameNumber) {
    // If already known to have changed (such as first time seen), then nothing
    // to do here.
  } else if (oldMainExecPatch == nullptr) {
    // If no old patch, then true only if new patch has inputs.
    hasChangedInputs = !newInputs.empty();
  } else if (newInputs.size() != oldMainExecPatch->inputs().size()) {
    // Size difference, so inputs definitely added or removed.
    hasChangedInputs = true;
  } else {
    // Both have the same number of inputs, so check equality of all ports.
    hasChangedInputs = !std::equal(
        newInputs.begin(), newInputs.end(), oldMainExecPatch->inputs().begin());
  }
  if (hasChangedInputs) {
    inputsLastChangedFrame_ = frameNumber;
  }
}

void EvalContainerInstance::onInstanceExecPatchUpdated(
    const std::shared_ptr<const ExecPatch>& newInstanceExecPatch,
    const std::shared_ptr<const ExecPatch>& oldInstanceExecPatch,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    const FrameNumber frameNumber,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers) {
  EvalPatchInstance::onInstanceExecPatchUpdated(
      newInstanceExecPatch,
      oldInstanceExecPatch,
      containerInstance,
      container,
      staticValueProvider,
      frameNumber,
      patchesThatNeedEvalPortPointers);
}

std::unique_ptr<EvalContainer>
EvalContainerInstance::makeEvalContainerForLoopIndex(
    const LoopIndex loopIndex,
    const IStaticValueProvider* const compositionStaticValueManager,
    const FrameNumber currentFrame) {
  // The root is a special case where it will not have an execComponentInstance_
  // (because it does not exist in another container) and it will not have a
  // parentPatchIndexPath_ (because it has no parent container). If we are not
  // in a root, then we want to grab the identifier off of the
  // instanceExecPatch() as that is the instance identifier in the main
  // container that holds this container instance and then use that and the
  // parentPatchIndexPath_ to form a child PatchIndexPath.
  const PatchID patchID =
      execComponentInstance_ ? instanceExecPatch()->identifier : IDInvalid;
  PatchIndexPath childPath = parentPatchIndexPath_.has_value()
      ? parentPatchIndexPath_->child(patchID, loopIndex)
      : emptyPatchIndexPath();

  return std::make_unique<EvalContainer>(
      currentFrame,
      mainExecPatch(),
      std::move(childPath),
      this,
      staticValueProvider(compositionStaticValueManager));
}
} // namespace diamond::engine
