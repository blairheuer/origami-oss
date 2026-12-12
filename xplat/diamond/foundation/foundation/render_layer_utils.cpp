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

#include "render_layer_utils.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/geometry.h>
#include <diamond/foundation/media_capture.h>
#include <diamond/foundation/render_state_generated.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
#pragma mark - Data types

namespace {
struct _TransformsFromAncestors {
  FloatMat4 transformFromAToAncestor = FloatMat4Identity;
  FloatMat4 transformFromBToAncestor = FloatMat4Identity;
};
} // namespace

#pragma mark - Calculation helpers
static inline FloatVec2 parentTopLeftToLayerTopLeft(
    const RenderLayer& layer,
    const FloatVec2 parentSize) {
  const FloatVec2 parentTopLeftToParentAnchored = parentSize * layer.relativeTo;
  const FloatVec2 layerTopLeftToLayerAnchored = layer.size * layer.relativeTo;
  // Position is the difference between the the layer's anchored point and the
  // parent's anchored point
  const FloatVec2 parentAnchoredToLayerAnchored =
      FloatVec2{layer.position.x, layer.position.y};

  return parentTopLeftToParentAnchored - layerTopLeftToLayerAnchored +
      parentAnchoredToLayerAnchored;
}

static inline FloatMat4 layerTransform(
    const RenderLayer& layer,
    const Float screenWidth) {
  const auto hasScale = layer.scale != FloatVec3Ones;
  const auto hasRotation = layer.rotation != FloatVec3Zero;
  // Z rotation shouldn't enable perspective - just X and Y
  // Changing Z position should also opt in to perspective
  const auto hasPerspective = !math::FloatIsZero(layer.position.z) ||
      !math::FloatIsZero(layer.rotation.x) ||
      !math::FloatIsZero(layer.rotation.y);
  if (!hasScale && !hasRotation && !hasPerspective) {
    // Early return if there is no transform
    return FloatMat4Identity;
  }

  // We create the transform about the pivot. That means translating from 0,0 to
  // the pivot, creating the transform, and then translating back to 0,0
  const FloatVec3 pivotPoint =
      layer.pivot * FloatVec3{layer.size.x, layer.size.y, 0};

  // Translation includes z position, which gives it 3D perspective scale
  const auto translation = pivotPoint;

  const Float perspective = hasPerspective ? (-1.0 / screenWidth) : 0;

  auto translationAboutPivot = FloatMat4::MakeFromComponents(
      layer.rotation, translation, layer.scale, perspective);
  // Now, translate back from the pivot to 0,0
  auto translateBack = pivotPoint * -1;
  // Also, apply the z Position as a translation
  translateBack.z += layer.position.z;

  translationAboutPivot.translateBy(translateBack);

  return translationAboutPivot;
}

static inline std::optional<RenderLayer> getParent(
    const RenderLayer& layer,
    const IRenderLayerInfoGetter& infoGetter) {
  // Note that the root layer (which is the screen, kind of) has an ID of 0, but
  // this is an implementation detail of RenderStateBuilder. It does make it
  // hard to tell when you have no parent (parentIdentifier = 0) or if your
  // parent is the root (parentIdentifier = 0)
  if (layer.layerPath == infoGetter.getRootLayerPath()) {
    return std::nullopt;
  }
  const RenderLayer& parent =
      infoGetter.getLayerMustCheckIfValid(layer.parentLayerPath);
  if (!parent.isValid()) {
    return std::nullopt;
  }
  // This code works with optionals, so we have to copy the reference if needed.
  return parent;
}

static int depthOfLayer(
    const RenderLayer layer,
    const IRenderLayerInfoGetter& infoGetter) {
  int depth = 0;
  std::optional<RenderLayer> currentLayer = layer;
  while (currentLayer) {
    depth += 1;
    currentLayer = getParent(*currentLayer, infoGetter);
  }

  return depth;
}

#pragma mark - Conversion

// Goes up 1 level in the layer hierarchy and updates both the layerToMoveBack
// and runningTransformFromLayerToAncestor.
static void _goUpOneLevelAndAccumulateTransform(
    const Float screenWidth,
    const IRenderLayerInfoGetter& infoGetter,
    std::optional<RenderLayer>& layerToMoveBack,
    FloatMat4& runningTransformFromLayerToAncestor,
    folly::F14FastSet<PatchIndexPath>* const visitedLayerPaths = nullptr) {
  if (!layerToMoveBack) {
    DEReportMustFix(
        "This should not be called with nil layers, as it is trying to go back to that layer's parent");
  }
  const auto parent = getParent(*layerToMoveBack, infoGetter);
  if (!parent) {
    layerToMoveBack = parent;
    return;
  }

  // Note the visited layer path, if desired.
  if (visitedLayerPaths) {
    visitedLayerPaths->insert(layerToMoveBack->layerPath);
  }

  const auto transformWithinLayer =
      layerTransform(*layerToMoveBack, screenWidth);
  runningTransformFromLayerToAncestor =
      transformWithinLayer.multiplyBy(runningTransformFromLayerToAncestor);

  const auto translationFromParent =
      parentTopLeftToLayerTopLeft(*layerToMoveBack, parent->size);
  runningTransformFromLayerToAncestor.addTranslation(
      {translationFromParent.x, translationFromParent.y, 0});

  layerToMoveBack = parent;
}

static std::optional<_TransformsFromAncestors> _transformsFromAncestors(
    const RenderLayer& fromParent,
    const RenderLayer& toParent,
    const Float screenWidth,
    const IRenderLayerInfoGetter& infoGetter,
    folly::F14FastSet<PatchIndexPath>* const visitedLayerPaths = nullptr) {
  // The variables names "fromParent" and "toParent" are confusing because we
  // will be mutating these variables, so we use A and B instead.
  std::optional<RenderLayer> layerA = fromParent;
  auto depthA = depthOfLayer(*layerA, infoGetter);
  FloatMat4 transformFromAToAncestor = FloatMat4Identity;

  std::optional<RenderLayer> layerB = toParent;
  auto depthB = depthOfLayer(*layerB, infoGetter);
  FloatMat4 transformFromBToAncestor = FloatMat4Identity;

  // Now find the common ancestor between the two. As we do this, keep track of
  // the transform up the chain.
  while (depthA > depthB && layerA) {
    _goUpOneLevelAndAccumulateTransform(
        screenWidth,
        infoGetter,
        layerA,
        transformFromAToAncestor,
        visitedLayerPaths);
    depthA -= 1;
  }
  while (depthB > depthA && layerB) {
    _goUpOneLevelAndAccumulateTransform(
        screenWidth,
        infoGetter,
        layerB,
        transformFromBToAncestor,
        visitedLayerPaths);
    depthB -= 1;
  }

  // Now depthB should be == depthA. Go up the chain until we are on the same
  // layer
  while (layerA && layerB && layerA->layerPath != layerB->layerPath) {
    _goUpOneLevelAndAccumulateTransform(
        screenWidth,
        infoGetter,
        layerA,
        transformFromAToAncestor,
        visitedLayerPaths);
    _goUpOneLevelAndAccumulateTransform(
        screenWidth,
        infoGetter,
        layerB,
        transformFromBToAncestor,
        visitedLayerPaths);
  }
  if (!layerA || !layerB) {
    // We couldn't find a common ancestor. This check is just for safety but
    // I've never actually seen it in practice. All layers should be eventually
    // contained by the root layer, which is set to have the screen size.
    return std::nullopt;
  }

  return _TransformsFromAncestors{
      .transformFromAToAncestor = transformFromAToAncestor,
      .transformFromBToAncestor = transformFromBToAncestor};
}

/**
 This is where the processing actually happens.
 */
std::optional<FloatVec3> convertPoint(
    const FloatVec3& point,
    const RenderLayer& fromParent,
    const RenderLayer& toParent,
    const Float screenWidth,
    const FloatVec2& fromAnchor,
    const FloatVec2& toAnchor,
    const IRenderLayerInfoGetter& infoGetter,
    folly::F14FastSet<PatchIndexPath>* const visitedLayerPaths) {
  /*
   A note about anchor points:
   A layer's frame depends on the layer's anchor point, position, and the size
   of *both* the parent and the layer. Here is how I think about the
   relationship between the anchor point and position:
    - Find the same "anchored point" in both the layer and the parent. For
   example, find the middle of both or the top-left of both, or the bottom-right
   of both. In each view's coordinate system, it is just anchor * size.
    - Layer.position is how those two "anchored points" relate. If the
   layer.position is 0,0, then the two anchored points will be on top of each
   other. If the layer.position is 10,0, then the layer's anchored point will be
   10 points to the right of the parent's anchored point.

   RenderLayer.origin is computed as if all layers had the same anchor point -
   in the middle (0.5, 0.5). In this function, we do most of the math by
   converting to a top-left anchor point (0, 0). That is easiest, because then
   the size of each layer doesn't matter (it is multiplied by zero).

   This patch is also capable of converting anchor points for the user. The idea
   is that the (fromPoint, fromAnchor) and (toPoint, toAnchor) should be
   visually on top of one another.
   */

  const auto t = _transformsFromAncestors(
      fromParent, toParent, screenWidth, infoGetter, visitedLayerPaths);
  if (!t.has_value()) {
    return std::nullopt;
  }

  // Now we have both transforms going up to a common ancestor, so we can
  // transform the position
  FloatVec3 position = point;
  position += fromParent.size *
      fromAnchor; // Now position is relative to top-left of the fromParent

  position = t->transformFromAToAncestor.applyTo(
      position); // Now it is in the coordinate system of the ancestor
  position = t->transformFromBToAncestor.invert().applyTo(
      position); // Now it is in B's coordinate system, relative to the top-left

  position -= toParent.size * toAnchor;

  return position;
}

Rectangle convertRect(
    const Rectangle& rectangle,
    const RenderLayer& fromLayer,
    const RenderLayer& toLayer,
    const Float screenWidth,
    const IRenderLayerInfoGetter& infoGetter) {
  const auto t =
      _transformsFromAncestors(fromLayer, toLayer, screenWidth, infoGetter);
  if (!t.has_value()) {
    return rectangle;
  }

  Rectangle rect = rectangle;
  rect = t->transformFromAToAncestor.applyTo(rect);
  rect = t->transformFromBToAncestor.invert().applyTo(rect);
  return rect;
}

FloatMat4 transformsFromLayerToRoot(
    const RenderLayer& fromLayer,
    const Float screenWidth,
    const IRenderLayerInfoGetter& infoGetter) {
  std::optional<RenderLayer> layer = fromLayer;
  FloatMat4 transformFromLayerToRoot = FloatMat4Identity;
  while (layer.has_value()) {
    _goUpOneLevelAndAccumulateTransform(
        screenWidth, infoGetter, layer, transformFromLayerToRoot);
  }
  return transformFromLayerToRoot;
}

FloatVec2 convertPointToLayerPath(
    const FloatVec2& point,
    const PatchIndexPath& layerPath,
    const IRenderLayerInfoGetter& infoGetter,
    const bool relativeToTopLeft) {
  const auto& rootLayer =
      infoGetter.getLayerMustCheckIfValid(infoGetter.getRootLayerPath());
  if (!rootLayer.isValid()) {
    DEReportMustFix("Couldn't find root layer for point conversion.");
    return FloatVec2Zero;
  }

  FloatVec2 layerPoint = FloatVec2Zero;
  FloatVec2 layerSize = FloatVec2Zero;
  if (layerPath.empty()) {
    layerSize = rootLayer.size;
    layerPoint = point;
  } else {
    const auto& layer = infoGetter.getLayerMustCheckIfValid(layerPath);
    if (!layer.isValid()) {
      DEReportMustFix("Couldn't find patch for conversion.");
      return FloatVec2Zero;
    }

    diamond::engine::FloatVec3 vecPoint = {point.x, point.y, 0.0};
    diamond::engine::FloatVec2 fromAnchor = {0.0, 0.0};
    diamond::engine::FloatVec2 toAnchor = {0.0, 0.0};

    const auto vecLayerPoint = convertPoint(
        vecPoint,
        rootLayer,
        layer,
        rootLayer.size.x,
        fromAnchor,
        toAnchor,
        infoGetter);
    if (!vecLayerPoint.has_value()) {
      return FloatVec2Zero;
    }
    layerSize = layer.size;
    layerPoint = (FloatVec2){
        .x = vecLayerPoint->x,
        .y = vecLayerPoint->y,
    };
  }

  if (!relativeToTopLeft) {
    layerPoint = {
        layerPoint.x - layerSize.x / 2,
        layerPoint.y - layerSize.y / 2,
    };
  }

  return layerPoint;
}

inline static bool computeWantsHit(
    const HitLayerType hitLayerType,
    const RenderLayer& renderLayer) {
  switch (hitLayerType) {
    case HitLayerType::All:
      return true;
    case HitLayerType::Interactive:
      return renderLayer.hitTest;
    case HitLayerType::Hoverable:
      return renderLayer.wantsHover;
  }
}

/// This method returns the layers that pass the 'hitTesting'
/// Callers need to supplement the hitTestFn that way callers can perform their
/// own specific hitTesting on different types for ex: Pointsand Rectangles.
/// Callers can also pass a converterFn to perform any coordinate conversion
/// needed on the specific type. The rest of the parameters are explained on the
/// public method `computeHitLayersAtPoint`
template <typename T>
static std::vector<PatchIndexPath> computeHitLayersForType(
    const T& type,
    const RenderLayerHierarchy& hierarchy,
    const HitLayerType hitLayerType,
    const RenderLayer rootLayer,
    const IRenderLayerInfoGetter& infoGetter,
    const std::function<bool(const T&, const RenderLayer&)>& hitTestFn,
    const std::function<
        std::optional<T>(const T&, const RenderLayer&, const RenderLayer&)>&
        converterFn,
    const renderLayerFilterFn& filter) {
  std::vector<PatchIndexPath> result;

  // Note: This is the layer, but we also have a layer to check that may be
  // passed in.
  const RenderLayer& layer = (hierarchy.layerPath == rootLayer.layerPath)
      ? rootLayer
      : infoGetter.getLayerMustCheckIfValid(hierarchy.layerPath);
  if (!layer.isValid()) {
    return result; // empty result
  }

  if (!hitTestFn(type, layer)) {
    return result;
  }

  // Consider everything with opacity above 0.01 to be visible for the purposes
  // of hit testing.
  if (const bool visible = layer.opacity > 0.01; !visible) {
    // If not visible, this nor any of its sublayers will be visible, so we want
    // to bail to not hit.
    return result; // empty result
  }

  // Determine whether to include this layer
  if (computeWantsHit(hitLayerType, layer)) {
    const ID identifier = layer.layerPath.legacyPatchID();
    if ((!filter || filter(layer.layerPath)) && identifier != IDInvalid) {
      result.push_back(layer.layerPath);
    }
  }

  // First call recursively on masked layers (in reverse to check from front to
  // back) to determine their possible inclusion.
  const auto& maskedLayers = hierarchy.maskedLayers;
  for (auto maskedLayerIt = maskedLayers.crbegin();
       maskedLayerIt != maskedLayers.crend();
       ++maskedLayerIt) {
    // Grab the layer
    const auto& maskedLayer =
        infoGetter.getLayerMustCheckIfValid(maskedLayerIt->layerPath);
    if (!maskedLayer.isValid()) {
      DEReportMustFix("Couldn't find layer in layer hierachy for hit test.");
      continue;
    }

    const auto convertedType = converterFn(type, layer, maskedLayer);

    if (!convertedType.has_value()) {
      continue;
    }

    std::vector<PatchIndexPath> subResult = computeHitLayersForType(
        *convertedType,
        *maskedLayerIt,
        hitLayerType,
        rootLayer,
        infoGetter,
        hitTestFn,
        converterFn,
        filter);

    if (!subResult.empty()) {
      // If we have a masked layer with hit results, we should let those pass
      // through, so we're not adding the mask into the array. Unless we are
      // operating on a Rectangle type, in that case we do want to include the
      // mask.
      if (std::is_same<T, Rectangle>::value) {
        subResult.insert(subResult.end(), result.begin(), result.end());
      }

      return subResult;
    }
  }

  // Second call recursively on sublayers (in reverse to check from front to
  // back) to determine their possible inclusion.
  const auto& sublayers = hierarchy.sublayers;
  for (auto sublayerIt = sublayers.crbegin(); sublayerIt != sublayers.crend();
       ++sublayerIt) {
    // Grab the layer
    const auto& sublayer =
        infoGetter.getLayerMustCheckIfValid(sublayerIt->layerPath);
    if (!sublayer.isValid()) {
      DEReportMustFix("Couldn't find layer in layer hierachy for hit test.");
      continue;
    }

    const auto convertedType = converterFn(type, layer, sublayer);
    if (!convertedType.has_value()) {
      continue;
    }

    std::vector<PatchIndexPath> subResult = computeHitLayersForType(
        *convertedType,
        *sublayerIt,
        hitLayerType,
        rootLayer,
        infoGetter,
        hitTestFn,
        converterFn,
        filter);
    if (!subResult.empty()) {
      // The first sublayer to hit is the only one we will include (and
      // subsequently all of its ancestors).
      if (result.empty()) {
        return subResult;
      } else {
        subResult.insert(subResult.end(), result.begin(), result.end());
        return subResult;
      }
    }
  }

  return result;
}

std::vector<PatchIndexPath> computeHitLayersAtPoint(
    const Point& point,
    const HitLayerType hitLayerType,
    const RenderLayerHierarchy& hierarchy,
    const RenderLayer& rootLayer,
    const IRenderLayerInfoGetter& infoGetter,
    const renderLayerFilterFn& filter) {
  if (!rootLayer.isValid()) {
    DEReportWarning("Invalid root layer for hit test.");
  }

  const Float screenWidth = rootLayer.size.width();
  const auto hitTestFn = [](const Point& point,
                            const RenderLayer& layer) -> bool {
    return rectangleContainsPoint(
        deRectangleMake(PointZero, layer.size), point);
  };

  const auto converterFn =
      [&infoGetter, screenWidth](
          const Point& point,
          const RenderLayer& layer,
          const RenderLayer& sublayer) -> std::optional<Point> {
    const auto convertedPoint = diamond::engine::convertPoint(
        (FloatVec3){point.x, point.y, 0.},
        layer,
        sublayer,
        screenWidth,
        PointZero,
        PointZero,
        infoGetter);
    if (!convertedPoint.has_value()) {
      return std::nullopt;
    }
    return Point{convertedPoint->x, convertedPoint->y};
  };

  return computeHitLayersForType<Point>(
      point,
      hierarchy,
      hitLayerType,
      rootLayer,
      infoGetter,
      hitTestFn,
      converterFn,
      filter);
}

static std::vector<std::vector<PatchIndexPath>> computeHitTestAncestorSetHelper(
    const Rectangle& rect,
    const RenderLayerHierarchy& h,
    const RenderLayer& l,
    const RenderLayer& rootLayer,
    const IRenderLayerInfoGetter& infoGetter,
    const std::function<bool(const Rectangle&, const RenderLayer&)>& hitTestFn,
    const std::function<std::optional<
        Rectangle>(const Rectangle&, const RenderLayer&, const RenderLayer&)>&
        converterFn,
    const renderLayerFilterFn& filter) {
  std::vector<std::vector<PatchIndexPath>> results;

  const auto& sublayers = h.sublayers;
  for (const auto& sublayerH : sublayers) {
    // Grab the layer
    const auto& sublayer =
        infoGetter.getLayerMustCheckIfValid(sublayerH.layerPath);
    if (!sublayer.isValid()) {
      DEReportMustFix("Couldn't find layer in layer hierachy for hit test.");
      continue;
    }

    const auto newRect =
        convertRect(rect, l, sublayer, rootLayer.size.width(), infoGetter);
    const auto& maskedLayers = sublayerH.maskedLayers;
    for (const auto& maskedLayerH : maskedLayers) {
      const auto& maskedLayer =
          infoGetter.getLayerMustCheckIfValid(maskedLayerH.layerPath);
      if (!maskedLayer.isValid()) {
        DEReportMustFix("Couldn't find layer in layer hierachy for hit test.");
        continue;
      }
      auto maskResults = computeHitTestAncestorSetHelper(
          newRect,
          maskedLayerH,
          maskedLayer,
          rootLayer,
          infoGetter,
          hitTestFn,
          converterFn,
          filter);
      if (!maskResults.empty()) {
        results.insert(results.end(), maskResults.begin(), maskResults.end());
      }
      const auto layerHits = computeHitLayersForType<Rectangle>(
          newRect,
          maskedLayerH,
          HitLayerType::All,
          rootLayer,
          infoGetter,
          hitTestFn,
          converterFn,
          filter);
      if (!layerHits.empty()) {
        results.push_back(layerHits);
      }
    }

    const auto layerHits = computeHitLayersForType<Rectangle>(
        newRect,
        sublayerH,
        HitLayerType::All,
        rootLayer,
        infoGetter,
        hitTestFn,
        converterFn,
        filter);
    if (!layerHits.empty()) {
      results.push_back(layerHits);
    }
  }

  return results;
}

std::vector<std::vector<PatchIndexPath>> computeHitTestAncestorSetAtRect(
    const Rectangle& r,
    const RenderLayer& layer,
    const RenderLayer& rootLayer,
    const RenderLayerHierarchy& hierarchy,
    const IRenderLayerInfoGetter& infoGetter,
    const renderLayerFilterFn& filter) {
  const Float screenWidth = rootLayer.size.width();
  const auto rect = convertRect(r, rootLayer, layer, screenWidth, infoGetter);
  if (!rectanglesIntersect(rect, deRectangleMake(PointZero, layer.size))) {
    return {};
  }

  const auto hitTestFn = [](const Rectangle& rect,
                            const RenderLayer& l) -> bool {
    return rectanglesIntersect(deRectangleMake(PointZero, l.size), rect);
  };

  const auto converterFn =
      [&infoGetter, screenWidth](
          const Rectangle& rect,
          const RenderLayer& l,
          const RenderLayer& sublayer) -> std::optional<Rectangle> {
    return convertRect(rect, sublayer, l, screenWidth, infoGetter);
  };

  return computeHitTestAncestorSetHelper(
      rect,
      hierarchy,
      layer,
      rootLayer,
      infoGetter,
      hitTestFn,
      converterFn,
      filter);
}

bool isCameraVideoStreamRenderLayer(const diamond::engine::RenderLayer& layer) {
  if (layer.type == diamond::engine::RenderLayerType::VIDEO) {
    return layer.contents == diamond::engine::cameraVideoStreamRearCameraID ||
        layer.contents == diamond::engine::cameraVideoStreamFrontCameraID;
  }

  return false;
}
} // namespace diamond::engine
