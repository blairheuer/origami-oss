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

#include <list>

#include <diamond/foundation/types.h>
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
namespace renderer {
class IntermediateLayer;
} // namespace renderer

class EvalLayerRootInstance;

namespace EvalLayerEnumerator {
/// Updates IntermediateLayers based on current values in EvalLayer hierarchy
/// starting with the specified EvalLayerRootInstance. Returns whether any
/// intermediate layers were added or removed.
bool updateIntermediateLayers(
    EvalLayerRootInstance* const rootEvalLayer,
    std::list<renderer::IntermediateLayer>& intermediateLayers,
    const folly::F14FastSet<PatchID>& forceEnableArtboardIDs,
    const bool forceUpdate,
    const FrameNumber currentFrame);
} // namespace EvalLayerEnumerator
} // namespace diamond::engine
