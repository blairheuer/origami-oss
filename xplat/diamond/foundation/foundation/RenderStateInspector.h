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

#include <memory>
#include <vector>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/IRenderInteractionInfoGetter.h>
#include <diamond/foundation/IRenderLayerGetter.h>
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/render_layer_utils.h>
#include <diamond/foundation/render_state.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
class RenderStateInspector final : public IRenderLayerGetter,
                                   public IRenderLayerInfoGetter,
                                   public IRenderInteractionInfoGetter {
 public:
  explicit RenderStateInspector(std::shared_ptr<RenderState> rs);

#pragma mark - Search

  /// Returns the identifier of the immediate parent of the passed in layer or
  /// DIdentifierInvalid if there's no parent found
  DIdentifier findParentOfLayerWithIdentifier(
      const DIdentifier identifier) const;

  /// Returns the layer with the PatchIndexPath.
  /// callers must verify the layer is valid with: RenderLayer::isValid.
  [[nodiscard]] const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const override;

  /// Returns the layer with the legacy patch identifier and loop index.
  /// callers must verify the layer is valid with: RenderLayer::isValid.
  [[nodiscard]] const RenderLayer& getLayerMustCheckIfValid(
      const PatchID legacyPatchID,
      const LoopIndex loopIndex) const override;

  /// Returns the root layer that corresponds with the specific subhierarchy.
  const RenderLayer& getRootLayer(
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

  [[nodiscard]] const PatchIndexPath& getRootLayerPath(void) const override;

#pragma mark - Geometry

  /// Converts a point in the root layer coordinate system into the layer
  /// coordinate system.
  /// - Parameters:
  /// - point: is defined from top left of the root.
  /// - layer: the render layer.
  /// - relativeTo: an anchor point to describe the relative position of the
  /// input point.
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  Point convertPointToLayer(
      const Point& point,
      const RenderLayer& layer,
      const Point& relativeTo,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

  /// Converts a point in the root layer coordinate system into the layer
  /// coordinate system.
  /// - Parameters:
  /// - point: is defined from top left of the root.
  /// - layerPath: the path identifier of the render layer
  /// - relativeTo: an anchor point to describe the relative position of the
  /// input point.
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  Point convertPointFromLayerPath(
      const Point& point,
      const PatchIndexPath& layerPath,
      const Point& relativeTo,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const override;

  /// Converts a rect in the root layer coordinate system into the layer
  /// coordinate system.
  /// - Parameters:
  /// - rect: is defined from top left of root.
  /// - layer: the render layer.
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  Rectangle convertRectToLayer(
      const Rectangle& rect,
      const RenderLayer& layer,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

  /// Gets the screen-space rect for a layer including any insets that might
  /// come from cap height base line computations. Output rect is defined with
  /// origin as the top left of root, with size extending down and right
  /// - Parameters:
  /// - layer: the render layer.
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  Rectangle boundingRectForLayer(
      const RenderLayer& layer,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

  /// Gets the screen-space rect for a layer excluding any insets.
  /// Output rect is defined with origin as the top left of root, with size
  /// extending down and right
  /// - Parameters:
  /// - layer: the render layer.
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  Rectangle boundingRectForLayerWithoutInsets(
      const RenderLayer& layer,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

  /// Gets the screen-space rect for the parent of a layer.
  /// - Parameters:
  /// - child: the child render layer.
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  Rectangle boundingRectOfLayerParent(
      const RenderLayer& child,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

#pragma mark - Hit Testing

  /// Returns the farthest descendant of the root layer in the view hierarchy
  /// with an associated enabled interaction patch that contains a specified
  /// point and its ancestors which also have an associated enabled interaction
  /// patch.
  ///
  /// The first object will be the layer and the rest of the array will be the
  /// ancestors, if any, ordered from the layer down to the root.
  ///
  /// - Parameter point: Input point is defined from top left of root.
  std::vector<PatchIndexPath> hitLayerAndInteractiveAncestorsAtPoint(
      const Point& point) const override;

  /// Returns the farthest descendant of the root layer in the view hierarchy
  /// with an associated enabled hover patch that contains a specified point and
  /// its ancestors which also have an associated enabled hover patch.
  ///
  /// The first object will be the layer and the rest of the array will be the
  /// ancestors, if any, ordered from the layer down to the root.
  ///
  /// - Parameter point: Input point is defined from top left of root.
  std::vector<PatchIndexPath> hoveredLayerAndAncestorsAtPoint(
      const Point& point) const;

  /// Return the layer identifiers of the hit layer for a given point and
  /// ancestors, or an empty array if no layer is hit. Hits everything.
  ///
  /// - Parameters:
  /// - point: Input point is defined from top left of root.
  /// - parentLayer: the parent of the hierarchy to perform the hit testing.
  /// - rootLayer: the root layer of this hierarchy.
  /// - filter: optional labda which can be used to decide which layers are
  /// included/excluded from the hit test results. If you return false from the
  /// filter block for a specified layer identifier then this layer (and any
  /// children) will not be included in the hit test results
  /// - rootIdentifier: optional parameter to identify if the root is the
  /// "viewer" or a component.
  std::vector<PatchIndexPath> hitTestLayerAndAncestorsForEditingAtPoint(
      const Point& point,
      const RenderLayer& parentLayer,
      const RenderLayer& rootLayer,
      const renderLayerFilterFn filter = {},
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;

  /// Return the layer identifiers of the hit layer for a given rect and
  /// ancestors, or an empty array if no layer is hit. Hits everything.
  ///
  /// - Parameters:
  /// - rect: Input rect is defined from top left of root.
  /// - parentLayer: the parent of the hierarchy to perform the hit testing.
  /// - rootLayer: the root layer of this hierarchy.
  /// - filter: optional labda which can be used to decide which layers are
  /// included/excluded from the hit test results. If you return false from the
  /// filter block for a specified layer identifier then this layer (and any
  /// children) will not be included in the hit test results
  std::vector<std::vector<PatchIndexPath>>
  hitTestLayerAndAncestorsForEditingAtRect(
      const Rectangle& rect,
      const RenderLayer& parentLayer,
      const RenderLayer& rootLayer,
      const renderLayerFilterFn filter = {}) const;

  std::string description() const {
    return renderState_->description();
  }

 private:
  std::shared_ptr<RenderState> renderState_;

  Rectangle _convertBoundingRectFromLayer(
      const Rectangle& rect,
      const RenderLayer& layer,
      const DIdentifier rootIdentifier = DIdentifierInvalid) const;
};
} // namespace diamond::engine
