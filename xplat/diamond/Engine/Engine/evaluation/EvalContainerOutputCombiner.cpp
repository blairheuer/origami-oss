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

#include "EvalContainerOutputCombiner.h"

#include <diamond/DEReport/DEReport.h>
#include "EvalPort.h"

namespace diamond::engine {
void EvalContainerOutputCombiner::combineLoop(
    EvalPort* port,
    const Loop& loop,
    const bool dirty) {
  auto currentIt = outputLoops_.find(port);
  if (port->execPort()->loopBehavior() == PortLoopBehavior::OutputAppend) {
    // Append output loops onto previous output loops
    if (currentIt == outputLoops_.end()) {
      // Does not already exist, so just copy entire loop
      outputLoops_[port] = std::make_pair(dirty, loop);
    } else {
      // Already exists, so append loop to existing result.
      if (dirty) {
        // Note that this loop was dirty so we can know if any was dirty at the
        // end.
        currentIt->second.first = dirty;
      }
      currentIt->second.second.insert(
          currentIt->second.second.end(), loop.begin(), loop.end());
    }
  } else {
    DEReportMustFix(
        "Unsupport output port loop behavior for combining loops. Loop ignored.");
  }
}

folly::F14FastMap<EvalPort*, Loop> EvalContainerOutputCombiner::combinedLoops(
    const bool forceDirty) {
  folly::F14FastMap<EvalPort*, Loop> result;

  // Collect any loops that were dirty.
  for (auto& pair : outputLoops_) {
    if (forceDirty || pair.second.first) {
      result[pair.first] = pair.second.second;
    }
  }

  return result;
}
} // namespace diamond::engine
