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

#include "EvalContainerRunLoop.h"

#include <diamond/DEReport/DEReport.h>
#include "EvalContainerInstance.h"

namespace diamond::engine {
EvalContainerRunLoop::EvalContainerRunLoop(
    EvalContainerInstance* containerInstance)
    : containerInstance_(containerInstance) {}

#pragma mark - Run

// Local enum for the method below to track which queue to use next.
enum class _NextChildInstanceQueue {
  None, // No next child instance
  Fixed, // Next child instance from fixed queue
  Dynamic, // Next child instance from dynamic queue
};

EvalPatchInstance* EvalContainerRunLoop::nextChildInstanceForEvaluation(void) {
  auto* nextDynamic = childInstancesPriorityQueue_.top();

  // When using the run loop, we have to determine whether the next patch comes
  // from the first vector or the dynamic priority queue.
  const bool hasFixedNext =
      nextChildInstanceThatMustAlwaysBeEvaluated_ != nullptr;
  const bool hasDynamicNext = nextDynamic != nullptr;

  _NextChildInstanceQueue nextQueue = _NextChildInstanceQueue::None;
  if (hasFixedNext && hasDynamicNext) {
    // Has a fixed and dynamic next, so choose based on priority.
    const auto& fixedPriority =
        nextChildInstanceThatMustAlwaysBeEvaluated_->evaluationPriority();
    const auto& dynamicPriority = nextDynamic->evaluationPriority();

#if DEBUG
    // Make sure we do not have any unset priorities in here!
    if (fixedPriority.order == 0 || fixedPriority.order == SIZE_MAX ||
        dynamicPriority.order == 0 || dynamicPriority.order == SIZE_MAX) {
      DEReportMustFix(
          "An instance of a patch with undefined priority was found!");
    }
#endif

    if (fixedPriority > dynamicPriority) {
      nextQueue = _NextChildInstanceQueue::Fixed;
    } else {
      nextQueue = _NextChildInstanceQueue::Dynamic;
    }
  } else if (hasFixedNext) {
    // Has a fixed and no dynamic, so use fixed.
    nextQueue = _NextChildInstanceQueue::Fixed;
  } else if (hasDynamicNext) {
    // Has a dynamic and no fixed, so use dynamic.
    nextQueue = _NextChildInstanceQueue::Dynamic;
  } else {
    // Nothing to use, so will return nullptr.
  }

  // Return based on which queue we want.
  switch (nextQueue) {
    case _NextChildInstanceQueue::None:
      // Reset the next child pointer to the start for the next run.
      nextChildInstanceThatMustAlwaysBeEvaluated_ =
          firstChildInstanceThatMustAlwaysBeEvaluated_;
      // Swap in the dynamic priority queue for the next frame, if one.
      if (!nextFrameChildInstancesPriorityQueue_.empty()) {
        // Note that out current priority queue must be empty to reach here.
        std::swap(
            childInstancesPriorityQueue_,
            nextFrameChildInstancesPriorityQueue_);
      }
      return nullptr;
    case _NextChildInstanceQueue::Fixed: {
      // Read the next child and advance iterator for next time.
      EvalPatchInstance* result = nextChildInstanceThatMustAlwaysBeEvaluated_;
      nextChildInstanceThatMustAlwaysBeEvaluated_ =
          nextChildInstanceThatMustAlwaysBeEvaluated_
              ->nextPatchInEvaluationOrder();
      return result;
    }
    case _NextChildInstanceQueue::Dynamic: {
      // Consume the next instance from the dynamic queue.
      childInstancesPriorityQueue_.pop();
      return nextDynamic;
    }
  }
}

bool EvalContainerRunLoop::hasInstancesForEvaluation(void) const {
  return firstChildInstanceThatMustAlwaysBeEvaluated_ != nullptr ||
      !childInstancesPriorityQueue_.empty();
}

void EvalContainerRunLoop::setActivelyProcessingRunLoop(
    const bool activelyProcessingRunLoop) {
  activelyProcessingRunLoop_ = activelyProcessingRunLoop;
}

#pragma mark - Update

void EvalContainerRunLoop::reset(void) {
  // Clear the fixed pointers.
  firstChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;
  nextChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;

  // Clear the dynamic queues.
  childInstancesPriorityQueue_ = {};
  nextFrameChildInstancesPriorityQueue_ = {};
}

void EvalContainerRunLoop::willUpdateChildInstances(void) {
  // Clear the first child instance pointer so we will rebuild.
  firstChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;
}

void EvalContainerRunLoop::didEndUpdatingChildInstances(
    const folly::F14FastSet<PatchID>& currentSubpatchIDs,
    const FrameNumber currentFrame) {
  // When we are done updating, reset the next to the first and clear the last.
  nextChildInstanceThatMustAlwaysBeEvaluated_ =
      firstChildInstanceThatMustAlwaysBeEvaluated_;
  lastChildInstanceThatMustAlwaysBeEvaluated_ = nullptr;

  // We need to make sure that our priority queues do not reference any removed
  // subpatches and that they reflect the current evaluation order, if it has
  // changed.
  childInstancesPriorityQueue_.pruneAndReorder(currentSubpatchIDs);
  nextFrameChildInstancesPriorityQueue_.pruneAndReorder(currentSubpatchIDs);

  // If we have instances that always need to be evaluated, we might not have
  // had one before, so make sure that we are scheduled on our container's run
  // loop.
  if (containerInstance_ && firstChildInstanceThatMustAlwaysBeEvaluated_) {
    containerInstance_->scheduleOnRunLoop(currentFrame);
  }
}

#pragma mark - Scheduling

void EvalContainerRunLoop::alwaysScheduleChildInstance(
    EvalPatchInstance* childInstance) {
  // This will be the last child instance, so make sure the next points to null.
  childInstance->setNextPatchInEvaluationOrder(nullptr);

  if (firstChildInstanceThatMustAlwaysBeEvaluated_ == nullptr) {
    // No first child, so this is now the first.
    firstChildInstanceThatMustAlwaysBeEvaluated_ = childInstance;
  } else {
    // First child exists, so just set as next of last.
    lastChildInstanceThatMustAlwaysBeEvaluated_->setNextPatchInEvaluationOrder(
        childInstance);
  }

  // This is now the last child instance
  lastChildInstanceThatMustAlwaysBeEvaluated_ = childInstance;
}

void EvalContainerRunLoop::scheduleChildInstance(
    EvalPatchInstance* const childInstance,
    const FrameNumber frameNumber) {
  childInstancesPriorityQueue_.schedule(childInstance);

  // If not actively processing the run loop, then we need to make sure
  // to recursively schedule ancestors on their run loops.
  if (!activelyProcessingRunLoop_ && containerInstance_) {
    containerInstance_->scheduleOnRunLoop(frameNumber);
  }
}

void EvalContainerRunLoop::scheduleChildInstanceNextFrame(
    EvalPatchInstance* const childInstance) {
#if DEBUG
  // You should not schedule something for the next frame when not
  // actively processing the run loop. You likely want to just call
  // scheduleChildInstance() which will put it to run the next time.
  assert(activelyProcessingRunLoop_);
#endif

  // NOTE: You should never schedule something on the next frame that could
  // be in the current frame. This is a logic error and we only have one next
  // pointer, so things could go terribly wrong.

  nextFrameChildInstancesPriorityQueue_.schedule(childInstance);
}

void EvalContainerRunLoop::startManualAlwaysScheduleChildInstance(
    EvalPatchInstance* childInstance,
    const FrameNumber currentFrame) {
  const auto& instanceEvaluationPriority = childInstance->evaluationPriority();
#if DEBUG
  // This should only be called while running the run loop when a dynamically
  // run patch adds itself to be always run.
  assert(activelyProcessingRunLoop_);
  // This should only be called when processing a child instance, so it would
  // have run before whatever is next here. Make sure this is the case, so we
  // are not inserting it later in the order and going to run again.
  assert(
      nextChildInstanceThatMustAlwaysBeEvaluated_ == nullptr ||
      nextChildInstanceThatMustAlwaysBeEvaluated_->evaluationPriority() <
          instanceEvaluationPriority);
#endif

  // Walk through the linked list and find the first element that we are
  // higher priority than and insert ourselves before it!
  EvalPatchInstance* previous = nullptr;
  EvalPatchInstance* next = firstChildInstanceThatMustAlwaysBeEvaluated_;
  while (next != nullptr &&
         next->evaluationPriority() > instanceEvaluationPriority) {
    previous = next;
    next = next->nextPatchInEvaluationOrder();
  }
  // Set our next to what comes after which could be nullptr.
  childInstance->setNextPatchInEvaluationOrder(next);
  // Update what should point to this.
  if (previous == nullptr) {
    firstChildInstanceThatMustAlwaysBeEvaluated_ = childInstance;
    // This is the first always scheduled patch, so make sure we run this
    // container.
    if (containerInstance_) {
      containerInstance_->scheduleOnRunLoop(currentFrame);
    }
  } else {
    previous->setNextPatchInEvaluationOrder(childInstance);
  }
}

void EvalContainerRunLoop::stopManualAlwaysScheduleChildInstance(
    EvalPatchInstance* childInstance) {
#if DEBUG
  // This should only be called while running the run loop when a dynamically
  // run patch removes itself to be always run.
  assert(activelyProcessingRunLoop_);
  // This should only be called when processing a child instance, so it would
  // have run before whatever is next here. Make sure this is the case, so we
  // are not inserting it later in the order and going to run again.
  assert(
      nextChildInstanceThatMustAlwaysBeEvaluated_ == nullptr ||
      nextChildInstanceThatMustAlwaysBeEvaluated_->evaluationPriority() <
          childInstance->evaluationPriority());
#endif

  // Walk through the linked list and find the element and remove it.
  EvalPatchInstance* previous = nullptr;
  EvalPatchInstance* next = firstChildInstanceThatMustAlwaysBeEvaluated_;
  while (next != nullptr && next != childInstance) {
    previous = next;
    next = next->nextPatchInEvaluationOrder();
  }
  if (next == childInstance) {
    // Update what should point to this.
    if (previous == nullptr) {
      firstChildInstanceThatMustAlwaysBeEvaluated_ =
          childInstance->nextPatchInEvaluationOrder();
    } else {
      previous->setNextPatchInEvaluationOrder(
          childInstance->nextPatchInEvaluationOrder());
    }
  }
  // Clear out our next pointer.
  childInstance->setNextPatchInEvaluationOrder(nullptr);
}
} // namespace diamond::engine
