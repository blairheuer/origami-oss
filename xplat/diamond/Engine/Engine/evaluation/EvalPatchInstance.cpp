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

#include "EvalPatchInstance.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/LayerValueUtils.h>
#include "../core/IStaticValueProvider.h"
#include "../execution/ExecPatchContainer.h"
#include "EvalBuiltinInstance.h"
#include "EvalContainer.h"
#include "EvalContainerInstance.h"
#include "EvalContainerRunLoop.h"
#include "EvaluationObserver.h"

namespace diamond::engine {
EvalPatchInstance::EvalPatchInstance(
    const FrameNumber currentFrame,
    EvalContainerRunLoop* const runLoop,
    ExecPatchEvaluationPriority evaluationPriority)
    : runLoop_(runLoop),
      evaluationPriority_(evaluationPriority),
      loopCountLastChangedFrame_(currentFrame),
      inputLastDirtyFrame_(currentFrame),
      mainLastChangedFrame_(currentFrame) {}

EvalPatchInstance::~EvalPatchInstance() = default;

static void linkupEvalPortVec(
    folly::fbvector<EvalPort>& evalPorts,
    const EvalPortLookup& portLookup) {
  // Note that while *usually* inputs can have "readsFrom" and outputs have
  // "writesTo", there are cases where that is reversed. For the
  // containerInputOutputPlaceholder_ patch, the inputs are read from and the
  // outputs are written to.

  for (auto& port : evalPorts) {
    folly::fbvector<EvalPort*> writesTo;
    const auto& execWritesTo = port.execPort()->writesTo();
    writesTo.reserve(execWritesTo.size());

    for (const auto& writesToExecPort : execWritesTo) {
      if (auto* const writesToEvalPort = portLookup(writesToExecPort)) {
        writesTo.push_back({writesToEvalPort});
      } else {
        DEReportMustFix("Unable to find EvalPort for writesTo");
      }
    }
    port.setWritesTo(std::move(writesTo));

    bool setReadsFrom = false;
    if (auto* const readsFromExec = port.execPort()->rawReadsFrom()) {
      if (auto* const readsFromEval = portLookup(readsFromExec)) {
        port.setRawReadsFrom(readsFromEval);
        setReadsFrom = true;
      } else {
        DEReportMustFix("Unable to find EvalPort for readsFrom");
      }
    }
    if (!setReadsFrom) {
      port.setRawReadsFrom(nullptr);
    }
  }
}

void EvalPatchInstance::linkupEvalPorts(const EvalPortLookup& portLookup) {
  linkupEvalPortVec(inputs_, portLookup);
  linkupEvalPortVec(outputs_, portLookup);
}

/// Copies the static value from the static value provider to the port.
static void copyStaticValueToPort(
    EvalPort& port,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    const FrameNumber frameNumber) {
  const ExecPort* const execPort = port.execPort();
  const auto loop =
      staticValueProvider->readOptionalStaticValue(execPort->identifier());
  // No evaluation observer ever needed here, static value in editor.
  EvaluationObserver* const evaluationObserver = nullptr;
  if (!loop.has_value()) {
    // No static value set, so make sure this is set to use the default value.
    port.resetToDefault(frameNumber, evaluationObserver);
  } else if (execPort->isLayerValuePort()) {
    Loop rewrittenLoop = remapStaticLayerLoopForContainer(
        *loop,
        container->patchIndexPath(),
        containerInstance->containerRootLayerIDs(),
        containerInstance->isLoopable());
    port.writeLoop(std::move(rewrittenLoop), frameNumber, evaluationObserver);
  } else {
    port.writeLoop(*loop, frameNumber, evaluationObserver);
  }
}

void EvalPatchInstance::markEvalPortsAsDirtyFromEditorStaticValuesChange(
    const folly::F14FastSet<PortID>& portIDs,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const compositionStaticValueManager,
    EvaluationObserver* const containerEvaluationObserver,
    const FrameNumber frameNumber) {
  const IStaticValueProvider* staticValueProvider = nullptr;
  bool portWasDirty = false;
  for (auto& port : inputs_) {
    const PortID portID = port.execPort()->identifier();
    if (portIDs.contains(portID)) {
      // Note that because this is an input port, we don't visit the
      // "writesTo" ports and mark them as dirty too, because an input
      // port shouldn't have connections they write to (only read from)
      if (staticValueProvider == nullptr) {
        staticValueProvider = containerInstance->staticValueProvider(
            compositionStaticValueManager);
      }
      copyStaticValueToPort(
          port, containerInstance, container, staticValueProvider, frameNumber);
      if (containerEvaluationObserver) {
        containerEvaluationObserver->recordLoopChangeForPortAndDownstreamPorts(
            &port);
      }
      portWasDirty = true;
    }
  }
  // NOTE: We don't go through output ports because only inputs can have static
  // values
  if (portWasDirty) {
    setInputLastDirtyFrame(frameNumber);
  }
}

#pragma mark - Properties

const ExecPatchEvaluationPriority& EvalPatchInstance::evaluationPriority(
    void) const {
  return evaluationPriority_;
}

void EvalPatchInstance::inputConnectionValueChanged(
    const EvalPort* input,
    const Loop& loop,
    const FrameNumber frameNumber) {
  setInputLastDirtyFrame(frameNumber);

  // If we have a cached loop count, we might need to update it or invalidate it
  if (cachedMaxInputLoopSizePortID_ != 0 &&
      input->execPort()->doesLoopPatch()) {
    if (loop.size() > cachedMaxInputLoopSize_) {
      // Yep, this is a new max loop count. Update the cache
      cachedMaxInputLoopSize_ = loop.size();
      cachedMaxInputLoopSizePortID_ = input->execPort()->identifier();
      loopCountLastChangedFrame_ = frameNumber;
      loopCountNeedsToBeComputed_ = true;
    } else if (
        loop.size() < cachedMaxInputLoopSize_ &&
        input->execPort()->identifier() == cachedMaxInputLoopSizePortID_) {
      // The loop that used to be the max has now shrunk, so our cache is
      // invalid. We will need to recompute next time it is asked for
      cachedMaxInputLoopSizePortID_ = 0;
      loopCountNeedsToBeComputed_ = true;
    }
  }
}

bool EvalPatchInstance::isLoopable(void) const {
  return mainExecPatch()->isLoopable;
}

bool EvalPatchInstance::setLoopCount(
    const LoopCount loopCount,
    EvaluationObserver* const evaluationObserver,
    const FrameNumber currentFrame) {
  // Clear that this needs to be computed, even if it doesn't change, since it
  // might have been recomputed to be the same thing again.
  loopCountNeedsToBeComputed_ = false;

  if (loopCount_ == loopCount) {
    return false;
  }

  loopCount_ = loopCount;
  loopCountLastChangedFrame_ = currentFrame;

  if (evaluationObserver) {
    evaluationObserver->recordPatchLoopCountChange(
        identifier(), evaluationLoopCount());
  }

  return true;
}

LoopCount EvalPatchInstance::loopCount(void) const {
  return loopCount_;
}

bool EvalPatchInstance::loopCountNeedsToBeComputed(void) const {
  // We always have to compute the loop count when this is looped by a virtual
  // sublayer or if the flag has been set because the loop count was
  // invalidated.
  return isLoopedByVirtualSublayer_ || loopCountNeedsToBeComputed_;
}

LoopCount EvalPatchInstance::evaluationLoopCount(void) const {
  // By default, the evaluationLoopCount() is the same as loopCount().
  return loopCount_;
}

void EvalPatchInstance::invalidateLoopCount(void) {
  loopCountNeedsToBeComputed_ = true;
}

LoopCount EvalPatchInstance::maxInputLoopSize(void) const {
  if (cachedMaxInputLoopSizePortID_ != 0) {
    // The loop count is cached
    return cachedMaxInputLoopSize_;
  }

  // If we reach this point, we need to determine the loop count based on the
  // loops on inputs.
  LoopCount maxLoopCount = 1;
  // We track which port had the max loop count, so we can invalidate the cache
  // efficiently. If there are no inputs with a loop, then this might remain ID
  // 1, which is still a flag that the cache is valid
  PortID maxLoopCountPortID = 1;
  for (const auto& input : inputs()) {
    if (input.execPort()->hasStaticValue()) {
      // Static values are always loop count 1, so no need to actually read the
      // value
      continue;
    }
    // Only factor in the loop count of this port if it does loop the patch.
    // This should be true for all builtins, but only some ports on components.
    if (input.execPort()->doesLoopPatch()) {
      const Loop& loop = input.readLoop();
      if (loop.size() > maxLoopCount) {
        maxLoopCount = loop.size();
        maxLoopCountPortID = input.execPort()->identifier();
      }
    }
  }
  maxLoopCount = std::min(maxLoopCount, LoopMaxCount);

  // Cache the value
  cachedMaxInputLoopSizePortID_ = maxLoopCountPortID;
  cachedMaxInputLoopSize_ = maxLoopCount;

  return cachedMaxInputLoopSize_;
}

bool EvalPatchInstance::loopCountHasChanged(
    const FrameNumber currentFrame) const {
  return loopCountLastChangedFrame_ >= currentFrame;
}

void EvalPatchInstance::setIsLoopedByVirtualSublayer(
    const bool isLoopedByVirtualSublayer,
    const FrameNumber currentFrame) {
  // Skip if unchanged.
  if (isLoopedByVirtualSublayer_ == isLoopedByVirtualSublayer) {
    return;
  }

  // Will be looped by virtual sublayer, so schedule always before setting
  // member variable, so it will be allowed to change.
  if (isLoopedByVirtualSublayer) {
    keepScheduledOnRunLoop(true, currentFrame);
  }

  isLoopedByVirtualSublayer_ = isLoopedByVirtualSublayer;

  // No longer looped by virtual subalyer, so stop scheduling always after
  // setting member variable, so it will be allowed to change.
  if (!isLoopedByVirtualSublayer_) {
    keepScheduledOnRunLoop(false, currentFrame);
  }
}

bool EvalPatchInstance::isLoopedByVirtualSublayer(void) const {
  return isLoopedByVirtualSublayer_;
}

inline static EvalPort* portWithTag(
    folly::fbvector<EvalPort>& ports,
    PortTag tag) {
  auto* it = std::find_if(ports.begin(), ports.end(), [tag](const auto& port) {
    return port.tag() == tag;
  });
  return it != ports.end() ? &*it : nullptr;
}

inline static const EvalPort* constPortWithTag(
    const folly::fbvector<EvalPort>& ports,
    PortTag tag) {
  const auto* const it =
      std::find_if(ports.cbegin(), ports.cend(), [tag](const auto& port) {
        return port.tag() == tag;
      });
  return it != ports.cend() ? &*it : nullptr;
}

EvalPort* EvalPatchInstance::inputPortWithTag(const PortTag tag) {
  return portWithTag(inputs_, tag);
}

const EvalPort* EvalPatchInstance::inputPortWithTag(const PortTag tag) const {
  return constPortWithTag(inputs_, tag);
}

EvalPort* EvalPatchInstance::outputPortWithTag(const PortTag tag) {
  return portWithTag(outputs_, tag);
}

const EvalPort* EvalPatchInstance::outputPortWithTag(const PortTag tag) const {
  return constPortWithTag(outputs_, tag);
}

static EvalPort* portWithIdentifier(
    folly::fbvector<EvalPort>& ports,
    PortID identifier) {
  auto* it =
      std::find_if(ports.begin(), ports.end(), [identifier](const auto& port) {
        return port.execPort()->identifier() == identifier;
      });
  return it != ports.end() ? &*it : nullptr;
}

EvalPort* EvalPatchInstance::portWithIdentifer(
    const PortID identifier,
    bool isInput) {
  if (isInput) {
    return portWithIdentifier(inputs_, identifier);
  } else {
    return portWithIdentifier(outputs_, identifier);
  }
}

folly::fbvector<EvalPort>& EvalPatchInstance::inputs(void) {
  return inputs_;
}

const folly::fbvector<EvalPort>& EvalPatchInstance::inputs(void) const {
  return inputs_;
}

folly::fbvector<EvalPort>& EvalPatchInstance::outputs(void) {
  return outputs_;
}

const folly::fbvector<EvalPort>& EvalPatchInstance::outputs(void) const {
  return outputs_;
}

void EvalPatchInstance::rebuildEvalPorts(
    folly::fbvector<EvalPort>& evalPorts,
    const folly::fbvector<ExecPort>& execPorts,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    const FrameNumber frameNumber,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers) {
  // Store the old eval ports and reset to prepare for new eval ports.
  const folly::fbvector<EvalPort> oldEvalPorts = std::exchange(evalPorts, {});
  evalPorts.reserve(execPorts.size());

  bool thisPatchNeedsEvalPortPointers = false;
  for (const auto& newExecPort : execPorts) {
    if (patchesThatNeedEvalPortPointers) {
      // If this port has a connection, then we need to tell our parent to link
      // up our new EvalPort and their EvalPort.
      const auto* const sourcePort = newExecPort.sourcePort();
      if (sourcePort->identifier() != newExecPort.identifier()) {
        patchesThatNeedEvalPortPointers->insert(sourcePort->patchID());
        thisPatchNeedsEvalPortPointers = true;
      }

      // Add connections that are downstream of this port
      if (!sourcePort->writesTo().empty()) {
        for (const auto& writesTo : sourcePort->writesTo()) {
          patchesThatNeedEvalPortPointers->insert(writesTo->patchID());
        }
        thisPatchNeedsEvalPortPointers = true;
      }
    }

    const PortID inputPortID = newExecPort.identifier();

    const EvalPort* oldEvalPort = nullptr;
    for (const auto& oldEval : oldEvalPorts) {
      if (oldEval.execPort()->identifier() == inputPortID) {
        oldEvalPort = &oldEval;
        break;
      }
    }

    if (oldEvalPort) {
      evalPorts.emplace_back(&newExecPort, this, oldEvalPort);
      auto& newEvalPort = evalPorts.back();

      const auto& oldExecPort = *oldEvalPort->execPort();

      // If the port is reading from a different source, then a connection has
      // changed and the value we are reading may have changed, so we should
      // mark it as dirty.
      if (newExecPort.readsFromID() != oldExecPort.readsFromID()) {
        newEvalPort.markAsDirty(frameNumber);
        continue;
      }

      // If whether the port is handled by a virtual sublayer has changed, then
      // the value could change to/from being read dynamic/static, so we should
      // mark it as dirty.
      if (newExecPort.virtualPortID() != oldExecPort.virtualPortID()) {
        newEvalPort.markAsDirty(frameNumber);
        continue;
      }

      // If the port type has changed, then we may cast the value differently,
      // so we should mark as dirty.
      if (oldExecPort.typeInfo() != newExecPort.typeInfo()) {
        newEvalPort.markAsDirty(frameNumber);
        continue;
      }

      // If we are using the default value and it has changed, then we need to
      // mark it as dirty.
      if (newEvalPort.usingDefaultValue() &&
          oldExecPort.defaultValue() != newExecPort.defaultValue()) {
        newEvalPort.markAsDirty(frameNumber);
        continue;
      }
    } else {
      // Create from scratch
      auto& newEvalPort =
          evalPorts.emplace_back(&newExecPort, this, frameNumber);

      // Set static value if static
      if (newExecPort.hasStaticValue()) {
        copyStaticValueToPort(
            newEvalPort,
            containerInstance,
            container,
            staticValueProvider,
            frameNumber);
      }
    }
  }

  // Let anything react to the fact that ports have changed (and the pointers
  // for them may have changed).
  didRebuildEvalPorts(frameNumber);

  // Finally, add this patch, if desired.
  if (thisPatchNeedsEvalPortPointers && patchesThatNeedEvalPortPointers) {
    patchesThatNeedEvalPortPointers->insert(identifier());
  }
}

void EvalPatchInstance::onMainExecPatchUpdated(
    const std::shared_ptr<const ExecPatch>& newMainExecPatch,
    const std::shared_ptr<const ExecPatch>& oldMainExecPatch,
    const FrameNumber frameNumber) {
  // Mark that main has been updated.
  mainLastChangedFrame_ = frameNumber;
}

void EvalPatchInstance::onInstanceExecPatchUpdated(
    const std::shared_ptr<const ExecPatch>& newInstanceExecPatch,
    const std::shared_ptr<const ExecPatch>& oldInstanceExecPatch,
    const EvalContainerInstance* const containerInstance,
    const EvalContainer* const container,
    const IStaticValueProvider* const staticValueProvider,
    const FrameNumber frameNumber,
    folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers) {
  if (newInstanceExecPatch) {
    rebuildEvalPorts(
        inputs_,
        newInstanceExecPatch->inputs(),
        containerInstance,
        container,
        staticValueProvider,
        frameNumber,
        patchesThatNeedEvalPortPointers);
    rebuildEvalPorts(
        outputs_,
        newInstanceExecPatch->outputs(),
        containerInstance,
        container,
        staticValueProvider,
        frameNumber,
        patchesThatNeedEvalPortPointers);

    // Make sure that evaluation priority is updated.
    evaluationPriority_ = newInstanceExecPatch->evaluationPriority;
  }

  // Check if any inputs should mark us as dirty
  for (const auto& newEvalPort : inputs_) {
    if (newEvalPort.isDirty(frameNumber)) {
      setInputLastDirtyFrame(frameNumber);
      break;
    }
  }

  // Clear the cache of loop sizes based on these ports
  cachedMaxInputLoopSizePortID_ = 0;
  loopCountNeedsToBeComputed_ = true;
}

bool EvalPatchInstance::mainHasBeenUpdated(
    const FrameNumber frameNumber) const {
  return mainLastChangedFrame_ >= frameNumber;
}

bool EvalPatchInstance::inputIsDirtyOrMainHasChanged(
    const FrameNumber currentFrame) const {
  return inputLastDirtyFrame_ >= currentFrame ||
      mainLastChangedFrame_ >= currentFrame;
}

EvalPatchInstance* EvalPatchInstance::nextPatchInEvaluationOrder(void) const {
  return nextPatchInEvaluationOrder_;
}

void EvalPatchInstance::setNextPatchInEvaluationOrder(EvalPatchInstance* next) {
  nextPatchInEvaluationOrder_ = next;
}

bool EvalPatchInstance::alwaysIncludeInEvaluationRunLoop(void) const {
  // If this instance wants to be kept scheduled on the run loop, then treat
  // as always scheduled.
  if (keepScheduledOnRunLoop_) {
    return true;
  }

  // Defer to the derived class helper method.
  return alwaysIncludeInEvaluationRunLoopHelper();
}

FrameNumber EvalPatchInstance::mainLastChangedFrame(void) const {
  return mainLastChangedFrame_;
}

void EvalPatchInstance::scheduleOnRunLoop(const FrameNumber frameNumber) {
  if (alwaysIncludeInEvaluationRunLoop()) {
    // Do not schedule if always included already.
    return;
  } else if (runLoop_ != nullptr) {
    // Schedule on run loop if not already scheduled this frame another way
    if (runLoopLastScheduledFrame_ < frameNumber) {
      runLoopLastScheduledFrame_ = frameNumber;
      runLoop_->scheduleChildInstance(this, frameNumber);
    }
  } else {
    DEReportMustFix(
        "Attempted to schedule patch instance that is not on a runloop.");
  }
}

void EvalPatchInstance::scheduleOnRunLoopNextFrame(
    const FrameNumber frameNumber) {
  if (alwaysIncludeInEvaluationRunLoop()) {
    // Do not schedule if always included already.
    return;
  } else if (runLoop_ != nullptr) {
    // Schedule on NEXT run loop if not already scheduled NEXT frame another way
    const FrameNumber nextFrameNumber = frameNumber + 1;
    if (runLoopLastScheduledFrame_ < nextFrameNumber) {
      runLoopLastScheduledFrame_ = nextFrameNumber;
      runLoop_->scheduleChildInstanceNextFrame(this);
    }
  } else {
    DEReportMustFix(
        "Attempted to schedule patch instance that is not on a runloop.");
  }
}

void EvalPatchInstance::keepScheduledOnRunLoop(
    const bool keepScheduled,
    const FrameNumber currentFrame) {
  // If this is looped by a virtual sublayer, we will have scheduled it to
  // always run, so ignore any other requests so that it will not be changed
  // unless we are no longer looped by a virtual sublayer.
  if (isLoopedByVirtualSublayer_) {
    return;
  }

  // Skip if already in the desired state.
  if (keepScheduled == keepScheduledOnRunLoop_) {
    return;
  }

  keepScheduledOnRunLoop_ = keepScheduled;

  if (alwaysIncludeInEvaluationRunLoopHelper()) {
    // This is already always included always so do not try to add it again.
  } else if (runLoop_ != nullptr) {
    if (keepScheduledOnRunLoop_) {
      runLoop_->startManualAlwaysScheduleChildInstance(this, currentFrame);
    } else {
      runLoop_->stopManualAlwaysScheduleChildInstance(this);
    }
  } else {
    DEReportMustFix(
        "Attempted to schedule patch instance that is not on a runloop.");
  }
}

void EvalPatchInstance::setInputLastDirtyFrame(const FrameNumber frameNumber) {
  if (inputLastDirtyFrame_ < frameNumber) {
    inputLastDirtyFrame_ = frameNumber;

    // Inputs have changed, so schedule this patch for evaluation on run loop.
    scheduleOnRunLoop(frameNumber);
  }
}
} // namespace diamond::engine
