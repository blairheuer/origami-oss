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

#include "evaluation_plan.h"

#include <algorithm>

#include <diamond/foundation/ExecPatch.h>

namespace diamond::engine {
static void _addSolutionsToEvaluationPlanRecursive(
    const Patch& patch,
    folly::F14FastMap<PatchID, std::vector<PatchID>>& outExecutionOrders,
    const std::shared_ptr<BackwardsEdges>& backwardsEdges) {
  // If there are no subpatches, then there is nothing to solve at this level.
  if (patch.subpatches.empty()) {
    return;
  }

  // Compute execution order for this patch
  outExecutionOrders[patch.identifier] =
      executionOrderForPatchSubpatches(patch, backwardsEdges);

  // Continue recursion
  for (const Patch& sub : patch.subpatches) {
    if (!sub.subpatches.empty()) {
      _addSolutionsToEvaluationPlanRecursive(
          sub, outExecutionOrders, backwardsEdges);
    }
  }
}

static void _updateExecPatchWithExecutionOrder(
    ExecPatch& patch,
    const std::vector<PatchID>& executionOrder) {
  // We will walk through the subpatches and swap the subpatch currently in each
  // position with the subpatch that should be at that position in the execution
  // order. This way we know that the remaining subpatches will all be at or
  // after the write iterator, so we can reduce our search space as we continue
  // and end up with subpatches sorted by the execution order.
  auto subpatchWriteIt = std::begin(patch.subpatches());
  auto subpatchEndIt = std::end(patch.subpatches());

  // Note that this doesn't visit all subpatches. It only visits those in which
  // execution order matters. For example, a patch with no connections can
  // execute at any time. The patches that don't have a specific execution order
  // will end up at the end of our subpatches.
  for (PatchID subpatchID : executionOrder) {
    // We already asserted that the sizes are identical, but make sure we don't
    // walk off the end.
    assert(subpatchWriteIt != subpatchEndIt);

    // The subpatch will be at or after the write iterator, so copy the write
    // iterator to start search from this point on, so the search space shrinks
    // as we find subpatches.
    folly::fbvector<ExecPatch>::iterator subpatchReadIt =
        folly::fbvector<ExecPatch>::iterator(subpatchWriteIt);
    while (subpatchReadIt != subpatchEndIt &&
           subpatchReadIt->identifier != subpatchID) {
      subpatchReadIt++;
    }

    // We must have found where to read from, but make absolutely sure.
    assert(subpatchReadIt != subpatchEndIt);

    // If the patch isn't already in place, swap it into the right place.
    if (subpatchReadIt != subpatchWriteIt) {
      std::iter_swap(subpatchWriteIt, subpatchReadIt);
    }

    // The write iterator now points to the subpatch that is in the correct
    // place, so advance.
    subpatchWriteIt++;
  }
}

static void _updateExecPatchSubpatchEvaluationPriority(ExecPatch& patch) {
  // Order starts at 1 so that 0 or SIZE_MAX can indicate invalid or unset.
  size_t nextEvaluationOrder = 1;
  for (auto& subpatch : patch.subpatches()) {
    subpatch.evaluationPriority = {
        .order = nextEvaluationOrder++,
    };
  }
}

// Updates the order of subpatches so that they are ordered based on the
// evaluation plan. This means that we can just walk through the subpatches in
// order when evaluating instead of having to walk through the evaluation order
// and find each corresponding patch.
static void _updateExecPatchWithPlan(
    ExecPatch& patch,
    const folly::F14FastMap<PatchID, std::vector<PatchID>>& executionOrders) {
  // If no subpatches, then nothing to update here.
  if (patch.subpatches().empty()) {
    return;
  }

  // If no execution plan, then nothing to do here.
  auto executionOrdersIt = executionOrders.find(patch.identifier);
  if (executionOrdersIt == executionOrders.end()) {
    _updateExecPatchSubpatchEvaluationPriority(patch);
    return;
  }

  // Update this patch
  _updateExecPatchWithExecutionOrder(patch, executionOrdersIt->second);
  _updateExecPatchSubpatchEvaluationPriority(patch);

  for (auto& subpatch : patch.subpatches()) {
    // Update each subpatch recursively, so that its subpatches are in order.
    _updateExecPatchWithPlan(subpatch, executionOrders);
  }
}

// Find seeds -> Solve graph recursively -> Determine port lookup
EvaluationPlan evaluationPlanForGraph(const Patch& root, ExecPatch& evalRoot) {
  folly::F14FastMap<PatchID, std::vector<PatchID>> executionOrders;
  auto backwardsEdges = std::make_shared<BackwardsEdges>();

  _addSolutionsToEvaluationPlanRecursive(root, executionOrders, backwardsEdges);

  _updateExecPatchWithPlan(evalRoot, executionOrders);

  // Compute the port to delayed port source map.
  auto portMap = std::make_shared<const PortMap>(createPortMap(evalRoot));
  auto portToDelayedSourceMap =
      recordReadsAndWritesFromPorts(root, backwardsEdges, portMap);

  return (EvaluationPlan){
      .portToDelayedSourceMap = std::make_shared<const PortToDelayedSourceMap>(
          std::move(portToDelayedSourceMap)),
      .backwardsEdges = backwardsEdges,
  };
}
} // namespace diamond::engine
