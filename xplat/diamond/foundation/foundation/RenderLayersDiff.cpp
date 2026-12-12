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

#include "RenderLayersDiff.h"

#include <vector>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/render_layer_generated.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
const RenderLayer& RenderLayersDiff::getLayerMustCheckIfValid(
    const PatchIndexPath& path) const {
  return folly::get_ref_default(addedLayers, path, invalidRenderLayer());
}

const RenderLayer& RenderLayersDiff::getLayerMustCheckIfValid(
    const PatchID legacyPatchID,
    const LoopIndex loopIndex) const {
  for (const auto& [path, layer] : addedLayers) {
    if (path.legacyPatchID() == legacyPatchID &&
        path.legacyLoopIndex() == loopIndex) {
      return layer;
    }
  }

  // if not found.
  return invalidRenderLayer();
}

bool RenderLayersDiff::empty() const {
  return (
      changedLayers.empty() && addedLayers.empty() &&
      addedHierarchies.empty() && removedTopLevelLayers.empty());
}

void RenderLayersDiff::merge(const RenderLayersDiff& diff) {
  changedLayers.insert(diff.changedLayers.begin(), diff.changedLayers.end());
  addedLayers.insert(diff.addedLayers.begin(), diff.addedLayers.end());
  addedHierarchies.insert(
      addedHierarchies.end(),
      diff.addedHierarchies.begin(),
      diff.addedHierarchies.end());
  removedTopLevelLayers.insert(
      removedTopLevelLayers.end(),
      diff.removedTopLevelLayers.begin(),
      diff.removedTopLevelLayers.end());
}
} // namespace diamond::engine
