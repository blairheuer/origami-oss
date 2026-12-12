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

#include <map>

#include <diamond/foundation/ExecPort.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include "topological_sort.h"

namespace diamond::engine {
struct ExecPatch;
struct Patch;

/// Map of pointers to ports.
using PortMap = folly::F14FastMap<PortID, ExecPort*>;

/// Map of pointers to actual stored ports.
using PortStorageMap = folly::F14FastMap<PortID, ExecPort>;

/// Map of port pointers to other port pointers.
using PortToDelayedSourceMap = std::multimap<ExecPort*, ExecPort*>;

PortToDelayedSourceMap recordReadsAndWritesFromPorts(
    const Patch& container,
    const std::shared_ptr<const BackwardsEdges>& backwardsEdges,
    const std::shared_ptr<const PortMap>& execPorts);

PortMap createPortMap(ExecPatch& container);
} // namespace diamond::engine
