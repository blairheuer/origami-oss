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

#include <diamond/foundation/builtins_generated.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include <yoga/Yoga.h>
#include "CachedRenderState.h"
#include "ILayerIsHoverableProvider.h"
#include "ILayerIsInteractiveProvider.h"
#include "IRenderStateProvider.h"
#include "ITestRenderStateBuilder.h"
#include "occlusion_culling.h"

namespace diamond::engine {
class EvalContainerInstance;
class EvalLayerRootInstance;
class ILayerIsInteractiveProvider;
class ILayerIsHoverableProvider;
class ResourceManager;
struct ExecPatch;
struct RenderStateBuilderConfig;
struct RenderState;
struct ModelLayer;

namespace renderer {
struct CachedRenderStateSubHierarchy;
}

class RenderStateBuilder final : public IRenderStateProvider,
                                 public ITestRenderStateBuilder {
 public:
  RenderStateBuilder();

  void computeRenderState(
      const EvalContainerInstance* const containerInstance,
      EvalLayerRootInstance* const evalLayerRootInstance,
      const std::shared_ptr<const ResourceManager>& resourceManager,
      const RenderStateBuilderConfig& config,
      const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
      const ILayerIsHoverableProvider* const layerIsHoverableProvider,
      const folly::F14FastSet<PatchID>& artboardIDs,
      const bool forceUpdate,
      const FrameNumber currentFrame) override;

  /// Returns the layer with the PatchIndexPath.
  /// Should be called when layer is known to exist, but call
  /// RenderLayer::isValid to confirm.
  const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const override;

  const RenderLayerHierarchy& rootHierarchy(void) const override;

  /// Returns the loop count for the layer. If none is found, we will return the
  /// default loop count, which is likely the previous loop count passed in to
  /// make sure that loop counts persist whenever layers are temporarily
  /// disabled.
  LoopCount layerLoopCount(
      const PatchIndexPath& path,
      const LoopCount defaultLoopCount) const override;

  /// Returns all layer loop counts for the given container.
  const folly::F14FastMap<ID, LoopCount>& layerLoopCountsForContainer(
      const PatchIndexPath& containerPath) const override;

  /// Returns the number of render layers
  size_t totalLayerCount(void) const override;

  RenderState getSparseRenderState(
      const FrameNumber includeChangesAfterFrame) const;

  /// Returns the set of layer paths with updated loop counts last time we
  /// computed render state. Note that this assumes that layers have a loop
  /// count of 1 by default, so if a layer is first seen with a loop count of 1,
  /// it will not be included in the set of layers with an updated loop count.
  /// If a layer is first seen with a loop count other than 1, it will be
  /// included and if a layer changes its loop count to anything including to
  /// and from 1, it will be included.
  const folly::F14FastSet<PatchIndexPath>& layersWithUpdatedLoopCount(
      void) const override;

  /// Returns the set of layer paths with updated info last time we computed
  /// render state.
  const folly::F14FastSet<PatchIndexPath>& layersWithUpdatedInfo(
      void) const override;

  /// Returns whether the layer hierarchy changed on the given frame number.
  const bool layerHierarchyChangedOnFrame(
      const FrameNumber frame) const override;

#pragma mark - ITestRenderStateBuilder

  const std::list<renderer::IntermediateLayer>& test_intermediateLayers(
      void) const override;
  bool test_intermediateLayersChanged(void) const override;

 private:
  void updateHierarchy(
      const EvalContainerInstance* const containerInstance,
      EvalLayerRootInstance* const evalLayerRootInstance,
      const std::shared_ptr<const ResourceManager>& resourceManager,
      const RenderStateBuilderConfig& config,
      const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
      const ILayerIsHoverableProvider* const layerIsHoverableProvider,
      renderer::CachedRenderStateSubHierarchy& cachedRenderState,
      const ModelLayer& parent,
      bool forceUpdate,
      const FrameNumber currentFrame,
      const folly::F14FastSet<PatchID>& allArtboardIDs,
      const folly::F14FastSet<PatchID>& forceEnabledArtboardIDs);

  void updateRenderRootSubHierachy(
      renderer::CachedRenderStateSubHierarchy& cachedRenderState,
      const folly::F14FastSet<PatchID>& artboardIDs,
      const FrameNumber currentFrame);

  void performOcclusionCullingRecursive(
      renderer::CachedRenderStateSubHierarchy& cachedRenderState,
      const RenderLayerHierarchy& hierarchy,
      renderer::OcclusionTracker& tracker,
      Float offsetX,
      Float offsetY,
      const FrameNumber currentFrame);

  // This is the root layer for the render state.
  RenderLayer rootLayer_ = {};

  // This is to cache the render state hierarchy information, so we don't have
  // to re-calculate it when the render state hasn't changed
  renderer::CachedRenderStateSubHierarchy cachedRenderState_ = {};

  /// The set of layer paths that had an updated loop count last time render
  /// state was built.
  folly::F14FastSet<PatchIndexPath> layersWithUpdatedLoopCount_ = {};

  /// The set of layer paths that had updated last time
  folly::F14FastSet<PatchIndexPath> layersWithUpdatedInfo_ = {};

  /// The last frame that the layer hierarchy changed.
  /// For now, this will always be updated when the layer hierarchy changes, but
  /// it also is updated for other things (like any change to patches in the
  /// document), so it will be noisy, but it is sufficient to know when a layer
  /// may have been added/removed/moved and will fire only on edits.
  FrameNumber layerHierarchyChangedOnFrame_ = 0;

  /// Tracked only for tests to be able to assert whether this changed.
  bool intermediateLayersChanged_;
};
} // namespace diamond::engine
