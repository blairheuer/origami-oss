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
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {

/// The current values of one container instance, read once for a tool (such as
/// the MCP server) without touching the editor's value observer.
struct ObservedValuesSnapshot final {
  /// Every output in the container and the inputs they write to, at the
  /// requested loop index.
  DValueMap portValues;
  /// The whole loop of the requested full loop ports that are looped.
  DLoopMap fullLoopValues;
  /// The ports whose value is a loop.
  folly::F14FastSet<PortID> loopedPortIDs;
  folly::F14FastMap<ID, LoopCount> patchLoopCounts;
  folly::F14FastMap<ID, LoopCount> layerLoopCounts;
};

} // namespace diamond::engine
