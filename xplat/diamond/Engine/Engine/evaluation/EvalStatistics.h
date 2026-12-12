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

#include <cstdint>

#include <diamond/foundation/builtins_generated.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
/// Statistics gathered for an instance inside EvalStatistics.
struct EvalInstanceStatistics {
  /// The total number of instances for this builtin or component.
  uint64_t instanceCount;
  /// The total loop count of all instances for this builtin or component.
  uint64_t loopCount;
  /// The total time spent evaluating instances of this builtin or component.
  /// Note that for components, this is inclusive of all builtins/components
  /// inside a component.
  double evaluationTime;
};

/// Statistics collected during evaluation.
struct EvalStatistics {
  /// Whether to gather statistics
  bool enabled = true;
  /// The number of layers rendered.
  uint64_t totalLayerCount = 0;
  /// Stats for builtin evaluation.
  folly::F14FastMap<Builtin, EvalInstanceStatistics> builtinStatistics;
  /// Stats for component evaluation.
  folly::F14FastMap<std::string, EvalInstanceStatistics> componentStatistics;
};
} // namespace diamond::engine
