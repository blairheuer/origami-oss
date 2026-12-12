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
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
struct PatchIndexPath;
struct Value;

/// Returns the main patch identifier for the layer value. If the value is a
/// PatchIndexPath then this is the last patch identifier, otherwise, we just
/// cast to an identifier.
PatchID patchIDForLayerValue(const Value& layerValue);

/// Determines the PatchIndexPath for a layer value taking into consideration
/// that root layers inside of containers can masquerade as the container
/// themselves. By default, if the layerValue is a single identifier, we will
/// specify LoopIndexAny for the loopIndex on the path to indicate that it can
/// apply to any loop index, but you can specify this value if you know which
/// loop index you want to reference.
PatchIndexPath patchIndexPathForLayerValue(
    const Value& layerValue,
    const PatchIndexPath& containerPatchIndexPath,
    const folly::F14FastSet<PatchID>& containerRootLayerIDs,
    const bool containerIsLoopable,
    const LoopIndex loopIndex = LoopIndexAny);

/// Helper that remaps a static layer loop for a container. Static values have
/// the layer identifier but need to be remapped to the full PatchIndexPath for
/// the layer instance.
Loop remapStaticLayerLoopForContainer(
    const Loop& staticLoop,
    const PatchIndexPath& containerPatchIndexPath,
    const folly::F14FastSet<PatchID>& containerRootLayerIDs,
    const bool containerIsLoopable);
} // namespace diamond::engine
