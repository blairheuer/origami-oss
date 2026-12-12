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

#include "CopyPortValueUtils.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/LoopUtils.h>
#include "EvalPort.h"

namespace diamond::engine {
void copyPortValues(
    const folly::fbvector<EvalPort>& readFromPorts,
    folly::fbvector<EvalPort>& writeToPorts,
    EvaluationObserver* const writeObserver,
    const FrameNumber currentFrame,
    const bool forceDirty,
    const LoopIndex loopIndex) {
  // NOTE: This assumes the port counts match (which come from the instance and
  // main), so we can walk the two vectors to have the corresponding ports. This
  // should be true, unless we added auto-props on the end to the instance,
  // which will just not be reached and are read manually by virtual sublayer
  // logic, so assert we have at least as many.
  if (writeToPorts.size() > readFromPorts.size()) {
    DEReportMustFix(
        "More writeToPorts than readFromPorts so some will not be written to.");
  }

  // Iterate over the ports together, so we can read from one port and write to
  // the other.
  const auto* readFromPortIt = readFromPorts.begin();
  auto* writeToPortIt = writeToPorts.begin();
  for (; readFromPortIt != readFromPorts.end() &&
       writeToPortIt != writeToPorts.end();
       ++readFromPortIt, ++writeToPortIt) {
    // Skip if the port is not dirty.
    // NOTE: If the port is handled by the virtual sublayer, it could be written
    // to AFTER we handle this container, so it is not yet dirty, but the dirty
    // state will be cleared before getting back to this next frame, so we
    // always have to copy those ports.
    if (!forceDirty &&
        !readFromPortIt->execPort()->isHandledByVirtualSublayer() &&
        !readFromPortIt->isDirty(currentFrame)) {
      continue;
    }
    // Get the loop from the port.
    const auto& loop = readFromPortIt->readLoop();
    const TypeInfo& typeInfo = readFromPortIt->execPort()->typeInfo();
    if (loopIndex != LoopMaxCount &&
        readFromPortIt->execPort()->usesInputLoopBehavior() &&
        loop.size() > 1) {
      // Write the value for the specified loop index on the write port/writer,
      // if loopIndex specified, this port loops the patch, and value is looped.
      // Cast to the read port type so that we enforce any type on outside of
      // component.
      const Value& value = valueAtLoopIndexCasting(loop, loopIndex, typeInfo);
      writeToPortIt->writeLoop(Loop{value}, currentFrame, writeObserver);
    } else {
      // Write the full loop on the write port/write port value manager.
      // Cast to the read port type so that we enforce any type on outside of
      // component.
      Loop outputLoop = loop;
      const LoopCount outputLoopCount = outputLoop.size();
      for (LoopIndex outputLoopIdx = 0; outputLoopIdx < outputLoopCount;
           ++outputLoopIdx) {
        const Value& value = valueAtLoopIndex(outputLoop, outputLoopIdx);
        if (shouldCastValueToType(value, typeInfo)) {
          outputLoop[outputLoopIdx] = castValueToType(value, typeInfo);
        }
      }
      writeToPortIt->writeLoop(
          std::move(outputLoop), currentFrame, writeObserver);
    }
  }
}
} // namespace diamond::engine
