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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/types.h>
#include <folly/Utility.h>
#include <folly/container/F14Map-fwd.h>
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
struct Connection;

/// Interface for the object that handles evaluation observation.
class IEvaluationObserver : public folly::NonCopyableNonMovable {
 public:
  /// The instance path for the scope that we are observing.
  virtual const PatchIndexPath& instancePath(void) const = 0;

  /// The loop index that we are observing.
  virtual LoopIndex loopIndex(void) const = 0;

  /// Adds the changed values and removed values to the containers, then clears
  /// the current set of changed values and removed values.
  virtual void transferChangedValues(
      DValueMap& changedContainer,
      folly::F14FastSet<PortID>& removedContainer,
      folly::F14FastSet<PortID>& loopedPortIDs,
      DLoopMap& fullLoopValues,
      folly::F14FastMap<ID, LoopCount>& patchLoopCounts,
      folly::F14FastMap<ID, LoopCount>& layerLoopCounts,
      std::vector<Connection>& backwardsEdges,
      folly::F14FastMap<PatchID, Float>& evaluationTimes) = 0;

  virtual ~IEvaluationObserver() = default;
};
} // namespace diamond::engine
