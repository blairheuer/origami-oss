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

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/render_state.h>
#include <folly/container/F14Set.h>
#include "IntermediateLayer.h"
#include "render_layer_configurator.h"

namespace diamond::engine::renderer {
struct CachedRenderStateSubHierarchy final {
  CachedRenderStateSubHierarchy();
  ~CachedRenderStateSubHierarchy();

  std::list<IntermediateLayer> intermediateLayers;

  /// All artboard identifiers.
  folly::F14FastSet<PatchID> allArtboardIDs;

  /// Artboard identifiers that are force enabled.
  folly::F14FastSet<PatchID> forceEnabledArtboardIDs;

  RenderLayerHierarchy rootHierarchy;

  folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy>
      subHierarchiesByRenderRootPath;

  folly::F14FastMap<PatchIndexPath, std::vector<PatchIndexPath>>
      subHierarchyRenderRootPathsByRootSublayerPath;

  folly::F14NodeMap<PatchIndexPath, RenderLayerConfigurator> configurators;

  folly::F14FastMap<PatchIndexPath, folly::F14FastMap<ID, LoopCount>>
      loopCounts_;

  Float screenScale;

  YGNodeRef yogaRoot;
  YGConfigRef yogaConfig;

  /// Returns the RenderLayer for the given PatchIndexPath.
  /// Check if RenderLayer::isValid() to confirm it exists before using.
  const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& layerPath) const;
  RenderLayer& getLayerMustCheckIfValid(const PatchIndexPath& layerPath);

  /// Returns the RenderLayerConfigurator for the given PatchIndexPath.
  /// Check if RenderLayerConfigurator::isValid() to confirm it exists before
  /// using.
  RenderLayerConfigurator& getConfigurator(const PatchIndexPath& layerPath);

  // We don't allow this to copy because it is also in charge of deleting
  // resources like Yoga contexts
  CachedRenderStateSubHierarchy(const CachedRenderStateSubHierarchy&) = delete;
};
} // namespace diamond::engine::renderer
