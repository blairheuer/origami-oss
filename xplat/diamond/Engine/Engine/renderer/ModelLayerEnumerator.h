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

#include <functional>
#include <optional>
#include <vector>

#include <diamond/foundation/graph.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "IntermediateLayer.h"

namespace diamond::engine {
class EvalContainer;
class EvalContainerInstance;

namespace renderer {
class BuildRecursiveContext;
struct IntermediateLayerLoopContext;
struct IntermediateLayerSlice;
struct BuildRecursiveResult;

class ModelLayerEnumerator final {
 public:
  explicit ModelLayerEnumerator(
      folly::F14FastSet<PatchID> forceEnableArtboardIDs);

  // Builds the IntermediateLayer hierarchy in flat vector for the root layer,
  // must pass composition root. Returns a boolean indicating whether any
  // IntermediateLayer was created or destroyed. False means no change.
  bool updateIntermediateLayers(
      const ModelLayer& root,
      const EvalContainerInstance* const containerInstance,
      const FrameNumber currentFrame,
      std::list<IntermediateLayer>& layersToUpdate);

 private:
  BuildRecursiveResult buildRecursive(
      const ModelLayer& layer,
      IntermediateLayerSlice& slice,
      const IntermediateLayerLoopContext& parentLoopContext,
      const BuildRecursiveContext& context,
      const BuildRecursiveContext& sublayerPlaceholderContainerContext,
      const std::vector<ModelLayer>& sublayerPlaceholderSublayers,
      const FrameNumber currentFrame,
      const std::optional<PatchIndexPath> renamedPatchIndexPath = std::nullopt);

  // The artboards to force enable rendering so that we can display even if not
  // presented.
  const folly::F14FastSet<PatchID> forceEnabledArtboardIDs_;

  // Force enables layers for the given artboard component instance. Note that
  // this will record main identifiers, so it might repeat for artboards, but we
  // only ever do all or no artboards, so this is okay.
  void forceEnableLayersForArtboard(
      const EvalContainerInstance* const componentInstance);

  // The layers that are force enabled to render, usually as the result of an
  // artboard being forced to render.
  folly::F14FastSet<PatchID> forceEnabledLayerIDs_;
};
} // namespace renderer
} // namespace diamond::engine
