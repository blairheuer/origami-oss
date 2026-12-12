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

#include <diamond/foundation/IRenderLayerGetter.h>
#include <diamond/foundation/render_layer.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
struct PatchIndexPath;

struct RenderLayersDiff final : public IRenderLayerGetter {
 public:
  folly::
      F14FastMap<diamond::engine::PatchIndexPath, diamond::engine::RenderLayer>
          changedLayers = {};
  folly::
      F14FastMap<diamond::engine::PatchIndexPath, diamond::engine::RenderLayer>
          addedLayers = {};
  std::vector<diamond::engine::RenderLayerSubHierarchy> addedHierarchies;
  std::vector<diamond::engine::PatchIndexPath> removedTopLevelLayers;

  /// Takes another RenderLayerDiff and merges all the properties.
  /// Note: As this is usually handled on the engine side, where perf is a
  /// bigger constraint right now, this method doesn't do any extra work to
  /// avoid duplicates on the merge for example. Currently the Renderer is
  /// responsible for handle those cases.
  void merge(const RenderLayersDiff& diff);

  [[nodiscard]] bool empty() const;
  [[nodiscard]] const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const override;
  [[nodiscard]] const RenderLayer& getLayerMustCheckIfValid(
      const PatchID legacyPatchID,
      const LoopIndex loopIndex) const override;
};
} // namespace diamond::engine
