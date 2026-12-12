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

#include "VirtualSublayerUtils.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/ExecPort.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <folly/FBVector.h>
#include "../execution/ExecPatchInstance.h"
#include "EvalBuiltinInstance.h"
#include "EvalContainer.h"
#include "EvalContainerInstance.h"
#include "VirtualSublayerUtils.h"

namespace diamond::engine {
static inline bool virtualPortMatchesPort(
    const ExecPort& virtualPort,
    const ExecPort& otherPort) {
  // We only care about tag equality for matching up virtual ports to other
  // ports.
  return virtualPort.tag() == otherPort.tag();
}

static inline folly::fbvector<EvalPatchInstance*> sublayerInstancesHelper(
    const std::vector<PatchID>& sublayerIDs,
    EvalContainer* const parentContainer) {
  folly::fbvector<EvalPatchInstance*> sublayers;
  sublayers.reserve(sublayerIDs.size());
  for (const auto sublayerID : sublayerIDs) {
    if (auto* const sublayer =
            parentContainer->childInstanceWithID(sublayerID)) {
      sublayers.emplace_back(sublayer);
    }
  }
  return sublayers;
}

void recordWritesFromVirtualLayerToSublayers(
    const EvalPatchInstance* const virtualInstance,
    const std::vector<PatchID>& sublayerIDs,
    EvalContainer* const parentContainer,
    EvalContainerInstance* const parentContainerInstance,
    const FrameNumber currentFrame) {
  // Load these upfront to avoid loading for each virtual port.
  folly::fbvector<EvalPatchInstance*> sublayers =
      sublayerInstancesHelper(sublayerIDs, parentContainer);

  for (const auto& virtualPort : virtualInstance->inputs()) {
    // Note: Unfortunately, we cannot skip if the virtual port is not dirty
    // because we don't know if the sublayers have changed and a new sublayer
    // needs the value written.
    LoopIndex loopReadIndex = 0;
    const auto& loop = virtualPort.readLoop();

    // Iterate over sublayers then iterate over ports to find the port that
    // matches the virtual port.
    for (auto* sublayer : sublayers) {
      const LoopCount sublayerLoopCount = sublayer->loopCount();
      for (auto& writeToPort : sublayer->inputs()) {
        if (writeToPort.execPort()->readsFromID() != IDInvalid) {
          // Skip if port is bound.
          continue;
        }
        if (virtualPortMatchesPort(
                *virtualPort.execPort(), *writeToPort.execPort())) {
          Loop sublayerLoop = loopRange(loop, loopReadIndex, sublayerLoopCount);
          parentContainer->recordDelayedWrite(
              &writeToPort, std::move(sublayerLoop));
          break; // stop iterating over ports if found, not expecting to have
                 // multiple ports of the same tag and type.
        }
      }
      // Advance by however many loops this sublayer has.
      loopReadIndex += sublayerLoopCount;
    }
  }
}

[[nodiscard]] static inline bool copyPortValuesHelper(
    const EvalPort& virtualPort,
    const folly::fbvector<EvalPort>& sublayerPorts,
    Loop& loopToWrite,
    const LoopCount sublayerLoopCount) {
  for (const auto& port : sublayerPorts) {
    if (virtualPortMatchesPort(*virtualPort.execPort(), *port.execPort())) {
      const Loop& loop = port.readLoop();
      for (LoopIndex index = 0; index < sublayerLoopCount; index++) {
        loopToWrite.emplace_back(valueAtLoopIndex(loop, index));
      }
      return true;
    }
  }
  return false;
}

void copyPortValuesToVirtualLayerFromSublayers(
    const std::vector<PatchID>& sublayerIDs,
    EvalContainer* const parentContainer,
    EvalPatchInstance* const virtualInstance,
    EvaluationObserver* const writeObserver,
    const FrameNumber currentFrame) {
  // Load these upfront to avoid loading for each virtual port.
  folly::fbvector<EvalPatchInstance*> sublayers =
      sublayerInstancesHelper(sublayerIDs, parentContainer);

  // Go thru virtual sublayer outputs and find similar ports on the sublayer
  // inputs Note: We can potentially improve the performance of this by having a
  // map of port tags to inputs instead of going thru them every time.
  for (auto& virtualPort : virtualInstance->outputs()) {
    // loopToWrite will be a loop with the values of all the sublayers.
    Loop loopToWrite;
    // The resulting loop may be larger due to looped sublayers, but will be at
    // least this size.
    loopToWrite.reserve(sublayerIDs.size());

    for (const auto* sublayer : sublayers) {
      bool matchingPortFound = false;
      const LoopCount sublayerLoopCount = sublayer->loopCount();

      // First, look through outputs
      if (!matchingPortFound) {
        matchingPortFound = copyPortValuesHelper(
            virtualPort, sublayer->outputs(), loopToWrite, sublayerLoopCount);
      }

      // Next, look through inputs if nothing found in outputs.
      if (!matchingPortFound) {
        matchingPortFound = copyPortValuesHelper(
            virtualPort, sublayer->inputs(), loopToWrite, sublayerLoopCount);
      }

      if (!matchingPortFound) {
        // If port is not available, add null value(s) to keep a consistent
        // number of loop values and sublayers.
        for (LoopIndex index = 0; index < sublayerLoopCount; index++) {
          loopToWrite.emplace_back(nullValue());
        }
      }
    }

    // Now  write the full loop with all the sublayers values to the virtual
    // port.
    virtualPort.writeLoop(loopToWrite, currentFrame, writeObserver);
  }
}

// Only use this helper if you do not already have the instance for the
// sublayer.
inline static LoopCount sublayerLoopCountHelper(
    const PatchID sublayerID,
    const EvalContainer* const parentContainer) {
  if (const auto* sublayer = parentContainer->childInstanceWithID(sublayerID)) {
    return sublayer->loopCount();
  }
  // If we cannot find the sublayer, we assume it has a loop count of 1.
  DEReportMustFix(
      "Unable to find sublayer to determine virtual sublayer loop count.");
  return 1;
}

LoopCount virtualSublayersLoopCount(
    const std::vector<PatchID>& sublayerIDs,
    const EvalContainer* const parentContainer) {
  if (sublayerIDs.empty()) {
    return 1;
  }

  LoopCount loopCount = 0;
  for (const auto sublayerID : sublayerIDs) {
    loopCount += sublayerLoopCountHelper(sublayerID, parentContainer);
  }
  return loopCount;
}

std::vector<PatchIndexPath> virtualSublayerComputeSublayerPaths(
    const std::vector<PatchID>& sublayerIDs,
    const EvalContainer* const parentContainer) {
  std::vector<PatchIndexPath> result;
  result.reserve(sublayerIDs.size());

  for (const auto sublayerID : sublayerIDs) {
    const LoopCount sublayerLoopCount =
        sublayerLoopCountHelper(sublayerID, parentContainer);
    for (LoopIndex currentLoopIndex = 0; currentLoopIndex < sublayerLoopCount;
         currentLoopIndex++) {
      result.emplace_back(parentContainer->patchIndexPath().child(
          sublayerID, currentLoopIndex));
    }
  }

  return result;
}
} // namespace diamond::engine
