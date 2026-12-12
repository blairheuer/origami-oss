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

#include "EvaluationObserver.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/current_time.h>
#include <folly/MapUtil.h>
#include "../execution/ExecPatchContainer.h"
#include "../execution/ExecPatchInstance.h"
#include "../renderer/IRenderStateProvider.h"
#include "EvalContainer.h"
#include "EvalContainerInstance.h"

namespace diamond::engine {
EvaluationObserver::EvaluationObserver(
    PatchIndexPath instancePath,
    const LoopIndex loopIndex)
    : instancePath_(std::move(instancePath)), loopIndex_(loopIndex) {
  // Call reset to make sure new is the same as reseting.
  reset();
}

void EvaluationObserver::reset(void) {
  // Make sure we collect all current values and full loops when reset.
  collectCurrentValues_ = true;
  collectFullLoops_ = true;
  collectPatchLoopCounts_ = true;
  collectLayerLoopCounts_ = true;
}

void EvaluationObserver::recordLoopChangeForPortAndDownstreamPorts(
    const EvalPort* port) {
  const Loop& loopValue = port->readLoop();
  recordLoopChange(port, loopValue, nullptr);

  // Update our writes to as well
  const TypeInfo* sourceTypeInfo = &port->execPort()->typeInfo();
  for (const auto* writesToEvalPort : port->writesTo()) {
    // Call helper with additional source type info for this original port for
    // casting.
    recordLoopChangeForPortAndDownstreamPortsHelper(
        writesToEvalPort, loopValue, sourceTypeInfo);
  }
}

void EvaluationObserver::setFullLoopPortIDs(
    const folly::F14FastSet<PortID>& fullLoopPortIDs) {
  if (fullLoopPortIDs_ == fullLoopPortIDs) {
    return;
  }

  fullLoopPortIDs_ = fullLoopPortIDs;
  collectFullLoops_ = true;
}

bool EvaluationObserver::isObservingContainer(
    const EvalContainer* const container) const {
  return container && container->patchIndexPath() == instancePath_;
}

bool EvaluationObserver::collectNeedsToBeCalled(void) const {
  return collectFullLoops_ || collectCurrentValues_ ||
      collectPatchLoopCounts_ || collectLayerLoopCounts_;
}

void EvaluationObserver::collect(
    const EvalContainerInstance* const instance,
    const EvalContainer* const container,
    const IRenderStateProvider* const renderStateProvider,
    const bool containerMainHasBeenUpdated) {
  if (!containerMainHasBeenUpdated && !collectCurrentValues_ &&
      !collectFullLoops_ && !collectPatchLoopCounts_ &&
      !collectLayerLoopCounts_) {
    DEReportMustFix(
        "Should not call EvaluationObserver::collect when nothing to collect.");
    return;
  }

  // These have to be collected when the container main has been updated.
  const bool collectCurrentValues =
      std::exchange(collectCurrentValues_, false) ||
      containerMainHasBeenUpdated;
  const bool collectFullLoops =
      std::exchange(collectFullLoops_, false) || containerMainHasBeenUpdated;

  // These have to be updated only when desired. If the main changes, these will
  // be collected naturally.
  const bool collectPatchLoopCounts =
      std::exchange(collectPatchLoopCounts_, false);
  const bool collectLayerLoopCounts =
      std::exchange(collectLayerLoopCounts_, false);

  // Enumerate over all subpatches.
  container->eachChildInstance(
      [this, collectCurrentValues, collectFullLoops, collectPatchLoopCounts](
          EvalPatchInstance* const childInstance) {
        if (collectPatchLoopCounts) {
          recordPatchLoopCountChange(
              childInstance->identifier(),
              childInstance->evaluationLoopCount());
        }
        for (const auto& outputPort : childInstance->outputs()) {
          // Collect if collecting all values or full loops and this port is or
          // writes to a full loop we are observing.
          if (collectCurrentValues ||
              (collectFullLoops &&
               outputPortIsOrWritesToObservedFullLoop(outputPort))) {
            recordLoopChangeForPortAndDownstreamPorts(&outputPort);
          }
        }
      });

  // Collect the current layer loop counts for the current layer.
  if (collectLayerLoopCounts) {
    const auto& loopCounts =
        renderStateProvider->layerLoopCountsForContainer(instancePath_);
    changedLayerLoopCounts_.insert(loopCounts.begin(), loopCounts.end());
  }

  // Grab the backwards edges whenever we collect, as this will happen whenever
  // the graph changes which is the only thing that can change the backwards
  // edges.
  backwardsEdges_ = instance->main()->backwardsEdges();
}

void EvaluationObserver::recordPatchLoopCountChange(
    const PatchID patchID,
    const LoopCount loopCount) {
  changedPatchLoopCounts_[patchID] = loopCount;
}

void EvaluationObserver::recordLayerLoopCountChanges(
    const IRenderStateProvider* const renderStateProvider) {
  const folly::F14FastSet<PatchIndexPath>& layersWithUpdatedLoopCount =
      renderStateProvider->layersWithUpdatedLoopCount();
  if (layersWithUpdatedLoopCount.empty()) {
    return;
  }

  const auto& loopCounts =
      renderStateProvider->layerLoopCountsForContainer(instancePath_);
  for (const auto& layerPath : layersWithUpdatedLoopCount) {
    if (layerPath.isDirectChildOf(instancePath_)) {
      const PatchID patchID = layerPath.lastPatchID();
      changedLayerLoopCounts_[patchID] =
          folly::get_default(loopCounts, patchID, 0);
    }
  }
}

#pragma mark - Performance

bool EvaluationObserver::shouldMeasurePerformance(
    const FrameNumber frameNumber) const {
  // Only if preference enabled and this is the container we are observing.
  return diamond::engine::preferences::showPatchPerformance() &&
      (frameNumber % 60 == 0); // Only every 60 frames
}

void EvaluationObserver::recordTimeStart(const PatchID instanceID) {
  pendingRecordStartTimes_[instanceID] = currentTime();
}

void EvaluationObserver::recordTimeEnd(const PatchID instanceID) {
  // Find start time from pending.
  const auto it = pendingRecordStartTimes_.find(instanceID);
  if (it == pendingRecordStartTimes_.end()) {
    DEReportMustFix(
        "EvaluationObserver::recordTimeEnd called without matching EvaluationObserver::recordTimeStart!");
    return;
  }

  // Add time to evaluation times
  recordTime(instanceID, currentTime() - it->second);

  // Erase from pending.
  pendingRecordStartTimes_.erase(it);
}

void EvaluationObserver::recordTime(
    const PatchID instanceID,
    const Float evaluationTime) {
  evaluationTimes_[instanceID] = evaluationTime;
}

#pragma mark - IEvaluationObserver

const PatchIndexPath& EvaluationObserver::instancePath(void) const {
  return instancePath_;
}

LoopIndex EvaluationObserver::loopIndex(void) const {
  return loopIndex_;
}

// Copies the values from source into destination, clearing source when done.
template <typename T>
static inline void _transferFromTo(T& source, T& destination) {
  if (destination.empty()) {
    std::swap(source, destination);
  } else {
    destination.insert(source.begin(), source.end());
    source.clear();
  }
}

void EvaluationObserver::transferChangedValues(
    DValueMap& changedContainer,
    folly::F14FastSet<PortID>& removedContainer,
    folly::F14FastSet<PortID>& loopedPortIDs,
    DLoopMap& fullLoopValues,
    folly::F14FastMap<ID, LoopCount>& patchLoopCounts,
    folly::F14FastMap<ID, LoopCount>& layerLoopCounts,
    std::vector<Connection>& backwardsEdges,
    folly::F14FastMap<PatchID, Float>& evaluationTimes) {
  // These all send their values and clear for the next frame.
  _transferFromTo(changedValues_, changedContainer);
  _transferFromTo(removedValues_, removedContainer);
  _transferFromTo(changedPatchLoopCounts_, patchLoopCounts);
  _transferFromTo(changedLayerLoopCounts_, layerLoopCounts);
  _transferFromTo(evaluationTimes_, evaluationTimes);

  // These all send their values every frame and keep them for future frames.
  loopedPortIDs.insert(loopedPortIDs_.begin(), loopedPortIDs_.end());
  fullLoopValues.insert(fullLoops_.begin(), fullLoops_.end());
  if (backwardsEdges_ != nullptr) {
    backwardsEdges.insert(
        backwardsEdges.begin(),
        backwardsEdges_->begin(),
        backwardsEdges_->end());
  }
}

#pragma mark - Private

bool EvaluationObserver::isObservedFullLoop(const PortID portID) const {
  return fullLoopPortIDs_.find(portID) != fullLoopPortIDs_.end();
}

bool EvaluationObserver::outputPortIsOrWritesToObservedFullLoop(
    const EvalPort& outputPort) const {
  // First, check if the output port itself is observed and return true if it
  // is.
  if (isObservedFullLoop(outputPort.execPort()->identifier())) {
    return true;
  }

  // Second, check if any of the ports that it writes to are observed and return
  // true if any are.
  for (const auto& writesToPort : outputPort.writesTo()) {
    if (isObservedFullLoop(writesToPort->execPort()->identifier())) {
      return true;
    }
  }

  // Finally, if we got here, it is not observed, so return false.
  return false;
}

void EvaluationObserver::recordLoopChangeForPortAndDownstreamPortsHelper(
    const EvalPort* port,
    const Loop& loopValue,
    const TypeInfo* sourceTypeInfo) {
  recordLoopChange(port, loopValue, sourceTypeInfo);

  // Update our writes to as well
  for (const auto* writesToEvalPort : port->writesTo()) {
    // Recurse if we have a write chain, passing the original source type info
    // for casting.
    recordLoopChangeForPortAndDownstreamPortsHelper(
        writesToEvalPort, loopValue, sourceTypeInfo);
  }
}

void EvaluationObserver::recordLoopChange(
    const EvalPort* port,
    const Loop& loop,
    const TypeInfo* sourceTypeInfo) {
  const PortID portID = port->execPort()->identifier();

  const auto loopSize = loop.size();
  const bool loopHasMultipleValues = loopSize > 1;

  // Grab the full loop if observed.
  if (isObservedFullLoop(portID)) {
    if (loopHasMultipleValues) {
      // Only send if actually a loop.
      fullLoops_[portID] = loop;
    } else {
      // Make sure to clear if not a loop.
      fullLoops_.erase(portID);
    }
  }

  // Update loop count for this port.
  if (loopHasMultipleValues) {
    loopedPortIDs_.insert(portID);
  } else {
    loopedPortIDs_.erase(portID);
  }

  // Record value
  const Value& value = valueAtLoopIndexCasting(
      loop, loopIndex_, port->execPort()->typeInfo(), sourceTypeInfo);
  const Type portType = port->execPort()->typeInfo().type;
  const Type valueType = value.type();
  // Convert the value to the port type for display if the types don't match,
  // unless the value type is one that always passes through as-is (resources,
  // paths, patch index paths).
  if (valueType != portType && !typeIsResource(valueType) &&
      valueType != Type::PATH && valueType != Type::PATCH_INDEX_PATH) {
    changedValues_[portID] = value.asType(portType);
  } else {
    changedValues_[portID] = value;
  }
  removedValues_.erase(portID);
}
} // namespace diamond::engine
