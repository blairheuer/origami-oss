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

#include "LayerValueUtils.h"

#include <diamond/foundation/defs.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
PatchID patchIDForLayerValue(const Value& layerValue) {
  if (layerValue.type() == Type::PATCH_INDEX_PATH) {
    const PatchIndexPath layerPath = layerValue;
    return layerPath.lastPatchID();
  } else {
    return (PatchID)layerValue;
  }
}

PatchIndexPath patchIndexPathForLayerValue(
    const Value& layerValue,
    const PatchIndexPath& containerPatchIndexPath,
    const folly::F14FastSet<PatchID>& containerRootLayerIDs,
    const bool containerIsLoopable,
    const LoopIndex loopIndex) {
  // If the value is already a patch index path, then use it!
  if (layerValue.type() == Type::PATCH_INDEX_PATH) {
    const PatchIndexPath layerPath = layerValue;
    if (containerIsLoopable && layerPath.lastLoopIndex() != LoopIndexAny &&
        containerRootLayerIDs.contains(layerPath.lastPatchID())) {
      // If this layer path has a loop index specified and is for one of the
      // container's root layer ids and this is a new loopable component, then
      // it is meant to indicate the container itself and the loopIndex is the
      // one for this loop instance and should be kept and returned as is.
      return layerPath;
    } else if (
        loopIndex == LoopIndexAny ||
        layerPath.lastLoopIndex() != LoopIndexAny) {
      // If loopIndex is set to any or the layer path is already set to a
      // specific loopIndex, then return the existing path as is.
      return layerPath;
    } else {
      // If loopIndex is specified, return the existing path with that loop
      // index.
      return layerPath.withLastLoopIndex(loopIndex);
    }
  }

  // Cast the value to an identifier.
  const ID layerID = layerValue;

  // If the identifier is invalid, then return an empty path.
  if (layerID == IDInvalid) {
    return emptyPatchIndexPath();
  }

  // If this layer identifier is one of the container's root layer ids, then it
  // is meant to indicate the container itself and should return the container's
  // patch index path instead of making this a child of that.
  if (containerRootLayerIDs.contains(layerID)) {
    if (containerIsLoopable) {
      // Loopable, so this should refer to this specific loop index.
      return containerPatchIndexPath;
    } else {
      // Not loopable, so should refer to any so that it can be looped.
      return containerPatchIndexPath.withLastLoopIndex(LoopIndexAny);
    }
  }

  // Return as a child of the container, using specified loop index, which could
  // be LoopIndexAny to indicate that it is not a specific loop index.
  return containerPatchIndexPath.child(layerID, loopIndex);
}

Loop remapStaticLayerLoopForContainer(
    const Loop& staticLoop,
    const PatchIndexPath& containerPatchIndexPath,
    const folly::F14FastSet<PatchID>& containerRootLayerIDs,
    const bool containerIsLoopable) {
  Loop remappedLoop;
  remappedLoop.reserve(staticLoop.size());
  for (const Value& staticValue : staticLoop) {
    remappedLoop.push_back(patchIndexPathForLayerValue(
        staticValue,
        containerPatchIndexPath,
        containerRootLayerIDs,
        containerIsLoopable));
  }
  return remappedLoop;
}
} // namespace diamond::engine
