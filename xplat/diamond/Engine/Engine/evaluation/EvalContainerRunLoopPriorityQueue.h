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

#include <diamond/foundation/types.h>
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
class EvalPatchInstance;

/// A special priority queue that uses the
/// EvalPatchInstance::nextPatchInEvaluationOrder() pointer to build a linked
/// list in priority order.
struct EvalContainerRunLoopPriorityQueue {
  /// Returns the top element from the queue without removing it.
  [[nodiscard]] EvalPatchInstance* top(void) const;

  /// Removes the next element from the queue.
  void pop(void);

  /// Whether the queue is empty.
  [[nodiscard]] bool empty(void) const;

  /// Schedules the instance in the queue in priority order.
  void schedule(EvalPatchInstance* instance);

  /// Prunes instances from the queue that are not in the given set and makes
  /// sure that all instances in the queue are in the correct order (given that
  /// when the patch graph changes, the priorities could have also changed).
  void pruneAndReorder(const folly::F14FastSet<PatchID>& currentSubpatchIDs);

 private:
  /// The next instance in the priority queue, which will have the highest
  /// priority and point to the next instance, if any.
  EvalPatchInstance* nextInstance_ = nullptr;
};
} // namespace diamond::engine
