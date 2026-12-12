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
#include <folly/container/F14Map.h>

namespace diamond::engine {
class EvalPort;

/// Combines output values from multiple EvalContainers for the same
/// EvalContainerInstance.
class EvalContainerOutputCombiner final {
 public:
  /// Combines the loop for the port, noting whether this was dirty.
  void combineLoop(EvalPort* port, const Loop& loop, const bool dirty);

  /// The combined loops that have been collected that have changed.
  /// Optionally specify to force consider all loops as dirty. Use this if the
  /// loop count may have changed as a smaller loop with the same values would
  /// not know it has changed.
  folly::F14FastMap<EvalPort*, Loop> combinedLoops(
      const bool forceDirty = false);

 private:
  /// Stores the output loops and whether any of them were dirty,
  /// combined based on the port loop behavior.
  folly::F14FastMap<EvalPort*, std::pair<bool, Loop>> outputLoops_;
};
} // namespace diamond::engine
