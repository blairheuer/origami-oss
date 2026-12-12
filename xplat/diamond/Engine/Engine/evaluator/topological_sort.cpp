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

#include "topological_sort.h"

#include <algorithm>
#include <sstream>
#include <vector>

#include <diamond/DEReport/DEReport.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
std::vector<PatchID> executionOrderForPatchSubpatches(
    const Patch& patch,
    std::shared_ptr<BackwardsEdges> backwardsEdges) {
  const std::vector<PatchID> seeds = findSeeds(patch);

  // Find an ordering of our children that satisfies dependencies
  return topologicalSortDFSIncomingConsumers(seeds, patch, backwardsEdges);
}

std::vector<PatchID> findSeeds(const Patch& container) {
  std::vector<PatchID> seeds;

  folly::F14FastSet<PatchID> subpatchIDs(container.subpatches.size());
  for (const Patch& subpatch : container.subpatches) {
    subpatchIDs.insert(subpatch.identifier);
  }

  folly::F14FastSet<PatchID> patchesWithIncomingConnections;
  folly::F14FastSet<PatchID> patchesWithOutgoingConnections;

  // We want to find all patches which have incoming connections and no outgoing
  // connections
  for (const auto& connection : container.connections) {
    // If both sides of a connection are not subpatches, then the connection is
    // between the inside and outside world. In that case, we don't care
    // about it. It should not change the evaluation order of our subpatches.
    if (!subpatchIDs.contains(connection.toPatch)) {
      continue;
    }
    if (!subpatchIDs.contains(connection.fromPatch)) {
      continue;
    }
    patchesWithIncomingConnections.insert(connection.toPatch);
    patchesWithOutgoingConnections.insert(connection.fromPatch);
  }

  // We always add consumers first, and then patches that aren't consumers. We
  // always do this in subpatch order. The order of this is important, because
  // it determines which connection we find as "backwards" which is kinda
  // random, but should be the same every time you run Origami. It is mostly
  // determined by subpatch order.
  for (const Patch& subpatch : container.subpatches) {
    // Check that is a patch with incoming connections and no outgoing
    // connections. That means it is a consumer
    const bool isConsumer =
        patchesWithIncomingConnections.contains(subpatch.identifier) &&
        !patchesWithOutgoingConnections.contains(subpatch.identifier);
    if (isConsumer) {
      seeds.push_back(subpatch.identifier);
    }
  }

  for (const Patch& subpatch : container.subpatches) {
    // We've already added all patches which have incoming and no outgoing. Now
    // the only connected patches that are left are those with outgoing
    // connections.
    if (patchesWithOutgoingConnections.contains(subpatch.identifier)) {
      seeds.push_back(subpatch.identifier);
    }
  }

  return seeds;
}

std::vector<PatchID> topologicalSortDFSIncomingConsumers(
    const std::vector<PatchID> seeds,
    const Patch& container,
    std::shared_ptr<BackwardsEdges> backwardsEdges) {
  enum Status : uint8_t {
    Unvisited = 0,
    Processing = 1,
    Visited = 2,
  };

  folly::F14FastMap<PatchID, Status> statuses;
  std::function<void(PatchID patch)> process_patch_ancestors;
  std::function<void(PortID port)> process_input_ancestor;

  std::vector<PatchID> result;

  // Finds the patch and returns pointer to it.
  auto findPatch = [](const Patch& container,
                      const PatchID patchID) -> const Patch* {
    if (container.identifier == patchID) {
      return &container;
    }

    for (const auto& subpatch : container.subpatches) {
      if (subpatch.identifier == patchID) {
        return &subpatch;
      }
    }

    return nullptr;
  };

  // Walk through this input port's connected patch and process it
  process_patch_ancestors = [&](PatchID patchId) {
    if (statuses[patchId] != Unvisited) {
      return;
    }

    statuses[patchId] = Processing;

    if (const Patch* const patch = findPatch(container, patchId)) {
      for (const auto& port : patch->inputs) {
        process_input_ancestor(port.identifier);
      }
      // Only include in the result if we found it.
      result.push_back(patchId);
    } else {
      DEReportMustFix(
          "Unable to find patch %llu when determining evaluation order. Possibly an invalid connection was added.",
          patchId);
    }

    // We know our inputs are done now, so we no longer need to visit.
    // Note that we mark this even if we don't find the patch, so that
    // we will not revisit it.
    statuses[patchId] = Visited;
  };

  // Finds a connection going to the port and returns it, if any.
  auto findIncomingConnectionToPort =
      [](const Patch& container, const PortID portID) -> const Connection* {
    for (const Connection& connection : container.connections) {
      if (connection.toPort == portID) {
        return &connection;
      }
    }
    return nullptr;
  };

  process_input_ancestor = [&](PortID port) {
    const Connection* connection =
        findIncomingConnectionToPort(container, port);
    if (connection && connection->fromPatch != container.identifier) {
      if (backwardsEdges != nullptr &&
          statuses[connection->fromPatch] == Processing) {
        backwardsEdges->insert(*connection);
      }
      process_patch_ancestors(connection->fromPatch);
    }
  };

  // Start at each seed and execute anything necessary for it
  for (ID consumer : seeds) {
    process_patch_ancestors(consumer);
  }

  return result;
}
} // namespace diamond::engine
