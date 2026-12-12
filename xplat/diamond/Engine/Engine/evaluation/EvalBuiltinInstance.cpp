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

#include "EvalBuiltinInstance.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Set.h>
#include "../builtins/BuiltinRegistry.h"
#include "../builtins/PatchState.h"
#include "../builtins/prototype.h"
#include "../execution/ExecPatchContainer.h"
#include "EvalContainerInstance.h"
#include "EvalContainerRunLoop.h"

namespace diamond::engine {
EvalBuiltinInstance::EvalBuiltinInstance(
    const std::shared_ptr<const ExecPatch>& mainExecPatch,
    const PatchPrototype* const patchPrototype,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    const FrameNumber currentFrame,
    EvalContainerRunLoop* const runLoop)
    : EvalPatchInstance(
          currentFrame,
          runLoop,
          mainExecPatch->evaluationPriority),
      patchPrototype_(patchPrototype) {
  updateMain(
      mainExecPatch,
      containerInstance,
      container,
      staticValueProvider,
      currentFrame,
      nullptr);

  if (patchPrototype_) {
    // Create patch states, if needed.
    if (patchPrototype_->usesState()) {
      resizePatchStates();
    }

    // Make sure that this is always scheduled on the first frame, if needed.
    scheduleOnRunLoop(currentFrame);
  }
}

#pragma mark - Properties

EvalBuiltinInstance* EvalBuiltinInstance::asBuiltinInstance(void) {
  return this;
}

EvalContainerInstance* EvalBuiltinInstance::asContainerInstance(void) {
  return nullptr;
}

PatchID EvalBuiltinInstance::identifier(void) const {
  // For builtins, the main exec patch is a denormalized copy of the patch in
  // the container in which it exists, so we can use its identifier as the
  // mainID.
  return mainExecPatch_->identifier;
}

bool EvalBuiltinInstance::alwaysIncludeInEvaluationRunLoopHelper(void) const {
  // Note: EvalContainers use an EvalBuiltinInstance as a proxy for
  // inputs/outputs but that does not have a patchPrototype_ and for now should
  // just always be included in evaluation so it does not try to to schedule
  // itself.
  if (patchPrototype_ == nullptr) {
    return true;
  }

  return patchPrototype_->evaluationCondition() ==
      PatchEvaluationCondition::Always;
}

const std::shared_ptr<const ExecPatch>& EvalBuiltinInstance::mainExecPatch(
    void) const {
  return mainExecPatch_;
}

const std::shared_ptr<const ExecPatch>& EvalBuiltinInstance::instanceExecPatch(
    void) const {
  // NOTE: For builtins, the main ExecPatch is currently a denormalized
  // instance so we use it for both.
  return mainExecPatch_;
}

Builtin EvalBuiltinInstance::builtin(void) const {
  return mainExecPatch_ ? mainExecPatch_->builtin : Builtin::DO_NOTHING;
}

const PatchPrototype* const EvalBuiltinInstance::patchPrototype(void) const {
  return patchPrototype_;
}

void EvalBuiltinInstance::inputConnectionValueChanged(
    const EvalPort* input,
    const Loop& loop,
    const FrameNumber frameNumber) {
  EvalPatchInstance::inputConnectionValueChanged(input, loop, frameNumber);

  // Propagate change to the layer.
  if (evalLayerBuiltinInstance_) {
    evalLayerBuiltinInstance_->portValueChanged(input, loop, true, frameNumber);
  }
}

bool EvalBuiltinInstance::providesDataChannelConnection(void) const {
  return patchPrototype_ ? patchPrototype_->providesDataChannelConnection()
                         : false;
}

#pragma mark - Observed Events

void EvalBuiltinInstance::enumerateObservedEvents(
    const std::function<void(const PatchObservedEvent observedEvent)>& callback)
    const {
  if (patchPrototype_) {
    patchPrototype_->enumerateObservedEvents(callback);
  }
}

bool EvalBuiltinInstance::observesEvent(
    const PatchObservedEvent observedEvent) const {
  if (patchPrototype_) {
    return patchPrototype_->observesEvent(observedEvent);
  }
  return false;
}

#pragma mark - State

PatchState* EvalBuiltinInstance::patchStateForLoopIndex(
    const LoopIndex loopIndex) const {
  // If this patch does not support state, then nothing to do.
  if (!patchPrototype_ || !patchPrototype_->usesState()) {
    return nullptr;
  }

  // Make sure that we have a patch state for this loop index.
  if (loopIndex >= patchStatesByLoopIndex_.size()) {
    DEReportMustFix("Attempted to get PatchState for unavailable LoopIndex.");
    return nullptr;
  }

  // Return the stored patch state for this loop index.
  return patchStatesByLoopIndex_.at(loopIndex).get();
}

bool EvalBuiltinInstance::setLoopCount(
    const LoopCount loopCount,
    EvaluationObserver* const evaluationObserver,
    const FrameNumber frameNumber) {
  const bool changed = EvalPatchInstance::setLoopCount(
      loopCount, evaluationObserver, frameNumber);

  /// Respond when loop count changes.
  if (changed) {
    // Update patch states to reflect loop count, if this patch uses state.
    if (patchPrototype_ && patchPrototype_->usesState()) {
      resizePatchStates();
    }
    // If we have a layer instance, then notify it of change.
    if (evalLayerBuiltinInstance_) {
      evalLayerBuiltinInstance_->loopCountDidChangeOnFrame(frameNumber);
    }
  }

  return changed;
}

void EvalBuiltinInstance::resizePatchStates(void) {
  const size_t desiredCount = (size_t)loopCount();
  const size_t currentCount = patchStatesByLoopIndex_.size();
  if (currentCount == desiredCount) {
    // Same size, we're good
  } else if (currentCount > desiredCount) {
    // We had more, so resize down to new count to release extra states
    patchStatesByLoopIndex_.resize(desiredCount);
  } else { // currentStateCount < loopCount
    // We had less, so resize up, adding initial states.
    patchStatesByLoopIndex_.reserve(desiredCount);
    for (LoopCount count = currentCount; count < desiredCount; count++) {
      patchStatesByLoopIndex_.push_back(patchPrototype_->initialState());
    }
  }
}

#pragma mark - Mutation

void EvalBuiltinInstance::updateMain(
    const std::shared_ptr<const ExecPatch>& mainExecPatch,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    const FrameNumber frameNumber,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers) {
  // If the main ExecPatch is the same, bail here to avoid invalidation.
  if (mainExecPatch_ == mainExecPatch) {
    return;
  }

  auto oldMainExecPatch = mainExecPatch_;
  mainExecPatch_ = mainExecPatch;

  onMainExecPatchUpdated(mainExecPatch_, oldMainExecPatch, frameNumber);
  // The main is the instance for builtins, so call both on updated methods.
  onInstanceExecPatchUpdated(
      mainExecPatch_,
      oldMainExecPatch,
      containerInstance,
      container,
      staticValueProvider,
      frameNumber,
      patchesThatNeedEvalPortPointers);
}

void EvalBuiltinInstance::onMainExecPatchUpdated(
    const std::shared_ptr<const ExecPatch>& newMainExecPatch,
    const std::shared_ptr<const ExecPatch>& oldMainExecPatch,
    const FrameNumber frameNumber) {
  EvalPatchInstance::onMainExecPatchUpdated(
      newMainExecPatch, oldMainExecPatch, frameNumber);

  // Check if any changes to the main ExecPatch should force evaluation.
  bool forceEvaluate = false;
  if (oldMainExecPatch == nullptr || newMainExecPatch == nullptr) {
    // Avoid further comparison if old main or new main are nil, but mark
    // as needing evaluate if different.
    forceEvaluate = oldMainExecPatch != newMainExecPatch;
  } else {
    // Has oldMainExecPatch and newMainExecPatch

    // Check change inputs for variable inputs
    if (oldMainExecPatch->variableInputCount ||
        newMainExecPatch->variableInputCount) {
      const auto& oldInputs = oldMainExecPatch->inputs();
      const auto& newInputs = newMainExecPatch->inputs();
      if (oldInputs.size() != newInputs.size()) {
        // Input count changed
        forceEvaluate = true;
      } else if (!std::equal(
                     oldInputs.begin(),
                     oldInputs.end(),
                     newInputs.begin(),
                     newInputs.end(),
                     [](const ExecPort& a, const ExecPort& b) {
                       return a.identifier() == b.identifier();
                     })) {
        // Input order changed
        forceEvaluate = true;
      }
    }

    // Check change outputs for variable outputs
    if (oldMainExecPatch->variableOutputCount ||
        newMainExecPatch->variableOutputCount) {
      if (oldMainExecPatch->outputs().size() !=
          newMainExecPatch->outputs().size()) {
        // Output count changed, cannot reorder outputs currently.
        forceEvaluate = true;
      }
    }
  }

  if (forceEvaluate) {
    scheduleOnRunLoop(frameNumber);
  }
}

void EvalBuiltinInstance::setEvalLayerBuiltinInstance(
    EvalLayerBuiltinInstance* const instance) {
  evalLayerBuiltinInstance_ = instance;
}

void EvalBuiltinInstance::didRebuildEvalPorts(const FrameNumber frameNumber) {
  if (evalLayerBuiltinInstance_) {
    evalLayerBuiltinInstance_->evalPortsChanged(frameNumber);
  }
}
} // namespace diamond::engine
