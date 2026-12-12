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

#include "portmap.h"

#include <iostream>
#include <unordered_set>

#include <diamond/foundation/ExecPatch.h>

namespace diamond::engine {
// This updates all connections with their immediate readsFrom values, if any.
static void updateAllConnections(
    const Patch& p,
    const std::shared_ptr<const PortMap>& execPorts,
    const std::shared_ptr<const BackwardsEdges>& backwardsEdges,
    std::unordered_set<PortID>& delayedPorts) {
  for (const auto& c : p.connections) {
    auto sourcePortIt = execPorts->find(c.fromPort);
    auto destPortIt = execPorts->find(c.toPort);

    const bool sourcePortMissing = sourcePortIt == execPorts->end();
    const bool destPortMissing = destPortIt == execPorts->end();
    if (sourcePortMissing || destPortMissing) {
      // Source or destination port missing. Skip and warn about it!
      std::cerr << "Skipping invalid connection in engine! Connection<"
                << "fromPatch:" << c.fromPatch << ", "
                << "fromPort:" << c.fromPort << " ("
                << (sourcePortMissing ? "missing" : "exists") << "), "
                << "toPatch:" << c.toPatch << ", " << "toPort:" << c.toPort
                << " (" << (destPortMissing ? "missing" : "exists") << ")"
                << ">" << std::endl;
    } else {
      const auto& destPort = destPortIt->second;
      const auto& sourcePort = sourcePortIt->second;

      // Set the source as the readsFrom on the destination.
      destPort->setRawReadsFrom(sourcePort);

      if (backwardsEdges->find(c) != backwardsEdges->end()) {
        delayedPorts.insert(destPort->identifier());
      }

      // Record this port as a write destination
      sourcePort->addWritesToPort(destPort);
    }
  }
}

/**
 This is called last to take the processed ExecPort map and remove all the
 delayed connections and put them into forward write map instead that we can
 just perform at the end of a frame.
 */
static PortToDelayedSourceMap preprocessDelayedConnections(
    const std::shared_ptr<const PortMap>& execPorts,
    std::unordered_set<PortID>& delayedPorts) {
  PortToDelayedSourceMap result;

  for (const auto& execPortPair : *execPorts) {
    const auto& execPort = execPortPair.second;

    // We only care about delayed ports.
    if (delayedPorts.find(execPort->identifier()) == delayedPorts.end()) {
      continue;
    }

    // Insert port mapped to the delayed source it reads from.
    result.emplace(execPort, execPort->rawReadsFrom());

    // Clear out readsFrom, since we will handle this directly.
    delayedPorts.erase(execPort->identifier());
    execPort->setRawReadsFrom(nullptr);
    execPort->markAsDelayed();
  }

  return result;
}

PortToDelayedSourceMap recordReadsAndWritesFromPorts(
    const Patch& container,
    const std::shared_ptr<const BackwardsEdges>& backwardsEdges,
    const std::shared_ptr<const PortMap>& execPorts) {
  std::unordered_set<PortID> delayedPorts;

  // Update readsFrom for all destination ports to their source port.
  // Builds up the set of delayed ports based on backwards connections.
  updateAllConnections(container, execPorts, backwardsEdges, delayedPorts);

  // Preprocess to remove delayed connections and return them separately.
  return preprocessDelayedConnections(execPorts, delayedPorts);
}

static void visit(ExecPatch& patch, PortMap* portMap) {
  for (auto& port : patch.inputs()) {
    assert(portMap->find(port.identifier()) == portMap->end());
    (*portMap)[port.identifier()] = &port;
  }
  for (auto& port : patch.outputs()) {
    assert(portMap->find(port.identifier()) == portMap->end());
    (*portMap)[port.identifier()] = &port;
  }
  for (auto& sub : patch.subpatches()) {
    visit(sub, portMap);
  }
}

PortMap createPortMap(ExecPatch& container) {
  // libc++ power-of-2 hash table size hint, see comment in above
  // function for explanation.
  PortMap portMap(128);

  visit(container, &portMap);

  return portMap;
};
} // namespace diamond::engine
