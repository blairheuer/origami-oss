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

#include <map>
#include <set>
#include <unordered_set>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "../evaluator/IEvaluationObserver.h"
#include "../evaluator/topological_sort.h"

namespace diamond::engine {
class EvalContainer;
class EvalContainerInstance;
class EvalPort;
class IRenderStateProvider;
struct Connection;

class EvaluationObserver final : public IEvaluationObserver {
 public:
  EvaluationObserver(PatchIndexPath instancePath, const LoopIndex loopIndex);

  /// Sets the port ids for which we want to observe the full loops.
  void setFullLoopPortIDs(const folly::F14FastSet<PortID>& fullLoopPortIDs);

  /// Resets so that collection of all values will happen again.
  void reset(void);

  /// Records the change for the observed loop index for a loop change.
  void recordLoopChangeForPortAndDownstreamPorts(const EvalPort* port);

  /// Records the change for patch loop count.
  void recordPatchLoopCountChange(
      const PatchID patchID,
      const LoopCount loopCount);

  /// Records layer loop count changes that apply to the evaluator.
  void recordLayerLoopCountChanges(
      const IRenderStateProvider* const renderStateProvider);

  /// Whether we are observing the specified container.
  bool isObservingContainer(const EvalContainer* const container) const;

  /// Whether we need to call collect to collect information for the observed
  /// container. This is true whenever the observer changes or is reset.
  bool collectNeedsToBeCalled(void) const;

  /// Collects values to be returned to observer. Call whenever setting up a new
  /// observer.
  void collect(
      const EvalContainerInstance* const instance,
      const EvalContainer* const container,
      const IRenderStateProvider* const renderStateProvider,
      const bool containerMainHasBeenUpdated);

#pragma mark - Performance

  /// Whether to measure performance for the current frame.
  /// Should only be called if we know we are observing the current container.
  bool shouldMeasurePerformance(const FrameNumber frameNumber) const;

  /// Marks the start of evaluation for a patch instance.
  void recordTimeStart(const PatchID instanceID);

  /// Marks the end of evaluation for a patch instance.
  void recordTimeEnd(const PatchID instanceID);

  /// Records the evaluation time for a patch instance.
  void recordTime(const PatchID instanceID, const Float evaluationTime);

#pragma mark - IEvaluationObserver

  const PatchIndexPath& instancePath(void) const override;
  LoopIndex loopIndex(void) const override;
  void transferChangedValues(
      DValueMap& changedContainer,
      folly::F14FastSet<PortID>& removedContainer,
      folly::F14FastSet<PortID>& loopedPortIDs,
      DLoopMap& fullLoopValues,
      folly::F14FastMap<ID, LoopCount>& patchLoopCounts,
      folly::F14FastMap<ID, LoopCount>& layerLoopCounts,
      std::vector<Connection>& backwardsEdges,
      folly::F14FastMap<PatchID, Float>& evaluationTimes) override;

 private:
  /// Whether we are observing the full loop of this port.
  bool isObservedFullLoop(const PortID portID) const;

  /// Whether we are observing the full loop of this output port or any of the
  /// ports it writes to.
  [[nodiscard]] bool outputPortIsOrWritesToObservedFullLoop(
      const EvalPort& outputPort) const;

  /// Records the loop for a port.
  void recordLoopChange(
      const EvalPort* port,
      const Loop& loop,
      const TypeInfo* sourceTypeInfo);

  /// Helper that records the change for the observed loop, using the source
  /// type info from the initial port for casting.
  void recordLoopChangeForPortAndDownstreamPortsHelper(
      const EvalPort* port,
      const Loop& loopValue,
      const TypeInfo* sourceTypeInfo);

  /// The path to the observed instance.
  const PatchIndexPath instancePath_;

  /// The observed loop index in the current container.
  const LoopIndex loopIndex_;

  // The ports for which we want to collect full loop values.
  folly::F14FastSet<PortID> fullLoopPortIDs_;

  // Changed values.
  DValueMap changedValues_;

  // Ports that have had values removed.
  folly::F14FastSet<PortID> removedValues_;

  /// Changed patch loop counts.
  folly::F14FastMap<ID, LoopCount> changedPatchLoopCounts_;

  /// Changed layer loop counts.
  folly::F14FastMap<ID, LoopCount> changedLayerLoopCounts_;

  // Full loops.
  DLoopMap fullLoops_;

  // Ports with loops.
  folly::F14FastSet<PortID> loopedPortIDs_;

  /// Backwards edges for the observed container.
  std::shared_ptr<const BackwardsEdges> backwardsEdges_;

  // Whether we need to collect current values. True at start and if ever reset.
  bool collectCurrentValues_ = true;

  // Whether we need to collect full loops. True at start and if ever reset.
  bool collectFullLoops_ = true;

  // Whether we need to collect patch loop counts. True at start and if ever
  // reset.
  bool collectPatchLoopCounts_ = true;

  // Whether we need to collect layer loop counts. True at start and if ever
  // reset.
  bool collectLayerLoopCounts_ = true;

  /// Evaluation times.
  folly::F14FastMap<PatchID, Float> evaluationTimes_;

  /// Times that have been marked with start but not end.
  folly::F14FastMap<PatchID, Float> pendingRecordStartTimes_;
};
} // namespace diamond::engine
