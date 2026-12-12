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

#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map-fwd.h>
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
class EvalContainerInstance;
class EvalLayerRootInstance;
class ILayerIsInteractiveProvider;
class ILayerIsHoverableProvider;
class ResourceManager;
struct RenderStateBuilderConfig;
struct RenderState;
struct RenderLayer;
struct RenderLayerHierarchy;
struct PathIndexPath;

class IRenderStateProvider {
 public:
  /// Returns the layer with the PatchIndexPath.
  /// Should be called when layer is known to exist, but call
  /// RenderLayer::isValid to confirm.
  virtual const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const = 0;

  virtual const RenderLayerHierarchy& rootHierarchy(void) const = 0;

  /// Returns the loop count for the layer. If none is found, we will return the
  /// default loop count, which is likely the previous loop count passed in to
  /// make sure that loop counts persist whenever layers are temporarily
  /// disabled.
  virtual LoopCount layerLoopCount(
      const PatchIndexPath& path,
      const LoopCount defaultLoopCount) const = 0;

  /// Returns all layer loop counts for the given container.
  virtual const folly::F14FastMap<ID, LoopCount>& layerLoopCountsForContainer(
      const PatchIndexPath& containerPath) const = 0;

  /// Returns the number of render layers
  virtual size_t totalLayerCount(void) const = 0;

  virtual void computeRenderState(
      const EvalContainerInstance* const containerInstance,
      EvalLayerRootInstance* const evalLayerRootInstance,
      const std::shared_ptr<const ResourceManager>& resourceManager,
      const RenderStateBuilderConfig& config,
      const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
      const ILayerIsHoverableProvider* const layerIsHoverableProvider,
      const folly::F14FastSet<PatchID>& artboardIDs,
      const bool forceUpdate,
      const FrameNumber currentFrame) = 0;

  /// Returns the set of layer paths with updated loop counts last time we
  /// computed render state.
  virtual const folly::F14FastSet<PatchIndexPath>& layersWithUpdatedLoopCount(
      void) const = 0;

  /// Returns the set of layer paths with updated info last time we computed
  /// render state.
  virtual const folly::F14FastSet<PatchIndexPath>& layersWithUpdatedInfo(
      void) const = 0;

  /// Returns whether the layer hierarchy changed on the given frame number.
  virtual const bool layerHierarchyChangedOnFrame(
      const FrameNumber frame) const = 0;

  virtual ~IRenderStateProvider() {}
};
} // namespace diamond::engine
