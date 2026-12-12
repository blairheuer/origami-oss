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

#include <optional>

#include <diamond/foundation/IRenderLayerGetter.h>
#include <diamond/foundation/IRenderLayerInfoGetter.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/render_layer.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
struct PatchIndexPath;
struct RenderStateF;
struct RenderLayersDiff;

struct RenderState final : public IRenderLayerGetter,
                           public IRenderLayerInfoGetter {
  RenderState(const FrameNumber sparseUpdateAfterFrame = 0);

#pragma mark - Hierarchy

  /// Sets the hierarchy for the renderRootID.
  void setHierarchyForRenderRootID(
      const ID renderRootID,
      RenderLayerHierarchy renderRootHierarchy);

  /// Returns the hierarchy for the renderRootID, if present.
  RenderLayerHierarchy* getHierarchyForRenderRootID(
      const ID renderRootID) const;

  /// Sets the root hierarchy.
  void setRootHierarchy(RenderLayerHierarchy rootHierarchy);

  /// Returns the root hierarchy.
  const RenderLayerHierarchy& rootHierarchy(void) const;

#pragma mark - Layer

  // enumerate all the render layers (skips root layer) for the viewer
  void enumerateRenderLayers(
      const FrameNumber afterFrameNumber,
      const folly::F14FastSet<PatchIndexPath>& alwaysIncludePaths,
      const std::function<void(const RenderLayer& renderLayer)>& callback)
      const;

  // enumerate the render root sublayers (does not include render root layer)
  // Sublayers for a specific artboard that is used to render canvas
  void enumerateRenderRootSubLayers(
      const RenderLayerHierarchy& rootHierarchy,
      const FrameNumber afterFrameNumber,
      const folly::F14FastSet<PatchIndexPath>& alwaysIncludePaths,
      const std::function<void(const RenderLayer& renderLayer)>& callback)
      const;

  /// Adds a layer to the state, in the right place in the map.
  void addLayer(const RenderLayer& renderLayer);

  const folly::F14FastSet<PatchIndexPath>& getVideoLayerPaths() const;

  /// Returns the layer with the PatchIndexPath.
  /// Should be called when layer is known to exist, but call
  /// RenderLayer::isValid to confirm.
  [[nodiscard]] const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const override;

  [[nodiscard]] const RenderLayer& getLayerMustCheckIfValid(
      const PatchID legacyPatchID,
      const LoopIndex loopIndex) const override;

  /// Returns the total number of layers. Should only be needed in debugging.
  size_t totalLayerCount(void) const;

  /// Computes the difference from the current render state to a new render
  /// state.
  [[nodiscard]] RenderLayersDiff diff(const RenderState& newRenderState) const;

  /// Updates the current render state with a diff.
  void mergeWithDiff(const RenderLayersDiff& diff);

  /// Returns a RenderState which only has the changes after the specified frame
  RenderState sparseRenderState(
      const FrameNumber includeChangesAfterFrame) const;

  /// If this is 0, then the RenderState is "complete" and contains the entire
  /// hierarchy and all RenderLayers. If this is >=1, then this RenderState is
  /// sparse and only contains the layers and hierarchy changed after that
  /// frame.
  FrameNumber getIsSparseUpdateAfterFrame() const;

  /// This uses the information from the sparse render state to update the
  /// hierarchy and layers in this one
  const void updateWithSparseRenderState(const RenderState& sparseRenderState);

  // We want to keep the underlying data private but flatbuffers needs to access
  // them for packing/unpacking so declare those functions as friends so that
  // they can access our private members.
  friend RenderState unpack(const RenderStateF* object);
  friend dflatbuffers::Offset<RenderStateF> pack(
      dflatbuffers::FlatBufferBuilder& _fbb,
      const RenderState& object);

  /// Pretty printer for RenderState.
  friend std::string to_string(const RenderState& r);
  friend std::ostream& operator<<(std::ostream& os, const RenderState& r);

  std::string description() const;

  /// Methods for IRenderLayerInfoGetter.
  [[nodiscard]] const PatchIndexPath& getRootLayerPath(void) const override;

 private:
  void processLayerForVideo_(const RenderLayer& layer);
  void removeLayerAtPath_(const PatchIndexPath& path);
  /// Stores layers keyed by unique PatchIndexPath.
  folly::F14FastMap<PatchIndexPath, RenderLayer> layers;
  folly::F14FastSet<PatchIndexPath> videoLayerPaths_;

  /// The root layer hierarchy.
  RenderLayerHierarchy hierarchy;

  /// Holds a map of a layer hierarchy to an artboard identifier
  folly::F14FastMap<ID, RenderLayerHierarchy>
      subHierarchiesByRenderRootIdentifier;

  FrameNumber sparseUpdateAfterFrame = 0;
  void enumerateRenderLayerHierarchy(
      const RenderLayerHierarchy& renderLayerHierarchy,
      const FrameNumber afterFrameNumber,
      const folly::F14FastSet<PatchIndexPath>& alwaysIncludePaths,
      const std::function<void(const RenderLayer&)>& callback) const;
};
} // namespace diamond::engine
