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

#include <sstream>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/render_state_generated.h>
#include <folly/MapUtil.h>

#include "render_layer.h"

namespace diamond::engine {
RenderState::RenderState(const FrameNumber sparseUpdateAfterFrame)
    : // Initialize layer map to be a power of 2
      layers(128),
      sparseUpdateAfterFrame(sparseUpdateAfterFrame) {}

#pragma mark - Convenience methods

const RenderLayer& RenderState::getLayerMustCheckIfValid(
    const PatchIndexPath& path) const {
  return folly::get_ref_default(layers, path, invalidRenderLayer());
}

const RenderLayer& RenderState::getLayerMustCheckIfValid(
    const PatchID legacyPatchID,
    const LoopIndex loopIndex) const {
  for (const auto& [path, layer] : layers) {
    if (path.legacyPatchID() == legacyPatchID &&
        path.legacyLoopIndex() == loopIndex) {
      return layer;
    }
  }

  // if not found.
  return invalidRenderLayer();
}

static bool isVideoLayer(const diamond::engine::RenderLayerType type) {
  return type == diamond::engine::RenderLayerType::VIDEO ||
      type == diamond::engine::RenderLayerType::HLS;
}
void RenderState::addLayer(const RenderLayer& renderLayer) {
  // PatchIndexPath based storage
  layers[renderLayer.layerPath] = renderLayer;
  processLayerForVideo_(renderLayer);
}

void RenderState::processLayerForVideo_(const RenderLayer& renderLayer) {
  if (isVideoLayer(renderLayer.type)) {
    videoLayerPaths_.insert(renderLayer.layerPath);
  }
}

void RenderState::removeLayerAtPath_(const PatchIndexPath& layerPath) {
  layers.erase(layerPath);
  videoLayerPaths_.erase(layerPath);
}

void RenderState::setHierarchyForRenderRootID(
    const ID renderRootID,
    RenderLayerHierarchy renderRootHierarchy) {
  subHierarchiesByRenderRootIdentifier[renderRootID] =
      std::move(renderRootHierarchy);
}

RenderLayerHierarchy* _Nullable RenderState::getHierarchyForRenderRootID(
    const ID renderRootID) const {
  const auto& it = subHierarchiesByRenderRootIdentifier.find(renderRootID);
  if (it == subHierarchiesByRenderRootIdentifier.end()) {
    return nullptr;
  }
  return const_cast<RenderLayerHierarchy*>(&it->second);
}

void RenderState::setRootHierarchy(RenderLayerHierarchy rootHierarchy) {
  hierarchy = std::move(rootHierarchy);
}

const RenderLayerHierarchy& RenderState::rootHierarchy(void) const {
  return hierarchy;
}

const folly::F14FastSet<PatchIndexPath>& RenderState::getVideoLayerPaths()
    const {
  return videoLayerPaths_;
}
void RenderState::enumerateRenderLayers(
    const FrameNumber afterFrameNumber,
    const folly::F14FastSet<PatchIndexPath>& alwaysIncludePaths,
    const std::function<void(const RenderLayer& renderLayer)>& callback) const {
  for (const auto& [path, layer] : layers) {
    if (path.empty()) {
      // Skip the root layer
      continue;
    }
    if (layer.lastDirtiedEngineFrame > afterFrameNumber ||
        alwaysIncludePaths.contains(path)) {
      callback(layer);
    }
  }
}

void RenderState::enumerateRenderRootSubLayers(
    const RenderLayerHierarchy& rootHierarchy,
    const FrameNumber afterFrameNumber,
    const folly::F14FastSet<PatchIndexPath>& alwaysIncludePaths,
    const std::function<void(const RenderLayer& renderLayer)>& callback) const {
  // Ignoring root layer and processing sublayers and masklayers
  for (const auto& subLayer : rootHierarchy.sublayers) {
    enumerateRenderLayerHierarchy(
        subLayer, afterFrameNumber, alwaysIncludePaths, callback);
  }

  for (const auto& maskLayer : rootHierarchy.maskedLayers) {
    enumerateRenderLayerHierarchy(
        maskLayer, afterFrameNumber, alwaysIncludePaths, callback);
  }
}

void RenderState::enumerateRenderLayerHierarchy(
    const RenderLayerHierarchy& renderLayerHierarchy,
    const FrameNumber afterFrameNumber,
    const folly::F14FastSet<PatchIndexPath>& alwaysIncludePaths,
    const std::function<void(const RenderLayer&)>& callback) const {
  // Process the layer
  const auto& layerPath = renderLayerHierarchy.layerPath;
  const auto& layer = getLayerMustCheckIfValid(layerPath);
  if (layer.isValid()) {
    if (layer.lastDirtiedEngineFrame > afterFrameNumber ||
        alwaysIncludePaths.contains(layerPath)) {
      callback(layer);
    }
  }

  // Recurse on sublayers
  for (const auto& sublayer : renderLayerHierarchy.sublayers) {
    enumerateRenderLayerHierarchy(
        sublayer, afterFrameNumber, alwaysIncludePaths, callback);
  }

  // Recurse on masked layers
  for (const auto& maskLayer : renderLayerHierarchy.maskedLayers) {
    enumerateRenderLayerHierarchy(
        maskLayer, afterFrameNumber, alwaysIncludePaths, callback);
  }
}

size_t RenderState::totalLayerCount(void) const {
  return layers.size();
}

RenderLayersDiff RenderState::diff(const RenderState& newRenderState) const {
  RenderLayersDiff diff;
  folly::F14FastMap<PatchIndexPath, RenderLayer> removedLayers;

  // First pass we need to find the changed layers and removed layers.
  for (auto const& [key, layer] : this->layers) {
    const auto& newLayer = newRenderState.getLayerMustCheckIfValid(key);
    // If newLayer is valid, it means it exists on both renderStates, so we just
    // need to check if there are changes.
    if (newLayer.isValid()) {
      if (newLayer.lastDirtiedEngineFrame != layer.lastDirtiedEngineFrame) {
        if (newLayer != layer) {
          diff.changedLayers[newLayer.layerPath] = newLayer;
        }
      }
    } else { // otherwise, this layer should be removed.
      removedLayers[layer.layerPath] = layer;
    }
  }

  // Second pass is needed to figure out the added layers.
  for (auto const& [key, layer] : newRenderState.layers) {
    const auto& currentLayer = getLayerMustCheckIfValid(key);
    // Add all layers that don't exist on the origin render state.
    if (!currentLayer.isValid()) {
      diff.addedLayers[layer.layerPath] = layer;
    }
  }

  // UNCRUSTIFY_FORMAT_OFF
  // We have the added layers, but we don't know where to add them in the
  // hierarchy yet. But we also don't need to figure out all layers, only the
  // "top-level" ones. For example:
  // - Layer1
  //   - Layer2
  //     - SubLayer1
  //   - Layer3
  //
  // We would have an array of [Layer1, Layer2, Sublayer1, Layer3]
  // where we just need to insert the sublayer hierarchy that starts at Layer1.
  // This loop gets us the top-level layers.
  // UNCRUSTIFY_FORMAT_ON
  const auto& rootHierarchy = newRenderState.rootHierarchy();
  for (auto const& [key, layer] : diff.addedLayers) {
    auto it = diff.addedLayers.find(layer.parentLayerPath);
    // If a layer doesn't have a parent in this map, then is a top-level
    if (it == diff.addedLayers.end()) {
      // Find the RenderLayerHierarchy from this PatchIndexPath:
      auto addedHierarchy = rootHierarchy.subHierarchyFrom(key);
      if (addedHierarchy.has_value()) {
        diff.addedHierarchies.push_back(*addedHierarchy);
      } else {
        // This is pretty bad if we get here. It means that there's an
        // inconsistent state between the LayerHierarchy tree and the map of
        // Layers. assert hard might be an option.
        return {};
      }
    }
  }

  // We need to sort the added hierarchies in case of two or more correspond to
  // the same parent in that case the order in which they are processed by the
  // Renderer matters.
  std::sort(
      std::begin(diff.addedHierarchies),
      std::end(diff.addedHierarchies),
      [](const RenderLayerSubHierarchy& a, const RenderLayerSubHierarchy& b) {
        return a.index < b.index;
      });

  // Similarly with removed layers, we're just interested in the top-level ones
  for (auto const& [key, layer] : removedLayers) {
    auto it = removedLayers.find(layer.parentLayerPath);
    if (it == removedLayers.end()) {
      diff.removedTopLevelLayers.push_back(key);
    }
  }

  return diff;
}

void RenderState::mergeWithDiff(const RenderLayersDiff& diff) {
  for (auto const& [key, layer] : diff.changedLayers) {
    addLayer(layer);
  }

  for (auto const& [key, layer] : diff.addedLayers) {
    addLayer(layer);
  }

  for (auto const& subhierarchy : diff.addedHierarchies) {
    hierarchy.addSubHierarchy(subhierarchy);
  }

  for (auto const& key : diff.removedTopLevelLayers) {
    const auto removedLayers = hierarchy.removeLayer(key);
    for (auto const& idx : removedLayers) {
      removeLayerAtPath_(idx);
    }
  }
}

RenderState RenderState::sparseRenderState(
    const FrameNumber includeChangesAfterFrame) const {
  RenderState partial = {};
  partial.sparseUpdateAfterFrame = includeChangesAfterFrame;

  partial.hierarchy = hierarchy.getSparseCopy(includeChangesAfterFrame);

  partial.subHierarchiesByRenderRootIdentifier.reserve(
      subHierarchiesByRenderRootIdentifier.size());
  for (auto const& [renderRootIdentifier, subHierarchy] :
       subHierarchiesByRenderRootIdentifier) {
    partial.subHierarchiesByRenderRootIdentifier[renderRootIdentifier] =
        subHierarchy.getSparseCopy(includeChangesAfterFrame);
  }

  for (auto const& [key, layer] : layers) {
    if (layer.lastDirtiedEngineFrame > includeChangesAfterFrame) {
      partial.addLayer(layer);
    }
  }

  return partial;
}

static void removeDeletedHierarchyHelper(
    const RenderLayerHierarchy& deleted,
    folly::F14FastMap<PatchIndexPath, RenderLayer>& layers,
    folly::F14FastSet<PatchIndexPath>& videoLayers) {
  layers.erase(deleted.layerPath);
  videoLayers.erase(deleted.layerPath);
  for (const auto& sublayer : deleted.sublayers) {
    removeDeletedHierarchyHelper(sublayer, layers, videoLayers);
  }
  for (const auto& masked : deleted.maskedLayers) {
    removeDeletedHierarchyHelper(masked, layers, videoLayers);
  }
}

/// Filters out layers from the deleted layers set that still exist in the
/// hierarchy.
static void filterDeletedLayersStillInHierarchy(
    const RenderLayerHierarchy& hierarchy,
    folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy>& deletedLayers) {
  // Bail early if there are no deleted layers to filter.
  if (deletedLayers.empty()) {
    return;
  }

  // If the hierachy is one of the deleted layers, filter it out.
  if (deletedLayers.contains(hierarchy.layerPath)) {
    deletedLayers.erase(hierarchy.layerPath);
  }

  // Recurse on each sublayer
  for (const auto& sublayer : hierarchy.sublayers) {
    filterDeletedLayersStillInHierarchy(sublayer, deletedLayers);
    // Stop if no more deleted layers.
    if (deletedLayers.empty()) {
      return;
    }
  }

  // Recurse on each masked layer
  for (const auto& masklayer : hierarchy.maskedLayers) {
    filterDeletedLayersStillInHierarchy(masklayer, deletedLayers);
    // Stop if no more deleted layers.
    if (deletedLayers.empty()) {
      return;
    }
  }
}

const void RenderState::updateWithSparseRenderState(
    const RenderState& sparseRenderState) {
  folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy> deletedHierarchies;

  hierarchy.updateUsingSparseHierarchy(
      sparseRenderState.hierarchy, &deletedHierarchies);

  // There is a race condition where the engine doesn't know
  // about the artboards until canvas is ready. So sometimes there is a state
  // where all the root hierarchy sublayers are added to one artboard, and
  // then removed from that artboard and this causes us to delete layers
  // that are still present in the root hierarchy. So we need it track need to
  // track deleted subhierarchies separately, so we can check if it exist in
  // the root hierarchy before deleting
  folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy> deletedSubHierarchies;

  for (auto const& [renderRootIdentifier, subHierarchy] :
       sparseRenderState.subHierarchiesByRenderRootIdentifier) {
    auto existingHierarchyIt =
        subHierarchiesByRenderRootIdentifier.find(renderRootIdentifier);
    if (existingHierarchyIt != subHierarchiesByRenderRootIdentifier.end()) {
      existingHierarchyIt->second.updateUsingSparseHierarchy(
          subHierarchy, &deletedSubHierarchies);
    } else {
      // Insert as a new hierarchy
      subHierarchiesByRenderRootIdentifier[renderRootIdentifier] = subHierarchy;
    }
  }

  if (!deletedSubHierarchies.empty()) {
    // Merge deleted subhierarchies
    deletedHierarchies.insert(
        deletedSubHierarchies.begin(), deletedSubHierarchies.end());
  }

  // Avoid deleting any layers that still exist in the hierarchy. If
  // layers are moved or re-ordered, we might mark them as deleted as we
  // update the layers and do not see it in the same place. This makes
  // sure that we do not actually delete them if they were just moved.
  filterDeletedLayersStillInHierarchy(hierarchy, deletedHierarchies);

  for (const auto& [layerPath, deletedHierarchy] : deletedHierarchies) {
    removeDeletedHierarchyHelper(deletedHierarchy, layers, videoLayerPaths_);
  }

  // Add the changed layers
  for (auto const& [key, layer] : sparseRenderState.layers) {
    addLayer(layer);
  }
}

FrameNumber RenderState::getIsSparseUpdateAfterFrame() const {
  return sparseUpdateAfterFrame;
}

std::string to_string(const RenderState& r) {
  std::ostringstream os;
  os << r;
  return os.str();
}

std::ostream& operator<<(std::ostream& os, const RenderState& r) {
  os << "RenderState(" << r.getIsSparseUpdateAfterFrame() << ") {" << std::endl;
  os << "rootHierarchy:{" << std::endl;
  os << r.rootHierarchy();
  os << "} //rootHierarchy" << std::endl;
  os << "renderRootHierarchy" << std::endl;
  for (auto const& [renderRootIdentifier, subHierarchy] :
       r.subHierarchiesByRenderRootIdentifier) {
    os << renderRootIdentifier << "{" << std::endl;
    os << subHierarchy;
    os << "} //" << renderRootIdentifier << std::endl;
  }
  os << "} // RenderState";
  return os;
}

std::string RenderState::description() const {
  std::ostringstream oss;
  oss << *this;
  return oss.str();
}

#pragma mark - IRenderLayerInfoGetter
const PatchIndexPath& RenderState::getRootLayerPath(void) const {
  return rootHierarchy().layerPath;
}
} // namespace diamond::engine
