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

#include <vector>

#include <diamond/foundation/graph.h>
#include "portmap.h"
#include "topological_sort.h"

namespace diamond::engine {
struct EvaluationPlan final {
  // Map of ports to their delayed source ports.
  std::shared_ptr<const PortToDelayedSourceMap> portToDelayedSourceMap;

  // All backwards edges
  std::shared_ptr<const BackwardsEdges> backwardsEdges;
};

// Find seeds -> Solve graph recursively -> Determine port lookup
EvaluationPlan evaluationPlanForGraph(const Patch& graph, ExecPatch& evalGraph);
} // namespace diamond::engine
