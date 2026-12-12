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

#include "RenderStateInspector.h"

#include <optional>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/geometry.h>
#include <diamond/foundation/render_layer_generated.h>

namespace diamond::engine {
RenderStateInspector::RenderStateInspector(std::shared_ptr<RenderState> rs)
    : renderState_(std::move(rs)) {}

#pragma mark - Search

DIdentifier RenderStateInspector::findParentOfLayerWithIdentifier(
    const DIdentifier identifier) const {
  const auto& layer = getLayerMustCheckIfValid(identifier, 0);
  if (!layer.isValid()) {
    return DIdentifierInvalid;
  }

  return layer.parentLayerPath.legacyPatchID();
}

const RenderLayer& RenderStateInspector::getLayerMustCheckIfValid(
    const PatchIndexPath& path) const {
  return renderState_->getLayerMustCheckIfValid(path);
}

const RenderLayer& RenderStateInspector::getLayerMustCheckIfValid(
    const PatchID legacyPatchID,
    const LoopIndex loopIndex) const {
  return renderState_->getLayerMustCheckIfValid(legacyPatchID, loopIndex);
}

const RenderLayer& RenderStateInspector::getRootLayer(
    const DIdentifier rootIdentifier) const {
  const auto* rootHierarchy = &renderState_->rootHierarchy();
  if (rootIdentifier != DIdentifierInvalid) {
    const auto* const foundHierarchy =
        renderState_->getHierarchyForRenderRootID(rootIdentifier);
    if (foundHierarchy != nullptr) {
      rootHierarchy = foundHierarchy;
    }
  }

  return renderState_->getLayerMustCheckIfValid(rootHierarchy->layerPath);
}

const PatchIndexPath& RenderStateInspector::getRootLayerPath(void) const {
  return renderState_->getRootLayerPath();
}

#pragma mark - Geometry

Point RenderStateInspector::convertPointToLayer(
    const Point& point,
    const RenderLayer& layer,
    const Point& relativeTo,
    const DIdentifier rootIdentifier) const {
  const auto& rootLayer = getRootLayer(rootIdentifier);
  if (!rootLayer.isValid()) {
    return point;
  }

  if (!layer.isValid()) {
    DEReportMustFix("Invalid layer");
    return point;
  }

  const auto convertedPosition = convertPoint(
      {point.x, point.y, 0.},
      rootLayer,
      layer,
      rootLayer.size.width(),
      FloatVec2::Zero(),
      relativeTo,
      *renderState_);

  if (!convertedPosition.has_value()) {
    return point;
  }

  return {convertedPosition->x, convertedPosition->y};
}

Point RenderStateInspector::convertPointFromLayerPath(
    const Point& point,
    const PatchIndexPath& layerPath,
    const Point& relativeTo,
    const DIdentifier rootIdentifier) const {
  const auto& rootLayer = getRootLayer(rootIdentifier);

  if (!rootLayer.isValid()) {
    return point;
  }

  if (layerPath.empty()) {
    // If no layer, just convert using the anchor point.
    return {
        point.x - (relativeTo.x * rootLayer.size.width()),
        point.y - (relativeTo.y * rootLayer.size.height()),
    };
  }

  const auto& layer = getLayerMustCheckIfValid(layerPath);
  if (!layer.isValid()) {
    return point;
  }

  const auto convertedPoint =
      convertPointToLayer(point, layer, relativeTo, rootIdentifier);
  return convertedPoint;
}

Rectangle RenderStateInspector::convertRectToLayer(
    const Rectangle& rectangle,
    const RenderLayer& layer,
    const DIdentifier rootIdentifier) const {
  const auto& rootLayer = getRootLayer(rootIdentifier);
  if (!rootLayer.isValid()) {
    return RectangleZero;
  }

  if (!layer.isValid()) {
    DEReportMustFix("Invalid layer");
    return RectangleZero;
  }

  return convertRect(
      rectangle, rootLayer, layer, rootLayer.size.width(), *renderState_);
}

Rectangle RenderStateInspector::_convertBoundingRectFromLayer(
    const Rectangle& bounds,
    const RenderLayer& layer,
    const DIdentifier rootIdentifier) const {
  const auto& rootLayer = getRootLayer(rootIdentifier);
  if (!rootLayer.isValid()) {
    return bounds;
  }

  if (!layer.isValid()) {
    DEReportMustFix("Invalid layer");
    return RectangleZero;
  }

  return convertRect(
      bounds, layer, rootLayer, rootLayer.size.width(), *renderState_);
}

Rectangle RenderStateInspector::boundingRectForLayer(
    const RenderLayer& layer,
    const DIdentifier rootIdentifier) const {
  // This accounts for capHeight computations if needed, as they are already
  // being computed in the Engine.
  const Rectangle bounds = deRectangleMake(
      -layer.alignmentInsets.x,
      -layer.alignmentInsets.y,
      layer.size.width() + (layer.alignmentInsets.x + layer.alignmentInsets.z),
      layer.size.height() +
          (layer.alignmentInsets.y + layer.alignmentInsets.w));

  return _convertBoundingRectFromLayer(bounds, layer, rootIdentifier);
}

Rectangle RenderStateInspector::boundingRectForLayerWithoutInsets(
    const RenderLayer& layer,
    const DIdentifier rootIdentifier) const {
  const Rectangle bounds =
      deRectangleMake(0, 0, layer.size.width(), layer.size.height());

  return _convertBoundingRectFromLayer(bounds, layer, rootIdentifier);
}

Rectangle RenderStateInspector::boundingRectOfLayerParent(
    const RenderLayer& child,
    const DIdentifier rootIdentifier) const {
  if (!child.isValid()) {
    DEReportMustFix("Invalid layer");
    return RectangleZero;
  }

  const auto* rootHierarchy = &renderState_->rootHierarchy();
  auto subHierarchy = rootHierarchy->subHierarchyFrom(child.layerPath);
  if (!subHierarchy.has_value()) {
    return RectangleZero;
  }

  const auto& layer = getLayerMustCheckIfValid(subHierarchy->parentPath);
  if (!layer.isValid()) {
    DEReportMustFix(
        "Couldn't find parent (%s) for child (%s) bounding rect.",
        to_string(child.layerPath).c_str(),
        to_string(subHierarchy->parentPath).c_str());
    return RectangleZero;
  }

  return boundingRectForLayer(layer, rootIdentifier);
}

#pragma mark - Hit Testing

std::vector<PatchIndexPath>
RenderStateInspector::hitLayerAndInteractiveAncestorsAtPoint(
    const Point& point) const {
  return computeHitLayersAtPoint(
      point,
      HitLayerType::Interactive,
      renderState_->rootHierarchy(),
      getRootLayer(),
      *renderState_);
}

std::vector<PatchIndexPath>
RenderStateInspector::hoveredLayerAndAncestorsAtPoint(
    const Point& point) const {
  return computeHitLayersAtPoint(
      point,
      HitLayerType::Hoverable,
      renderState_->rootHierarchy(),
      getRootLayer(),
      *renderState_);
}

std::vector<PatchIndexPath>
RenderStateInspector::hitTestLayerAndAncestorsForEditingAtPoint(
    const Point& point,
    const RenderLayer& layer,
    const RenderLayer& rootLayer,
    const renderLayerFilterFn filter,
    const DIdentifier rootIdentifier) const {
  const auto* rootHierarchy = &renderState_->rootHierarchy();

  // When the requested parent `layer` is an ancestor of the renderer's root
  // layer (e.g. the focused Artboard/Screen that contains the render root being
  // shown), we cannot hit test "above" the root. Mirror
  // hitTestLayerAndAncestorsForEditingAtRect and treat the render root as the
  // effective hit-test layer; otherwise the point is converted into the
  // ancestor's coordinate space and fails the bounds check below, returning no
  // hits. (This guard exists in the rect path but was lost from the point path
  // in the RenderStateInspector hierarchy refactor.)
  const auto parentPath = rootLayer.layerPath.parent();
  const bool needsToBecomeRoot =
      (!layer.isValid() ||
       (parentPath && !parentPath->empty() &&
        parentPath->legacyPatchID() == layer.layerPath.legacyPatchID()));
  const auto& effectiveLayer = needsToBecomeRoot ? rootLayer : layer;

  if (!effectiveLayer.isValid()) {
    return {};
  }

  const auto p =
      convertPointToLayer(point, effectiveLayer, PointZero, rootIdentifier);

  if (!rectangleContainsPoint(
          deRectangleMake(PointZero, effectiveLayer.size), p)) {
    return {};
  }

  auto subHierarchy = rootHierarchy->subHierarchyFrom(effectiveLayer.layerPath);
  if (!subHierarchy.has_value()) {
    return {};
  }

  return computeHitLayersAtPoint(
      p,
      HitLayerType::All,
      subHierarchy->subHierarchy,
      rootLayer,
      *renderState_,
      filter);
}

std::vector<std::vector<PatchIndexPath>>
RenderStateInspector::hitTestLayerAndAncestorsForEditingAtRect(
    const Rectangle& rectangle,
    const RenderLayer& parentLayer,
    const RenderLayer& rootLayer,
    const renderLayerFilterFn filter) const {
  const auto* rootHierarchy = &renderState_->rootHierarchy();

  // We need to remap the parent of the root hierarchy.
  // Unlinke in CALayer the renderState might have an intermediate remapped
  // layer for the Artboard/Component.
  auto parentPath = rootLayer.layerPath.parent();
  const bool needsToBecomeRoot =
      (!parentLayer.isValid() ||
       (parentPath && !parentPath->empty() &&
        parentPath->legacyPatchID() == parentLayer.layerPath.legacyPatchID()));

  const auto& layer = needsToBecomeRoot ? rootLayer : parentLayer;

  if (!layer.isValid()) {
    return {};
  }

  auto hierarchy = rootHierarchy->subHierarchyFrom(layer.layerPath);
  if (!hierarchy.has_value()) {
    return {};
  }

  return computeHitTestAncestorSetAtRect(
      rectangle,
      layer,
      rootLayer,
      hierarchy->subHierarchy,
      *renderState_,
      filter);
}
} // namespace diamond::engine
