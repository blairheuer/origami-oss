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

#include "EvalContainerRunLoopPriorityQueue.h"

#include "EvalPatchInstance.h"

namespace diamond::engine {
bool EvalContainerRunLoopPriorityQueue::empty(void) const {
  return nextInstance_ == nullptr;
}

void EvalContainerRunLoopPriorityQueue::pop(void) {
  if (EvalPatchInstance* top = nextInstance_) {
    // Update next to point to after top which could be null.
    nextInstance_ = top->nextPatchInEvaluationOrder();
    // Clear the next pointer on what was at the top.
    top->setNextPatchInEvaluationOrder(nullptr);
  }
}

EvalPatchInstance* EvalContainerRunLoopPriorityQueue::top(void) const {
  return nextInstance_;
}

void EvalContainerRunLoopPriorityQueue::schedule(EvalPatchInstance* instance) {
#if DEBUG
  // An instance that is being scheduled should not already have a next pointer.
  assert(instance->nextPatchInEvaluationOrder() == nullptr);
#endif

  // If we have nothing else scheduled, just schedule it and we are done!
  if (nextInstance_ == nullptr) {
    nextInstance_ = instance;
    return;
  }

  const auto& instanceEvaluationPriority = instance->evaluationPriority();

  // Walk through the linked list and find the first element that we are
  // higher priority than and insert ourselves before it!
  EvalPatchInstance* previous = nullptr;
  EvalPatchInstance* next = nextInstance_;
  while (next != nullptr &&
         next->evaluationPriority() > instanceEvaluationPriority) {
    previous = next;
    next = next->nextPatchInEvaluationOrder();
  }
  // Set our next to what comes after which could be nullptr.
  instance->setNextPatchInEvaluationOrder(next);
  // Update what should point to this.
  if (previous == nullptr) {
    nextInstance_ = instance;
  } else {
    previous->setNextPatchInEvaluationOrder(instance);
  }
}

void EvalContainerRunLoopPriorityQueue::pruneAndReorder(
    const folly::F14FastSet<PatchID>& currentSubpatchIDs) {
  // TODO: If the current subpatches is completely empty, then this
  // is probably a root that has been deleted and we should avoid trying to
  // access anything, as it was already deleted and we should just clear out
  // pointer. Working on a better solution.
  if (currentSubpatchIDs.empty()) {
    nextInstance_ = nullptr;
    return;
  }

  // Track whether we need to reorder the queue if the priorities are out of
  // order when we walk through to check for removing subpatches.
  bool needsReorder = false;

  // Walk through the linked list and if an instance does not exist in the set
  // of current subpatches, remove it from the list and keep going.
  EvalPatchInstance* previous = nullptr;
  EvalPatchInstance* current = nextInstance_;
  while (current != nullptr) {
    // Grab the next before we deal with the current. Could be null.
    EvalPatchInstance* const next = current->nextPatchInEvaluationOrder();
    // Check if the current and next are out of order based on current priority.
    if (next && current->evaluationPriority() < next->evaluationPriority()) {
      needsReorder = true;
    }
    // Either keep or remove the current one.
    if (currentSubpatchIDs.contains(current->identifier())) {
      // In the set, so keep it.
      previous = current;
    } else {
      // Not in the set, so remove it.
      current->setNextPatchInEvaluationOrder(nullptr);
      if (previous == nullptr) {
        // It was first, so update first pointer.
        nextInstance_ = next;
      } else {
        // It was not first, so update pointer of previous to next.
        previous->setNextPatchInEvaluationOrder(next);
      }
    }
    // Advance to process the next instance.
    current = next;
  }

  // Reordering is not super common, so the easiest way is just to reschedule
  // everything.
  if (needsReorder) {
    current = nextInstance_;
    nextInstance_ = nullptr;
    while (current) {
      EvalPatchInstance* const next = current->nextPatchInEvaluationOrder();
      current->setNextPatchInEvaluationOrder(nullptr);
      schedule(current);
      current = next;
    }
  }
}
} // namespace diamond::engine
