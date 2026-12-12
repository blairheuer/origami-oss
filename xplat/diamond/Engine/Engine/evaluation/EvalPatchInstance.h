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

#include <functional>
#include <memory>

#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchObservedEvent_generated.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/types.h>
#include <folly/FBVector.h>
#include <folly/container/F14Set.h>
#include "EvalPort.h"

namespace diamond::engine {
class EvalBuiltinInstance;
class EvalContainer;
class EvalContainerInstance;
class EvalContainerRunLoop;
class EvaluationObserver;
class EvalPort;
class IStaticValueProvider;
struct ExecPatch;
struct ExecPatchEvaluationPriority;

using EvalPortLookup = std::function<EvalPort*(const ExecPort*)>;

/// An instance of a container.
class EvalPatchInstance {
 public:
  EvalPatchInstance(
      const FrameNumber currentFrame,
      EvalContainerRunLoop* const runLoop,
      ExecPatchEvaluationPriority evaluationPriority);
  virtual ~EvalPatchInstance() = 0;

#pragma mark - Properties

  /// Returns the identifier of this instance.
  [[nodiscard]] virtual PatchID identifier(void) const = 0;

  /// Returns the evaluation priority of this instance in its container.
  [[nodiscard]] const ExecPatchEvaluationPriority& evaluationPriority(
      void) const;

  /// Returns whether this patch instance must always be included in the run
  /// loop automatically.
  [[nodiscard]] bool alwaysIncludeInEvaluationRunLoop(void) const;

  /// Returns this as an EvalBuiltinInstance if one otherwise nullptr. Helps
  /// avoid expensive dynamic casting.
  virtual EvalBuiltinInstance* asBuiltinInstance(void) = 0;

  /// Returns this as an EvalContainerInstance if one otherwise nullptr. Helps
  /// avoid expensive dynamic casting.
  virtual EvalContainerInstance* asContainerInstance(void) = 0;

  [[nodiscard]] EvalPort* inputPortWithTag(const PortTag tag);
  [[nodiscard]] const EvalPort* inputPortWithTag(const PortTag tag) const;

  [[nodiscard]] EvalPort* outputPortWithTag(const PortTag tag);
  [[nodiscard]] const EvalPort* outputPortWithTag(const PortTag tag) const;

  [[nodiscard]] folly::fbvector<EvalPort>& inputs(void);
  [[nodiscard]] const folly::fbvector<EvalPort>& inputs(void) const;

  [[nodiscard]] folly::fbvector<EvalPort>& outputs(void);
  [[nodiscard]] const folly::fbvector<EvalPort>& outputs(void) const;

  [[nodiscard]] EvalPort* portWithIdentifer(
      const PortID identifier,
      bool isInput);

  /// Called when an input is changed because a connection it was hooked up to
  /// changed.
  virtual void inputConnectionValueChanged(
      const EvalPort* input,
      const Loop& loop,
      const FrameNumber frameNumber);

  /// Returns whether this instance is loopable.
  bool isLoopable(void) const;

  /// Sets the final loop count, based on factors such as maxInputLoopSize,
  /// layer looped ports, loop awareness, etc. Returns whether the loop count
  /// changed.
  virtual bool setLoopCount(
      const LoopCount loopCount,
      EvaluationObserver* const evaluationObserver,
      const FrameNumber currentFrame);

  /// Returns the computed loop count. Will be zero if never set.
  /// Note: Nothing invalidates this, you must set it if it ever changes.
  [[nodiscard]] LoopCount loopCount(void) const;

  /// Returns whether the loop count needs to be computed.
  [[nodiscard]] bool loopCountNeedsToBeComputed(void) const;

  /// The loop count for evaluation which may differ from the specified loop
  /// count. For builtin instances, this will always be the same, but for
  /// container instances, this can differ if the instance does not have
  /// usesInputLoopBehaviors(), then it will only have one loop. Note:
  /// Eventually it would be great for loopCount() to just be this, but working
  /// through all the callsites to make sure that is safe will be a bit of work.
  [[nodiscard]] virtual LoopCount evaluationLoopCount(void) const;

  /// Flag that the loop count needs to be computed, possibly because something
  /// like the layer count changed.
  void invalidateLoopCount(void);

  /// Returns the size of the max loop size. This is cached, so this method
  /// isn't const because it might need to update the cache
  LoopCount maxInputLoopSize(void) const;

  /// Returns whether the loop count has change this frame
  bool loopCountHasChanged(const FrameNumber currentFrame) const;

  /// Sets whether this instance is looped by a virtual sublayer.
  void setIsLoopedByVirtualSublayer(
      const bool isLoopedByVirtualSublayer,
      const FrameNumber currentFrame);

  /// Returns whether this instance is looped by a virtual sublayer.
  [[nodiscard]] bool isLoopedByVirtualSublayer(void) const;

  /// Returns the main ExecPatch for this evaluation instance.
  virtual const std::shared_ptr<const ExecPatch>& mainExecPatch(void) const = 0;

  /// Returns the instance ExecPatch for this evaluation instance.
  virtual const std::shared_ptr<const ExecPatch>& instanceExecPatch(
      void) const = 0;

  /// Whether the main for this instance has been updated since the last frame.
  [[nodiscard]] bool mainHasBeenUpdated(const FrameNumber frameNumber) const;

  /// Whether any input for this instance is dirty or the main for this instance
  /// have been updated since the last frame.
  [[nodiscard]] bool inputIsDirtyOrMainHasChanged(
      const FrameNumber currentFrame) const;

#pragma mark - Linked List

  /// Returns the next patch in evaluation order in the same EvalContainer.
  EvalPatchInstance* nextPatchInEvaluationOrder(void) const;

  /// Sets the next patch in evaluation order in the same EvalContainer.
  void setNextPatchInEvaluationOrder(EvalPatchInstance* next);

  /// This sets the "readsFrom" property on each of our input and output ports.
  /// We do this by looking up the corresponding EvalPort for each one.
  void linkupEvalPorts(const EvalPortLookup& portLookup);

  /// This is used to mark eval ports as dirty in response to Editor actions,
  /// such as changing a static port value. This should not be called every
  /// frame.
  void markEvalPortsAsDirtyFromEditorStaticValuesChange(
      const folly::F14FastSet<PortID>& portIDs,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const compositionStaticValueManager,
      EvaluationObserver* const containerEvaluationObserver,
      const FrameNumber frameNumber);

 protected:
  /// Call in subclasses to handle updates to the main ExecPatch. Always call
  /// parent.
  virtual void onMainExecPatchUpdated(
      const std::shared_ptr<const ExecPatch>& newMainExecPatch,
      const std::shared_ptr<const ExecPatch>& oldMainExecPatch,
      const FrameNumber frameNumber);

  /// Call in subclasses to handle updates to the instance ExecPatch. Always
  /// call parent.
  virtual void onInstanceExecPatchUpdated(
      const std::shared_ptr<const ExecPatch>& newInstanceExecPatch,
      const std::shared_ptr<const ExecPatch>& oldInstanceExecPatch,
      const EvalContainerInstance* const evalContainerInstance,
      const EvalContainer* const evalContainer,
      const IStaticValueProvider* const staticValueProvider,
      const FrameNumber frameNumber,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers);

  /// Returns whether this derived patch instance should always be schedule on
  /// the run loop. Must be implemented by derived classes to be called in
  /// alwaysIncludeInEvaluationRunLoop().
  [[nodiscard]] virtual bool alwaysIncludeInEvaluationRunLoopHelper(
      void) const = 0;

  /// The last frame that the main for this instance has changed.
  /// This is also the frame on which it was inserted.
  FrameNumber mainLastChangedFrame(void) const;

 public:
  /// Call whenever the instance should be scheduled on the run loop.
  void scheduleOnRunLoop(const FrameNumber frameNumber);

  /// Call whenever the instance should be scheduled on the run loop
  /// for the next frame. Note that you should never schedule something
  /// for the next frame when it might still need to run on this frame,
  /// as this will prevent it from being scheduled until the next frame.
  void scheduleOnRunLoopNextFrame(const FrameNumber frameNumber);

  /// Call this with true to opt this instance in to always running on the run
  /// loop until you call this with false to once again opt out of running. This
  /// is useful for things like animation which start, run for a while, and then
  /// stop.
  void keepScheduledOnRunLoop(
      const bool keepScheduled,
      const FrameNumber currentFrame);

 private:
  /// Helper that rebuilds the EvalPorts to match the ExecPorts.
  void rebuildEvalPorts(
      folly::fbvector<EvalPort>& evalPorts,
      const folly::fbvector<ExecPort>& execPorts,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const staticValueProvider,
      const FrameNumber frameNumber,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers);

  /// Called whenever EvalPorts have been rebuilt. Implement in subclasses.
  virtual void didRebuildEvalPorts(const FrameNumber frameNumber) = 0;

  /// The run loop for the container that this instance is contained within.
  EvalContainerRunLoop* const runLoop_ = nullptr;

  /// The last frame on which this instance was scheduled on the run loop.
  FrameNumber runLoopLastScheduledFrame_ = 0;

  /// The priority for evaluating this instance.
  ExecPatchEvaluationPriority evaluationPriority_ = {};

  /// The computed loop count. Defaults to one which is not looped.
  LoopCount loopCount_ = 1;

  /// The last frame on which the loop count changed.
  FrameNumber loopCountLastChangedFrame_ = 0;

  /// Whether the loop count needs to be recomputed. Invalidate whenever
  /// something might affect this.
  bool loopCountNeedsToBeComputed_ = true;

  mutable LoopCount cachedMaxInputLoopSize_ = 1;
  // This is the ID of a port which had the max loop. If this is 0, then the
  // cache is invalidated and we need to recompute it
  mutable PortID cachedMaxInputLoopSizePortID_ = 0;

  folly::fbvector<EvalPort> inputs_;
  folly::fbvector<EvalPort> outputs_;

  /// Call to update the inputLastDirtyFrame_.
  void setInputLastDirtyFrame(const FrameNumber frameNumber);

  /// The last frame on which input was dirty.
  FrameNumber inputLastDirtyFrame_ = 0;

  /// The last frame on which the main has changed.
  FrameNumber mainLastChangedFrame_ = 0;

  /// The next instance in the same EvalContainer for evaluation. Raw pointer
  /// for performance, owned inside our one of our EvalConatiner's child
  /// instance maps.
  EvalPatchInstance* nextPatchInEvaluationOrder_ = nullptr;

  /// Whether this instance has been manually added to the set of patches to
  /// always run.
  bool keepScheduledOnRunLoop_ = false;

  /// Whether this instance is looped by a Virtual Sublayer, such as an
  /// Interaction patch having a Virtual Sublayer set as its layer port. This
  /// information will let us know whether we can trust the loop count directly
  /// or always need to recompute. Note that only builtins can do this
  /// currently, but exists here to be accessible in other methods.
  bool isLoopedByVirtualSublayer_ = false;
};
} // namespace diamond::engine
