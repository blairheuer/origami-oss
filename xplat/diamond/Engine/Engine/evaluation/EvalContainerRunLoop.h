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

#include <folly/container/F14Set-fwd.h>
#include "EvalContainerRunLoopPriorityQueue.h"

namespace diamond::engine {
class EvalContainerInstance;
class EvalPatchInstance;

/// Manages the run loop for a container. To use call
/// nextChildInstanceForEvaluation() repeatedly and evaluate each instance until
/// it returns null. It will automatically reset for the next run after it
/// returns a nullptr to indicate the end of a run.
class EvalContainerRunLoop final {
 public:
  explicit EvalContainerRunLoop(EvalContainerInstance* containerInstance);
#pragma mark - Run

  /// Returns the next child instance for evaluation.
  [[nodiscard]] EvalPatchInstance* nextChildInstanceForEvaluation(void);

  /// Returns whether the run loop has instances for evaluation. Note that the
  /// run loop will reset for the next frame when done, so you can use this to
  /// check if this needs to run on the next frame. This is only empty if it
  /// reached the end, has no instances to always evaluate, and no instances
  /// were scheduled for the next frame.
  [[nodiscard]] bool hasInstancesForEvaluation(void) const;

  /// Sets whether we are actively processing the run loop.
  void setActivelyProcessingRunLoop(const bool isActivelyProcessingRunLoop);

#pragma mark - Update

  /// Clears out any state for a reset. Usually we throw these away,
  /// but the root needs to be reset.
  void reset(void);

  /// Call whenever the container will update child instances.
  void willUpdateChildInstances(void);

  /// Call whenever the container ends updating child instances.
  void didEndUpdatingChildInstances(
      const folly::F14FastSet<PatchID>& currentSubpatchIDs,
      const FrameNumber currentFrame);

#pragma mark - Scheduling

  /// Adds a child instance to the set of children that must always be
  /// scheduled. Assumed to be called in priority order.
  void alwaysScheduleChildInstance(EvalPatchInstance* childInstance);

  /// Schedules the child patch instance on this frame.
  void scheduleChildInstance(
      EvalPatchInstance* const childInstance,
      const FrameNumber frameNumber);

  /// Schedules the child patch instance on the NEXT frame.
  void scheduleChildInstanceNextFrame(EvalPatchInstance* const childInstance);

  /// Add an instance to be be always scheduled. This is called to opt an
  /// instance into always running while the run loop is already running.
  void startManualAlwaysScheduleChildInstance(
      EvalPatchInstance* childInstance,
      const FrameNumber currentFrame);

  /// Remove an instance that was started to be always scheduled. This is called
  /// to opt out an instance that opted into always running while the run loop
  /// was already running.
  void stopManualAlwaysScheduleChildInstance(EvalPatchInstance* childInstance);

 private:
  /// Whether we are actively processing the run loop. Will determine whether
  /// scheduling should trigger recursively scheduling ancestors or not.
  bool activelyProcessingRunLoop_ = false;

  /// The container instance that owns the eval container for this run loop.
  EvalContainerInstance* const containerInstance_ = nullptr;

#pragma mark - Fixed

  /// The next child instance in the current run of the run loop that must be
  /// evaluated.
  EvalPatchInstance* nextChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;

  /// The first child instance that must always be evaluated. We reset to this
  /// after each run of the run loop.
  EvalPatchInstance* firstChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;

  /// The last child instance that must always be evaluated. Should only be
  /// populated while building the list.
  EvalPatchInstance* lastChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;

#pragma mark - Dynamic

  /// The priority queue for child instances that are dynamically scheduled.
  EvalContainerRunLoopPriorityQueue childInstancesPriorityQueue_ = {};

  /// The priority queue for child instances that are dynamically scheduled for
  /// the NEXT frame.
  EvalContainerRunLoopPriorityQueue nextFrameChildInstancesPriorityQueue_ = {};
};
} // namespace diamond::engine
