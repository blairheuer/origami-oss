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

#include "render_layer.h"

#include <diamond/foundation/render_layer_generated.h>

namespace diamond::engine {
#pragma mark - RenderLayer

bool RenderLayer::operator==(const RenderLayer& other) const {
  // NOTE: lastDirtiedEngineFrame is intentionally not part of equality and
  // is meant to be a cheap way to check equality itself.
  return type == other.type && layerPath == other.layerPath &&
      parentLayerPath == other.parentLayerPath && enable == other.enable &&
      hitTest == other.hitTest && wantsHover == other.wantsHover &&
      isPartOfLayoutSystem == other.isPartOfLayoutSystem &&
      position == other.position && origin == other.origin &&
      relativeTo == other.relativeTo && size == other.size &&
      pivot == other.pivot && rotation == other.rotation &&
      backgroundColor == other.backgroundColor && opacity == other.opacity &&
      scale == other.scale && cornerRadius == other.cornerRadius &&
      smoothCorners == other.smoothCorners && shadow == other.shadow &&
      alignmentInsets == other.alignmentInsets && contents == other.contents &&
      contentMode == other.contentMode &&
      foregroundColor == other.foregroundColor &&
      particles == other.particles && stroke == other.stroke &&
      path == other.path && gradient == other.gradient &&
      video == other.video && blur == other.blur && text == other.text &&
      mapSnapshot == other.mapSnapshot && mapView == other.mapView &&
      masksToBounds == other.masksToBounds &&
      standardShape == other.standardShape &&
      shouldSizeToParentWidth == other.shouldSizeToParentWidth &&
      shouldSizeToParentHeight == other.shouldSizeToParentHeight &&
      widthIsAuto == other.widthIsAuto && heightIsAuto == other.heightIsAuto &&
      blendMode == other.blendMode &&
      contentLayerEffects == other.contentLayerEffects &&
      reflectiveProps == other.reflectiveProps &&
      reflectiveContainerSmoothness == other.reflectiveContainerSmoothness &&
      reflectiveContainerProps == other.reflectiveContainerProps &&
      reflectiveContainerGaussianRadius ==
      other.reflectiveContainerGaussianRadius &&
      reflectiveElementOperation == other.reflectiveElementOperation &&
      view3D == other.view3D && model3DOrigin == other.model3DOrigin &&
      model3DOriginRotation == other.model3DOriginRotation &&
      model3DOriginScale == other.model3DOriginScale &&
      model3DOriginOrientation == other.model3DOriginOrientation &&
      model3DPlayback == other.model3DPlayback && setup3D == other.setup3D &&
      cloneSourceLayerPath == other.cloneSourceLayerPath;
}

bool RenderLayer::operator!=(const RenderLayer& other) const {
  return !(*this == other);
}

std::ostream& operator<<(std::ostream& s, RenderLayer const& v) {
  s << v.layerPath.legacyPatchID();
  return s;
}

static std::ostream& _helper(
    std::ostream& s,
    RenderLayerHierarchy const& v,
    std::string indent,
    bool isMasked) {
  for (const auto& vv : v.maskedLayers) {
    _helper(s, vv, indent, true);
  }

  std::string newIndent = indent + "-";
  s << "-" << indent << (isMasked ? "v" : "");
#if !PrintIndexPathAsHex
  s << v.layerPath.legacyPatchID();
#endif
  s << "[" << v.layerPath << "]";
#if !PrintIndexPathAsHex
  s << "(" << v.recursiveChildAddedOrDeletedFrame << ")";
#endif
  s << std::endl;

  for (const auto& vv : v.sublayers) {
    _helper(s, vv, newIndent, isMasked);
  }
  return s;
}

std::ostream& operator<<(std::ostream& s, RenderLayerHierarchy const& v) {
  _helper(s, v, "", false);
  return s;
}

bool RenderLayer::isValid(void) const {
  // The layer must have a layer path or be enabled (case of the root) to be
  // valid.
  return !layerPath.empty() || enable;
}

static bool _isCornerComponentValid(Float v) {
  return (v > 0.0);
}

Float RenderLayer::radius() const {
  Float maxRadiusComponent = max(
      max(max(cornerRadius.x, cornerRadius.y), cornerRadius.z), cornerRadius.w);
  if (!_isCornerComponentValid(maxRadiusComponent)) {
    return 0.0;
  }
  return maxRadiusComponent;
}

bool RenderLayer::hasCornerRadius() const {
  return (
      !math::FloatIsZero(cornerRadius.x) ||
      !math::FloatIsZero(cornerRadius.y) ||
      !math::FloatIsZero(cornerRadius.z) || !math::FloatIsZero(cornerRadius.w));
}

bool RenderLayer::hasContinuousCorners() const {
  return smoothCorners || type == RenderLayerType::PRIVATE_REFLECTIVE_LAYER ||
      type == RenderLayerType::PRIVATE_REFLECTIVE_CONTAINER ||
      type == RenderLayerType::PRIVATE_REFLECTIVE_ELEMENT;
}

static bool _cornerRadiusComponentAreEqual(
    const diamond::engine::Float a,
    const diamond::engine::Float b) {
  // Corner radius component are equal only if both have the same value or both
  // are not valid regardless of their invalid value.
  return (
      (!_isCornerComponentValid(a) && !_isCornerComponentValid(b)) ||
      math::FloatsEqual(a, b));
}

bool RenderLayer::allCornerRadiusComponentsAreEqual() const {
  return (
      _cornerRadiusComponentAreEqual(cornerRadius.x, cornerRadius.y) &&
      _cornerRadiusComponentAreEqual(cornerRadius.y, cornerRadius.z) &&
      _cornerRadiusComponentAreEqual(cornerRadius.z, cornerRadius.w));
}

static bool _cornerRadiusComponentIsEqualPseudoIndependent(
    const diamond::engine::Float component,
    const diamond::engine::Float maxRadiusComponent) {
  return (
      _isCornerComponentValid(component) &&
      math::FloatsEqual(component, maxRadiusComponent));
}

bool RenderLayer::isPseudoIndependentCornerRadius() const {
  Float maxRadiusComponent = radius();
  return (
      _cornerRadiusComponentIsEqualPseudoIndependent(
          cornerRadius.x, maxRadiusComponent) &&
      _cornerRadiusComponentIsEqualPseudoIndependent(
          cornerRadius.y, maxRadiusComponent) &&
      _cornerRadiusComponentIsEqualPseudoIndependent(
          cornerRadius.z, maxRadiusComponent) &&
      _cornerRadiusComponentIsEqualPseudoIndependent(
          cornerRadius.w, maxRadiusComponent));
}

bool RenderLayer::hasValidStroke() const {
  if (stroke.has_value()) {
    if (stroke->strokeWidth > 0. &&
        !math::FloatIsZero(stroke->strokeColor.getFirstColor().alpha()) &&
        !math::FloatsEqual(stroke->strokeStart, stroke->strokeEnd)) {
      return true;
    }
  }
  return false;
}

bool RenderLayer::hasValidShadow() const {
  if (shadow.has_value()) {
    // Shadow is valid if the both color and opacity are not 0
    if (!math::FloatIsZero(shadow->color.getFirstColor().alpha()) &&
        !math::FloatIsZero(shadow->opacity)) {
      return true;
    }
  }
  return false;
}

bool RenderLayer::isKindOfFillType() const {
  return (
      type == RenderLayerType::GRADIENT ||
      type == RenderLayerType::COLOR_FILL ||
      type == RenderLayerType::PRIVATE_BLUR);
}

static bool isGradientColorOpaque(const GradientColor& color) {
  if (color.type == GradientColorType::NONE) {
    // Solid color - check the first color
    return math::FloatsEqual(color.getFirstColor().alpha(), 1.0);
  }
  // Gradient - check all stops
  for (const auto& stop : color.gradientStops) {
    if (!math::FloatsEqual(stop.color.alpha(), 1.0)) {
      return false;
    }
  }
  return true;
}

bool RenderLayer::hasOpaqueBackgroundColor() const {
  return isGradientColorOpaque(backgroundColor);
}

bool RenderLayer::hasOpaqueGradient() const {
  return gradient.has_value() && isGradientColorOpaque(gradient->gradient);
}

bool RenderLayer::canOccludeLayersBehind() const {
  // Layer must be enabled
  if (!enable) {
    return false;
  }

  // Must have full opacity
  if (!math::FloatsEqual(opacity, 1.0)) {
    return false;
  }

  // Must not have outer shadow (extends beyond bounds)
  if (hasValidShadow()) {
    return false;
  }

  // Must not be a blur layer (blurs are semi-transparent by nature)
  if (blur.has_value()) {
    return false;
  }

  // Check layer type - only certain types can occlude
  switch (type) {
    case RenderLayerType::SHAPE:
    case RenderLayerType::STANDARD_SHAPE:
      // Only rectangle shapes can occlude
      if (standardShape != StandardShape::RECTANGLE) {
        return false;
      }
      return hasOpaqueBackgroundColor();

    case RenderLayerType::DEFAULT:
    case RenderLayerType::COLOR_FILL:
    case RenderLayerType::TEXT:
    case RenderLayerType::SCENE_GROUP:
      return hasOpaqueBackgroundColor();

    case RenderLayerType::IMAGE:
    case RenderLayerType::VIDEO:
    case RenderLayerType::HLS:
      // TODO: Images and videos may be not opaque. Consider
      // checking image metadata (e.g., hasAlpha flag) or video format to enable
      // occlusion culling for opaque media layers. For now just assume it
      // doesn't occludes
      return false;

    case RenderLayerType::STATIC_MAP:
    case RenderLayerType::MAP_VIEW:
      // The map layer is always opaque if the opacity is 1.0
      return true;
    case RenderLayerType::GRADIENT:
      return hasOpaqueGradient();
    case RenderLayerType::PRIVATE_BLUR:
    case RenderLayerType::PRIVATE_REFLECTIVE_LAYER:
    case RenderLayerType::PRIVATE_REFLECTIVE_CONTAINER:
    case RenderLayerType::PRIVATE_REFLECTIVE_ELEMENT:
      // This is apple's private blur/reflective layer, which is never opaque
    case RenderLayerType::EMBODIMENT_LAYER:
      // Deprecated layer type, never opaque.
    case RenderLayerType::CLONE_LAYER:
      // Clone layers replay another layer's content and should not occlude
    case RenderLayerType::PARTICLE:
    case RenderLayerType::KEYFRAMES:
    case RenderLayerType::KEYFRAMES1:
    case RenderLayerType::LOTTIE:
      // These are animation, which is likely not opaque and complicated to
      // figure out, so just ignore this for occlusion
    case RenderLayerType::MODEL:
    case RenderLayerType::ILLUSTRATION:
      // These have been deprecated and should not show up.
    case RenderLayerType::SHADER:
    case RenderLayerType::VIEW_3D:
    case RenderLayerType::MODEL_3D:
    case RenderLayerType::GROUP_3D:
      return false;
  }
}

#pragma mark - RenderLayerHierarchy

bool RenderLayerHierarchy::operator==(const RenderLayerHierarchy& other) const {
  return layerPath == other.layerPath && sublayers == other.sublayers &&
      maskedLayers == other.maskedLayers;
}

bool RenderLayerHierarchy::operator!=(const RenderLayerHierarchy& other) const {
  return !(*this == other);
}

/// Recursively finds the hierarchy
static std::optional<RenderLayerSubHierarchy> _findHierarchyHelper(
    const PatchIndexPath& path,
    const RenderLayerHierarchy& currentHierarchy) {
  if (currentHierarchy.layerPath == path) {
    RenderLayerSubHierarchy result;
    result = {
        .parentPath = emptyPatchIndexPath(),
        .index = 0,
        .mask = false,
        .subHierarchy = currentHierarchy,
    };
    return result;
  }

  auto matchPatchIndex = [path](RenderLayerHierarchy h) {
    return (h.layerPath == path);
  };
  auto foundSublayer = std::find_if(
      std::begin(currentHierarchy.sublayers),
      std::end(currentHierarchy.sublayers),
      matchPatchIndex);
  if (foundSublayer != std::end(currentHierarchy.sublayers)) {
    RenderLayerSubHierarchy result;
    result = {
        .parentPath = currentHierarchy.layerPath,
        .index = (foundSublayer - std::begin(currentHierarchy.sublayers)),
        .mask = false,
        .subHierarchy = *foundSublayer,
    };
    return result;
  }

  auto foundMask = std::find_if(
      std::begin(currentHierarchy.maskedLayers),
      std::end(currentHierarchy.maskedLayers),
      matchPatchIndex);
  if (foundMask != std::end(currentHierarchy.maskedLayers)) {
    RenderLayerSubHierarchy result;
    result = {
        .parentPath = currentHierarchy.layerPath,
        .index = (foundMask - std::begin(currentHierarchy.maskedLayers)),
        .mask = true,
        .subHierarchy = *foundMask,
    };
    return result;
  }

  for (const auto& sublayerHierarchy : currentHierarchy.sublayers) {
    const auto res = _findHierarchyHelper(path, sublayerHierarchy);
    if (res.has_value()) {
      return res;
    }
  }

  for (const auto& maskedLayerHierarchy : currentHierarchy.maskedLayers) {
    const auto res = _findHierarchyHelper(path, maskedLayerHierarchy);
    if (res.has_value()) {
      return res;
    }
  }

  return std::nullopt;
}

std::optional<RenderLayerSubHierarchy> RenderLayerHierarchy::subHierarchyFrom(
    const PatchIndexPath& path) const {
  return _findHierarchyHelper(path, *this);
}

static bool _insertHierarchyHelper(
    RenderLayerHierarchy& currentHierarchy,
    const RenderLayerSubHierarchy& newHierarchy) {
  if (newHierarchy.parentPath == currentHierarchy.layerPath) {
    std::vector<RenderLayerHierarchy>& l = (newHierarchy.mask)
        ? currentHierarchy.maskedLayers
        : currentHierarchy.sublayers;
    // If the inserting point is not valid, we do nothing as if the parent
    // wasn't found.
    if (newHierarchy.index > l.size()) {
      return false;
    }
    auto pos = l.begin() + newHierarchy.index;
    // Insert element with the specific position in vector
    l.insert(pos, newHierarchy.subHierarchy);
    return true;
  }

  for (auto& sublayerHierarchy : currentHierarchy.sublayers) {
    if (_insertHierarchyHelper(sublayerHierarchy, newHierarchy)) {
      return true;
    }
  }

  for (auto& maskedLayerHierarchy : currentHierarchy.maskedLayers) {
    if (_insertHierarchyHelper(maskedLayerHierarchy, newHierarchy)) {
      return true;
    }
  }

  return false;
}

static std::optional<RenderLayerHierarchy> _removeHierarchyHelper(
    RenderLayerHierarchy& currentHierarchy,
    RenderLayerHierarchy& parentHierarchy,
    const PatchIndexPath& path) {
  if (path == currentHierarchy.layerPath) {
    auto matchPatchIndex = [path](RenderLayerHierarchy h) {
      return (h.layerPath == path);
    };
    auto foundSublayer = std::find_if(
        std::begin(parentHierarchy.sublayers),
        std::end(parentHierarchy.sublayers),
        matchPatchIndex);
    if (foundSublayer != std::end(parentHierarchy.sublayers)) {
      RenderLayerHierarchy h = *foundSublayer;
      parentHierarchy.sublayers.erase(foundSublayer);
      return h;
    }

    auto foundMask = std::find_if(
        std::begin(parentHierarchy.maskedLayers),
        std::end(parentHierarchy.maskedLayers),
        matchPatchIndex);
    if (foundMask != std::end(parentHierarchy.maskedLayers)) {
      RenderLayerHierarchy m = *foundMask;
      parentHierarchy.maskedLayers.erase(foundSublayer);
      return m;
    }
  }

  for (auto& sublayerHierarchy : currentHierarchy.sublayers) {
    const auto res =
        _removeHierarchyHelper(sublayerHierarchy, currentHierarchy, path);
    if (res.has_value()) {
      return res;
    }
  }

  for (auto& maskedLayerHierarchy : currentHierarchy.maskedLayers) {
    const auto res =
        _removeHierarchyHelper(maskedLayerHierarchy, currentHierarchy, path);
    if (res.has_value()) {
      return res;
    }
  }

  return std::nullopt;
}

static void _recursivelyFlattenIndexPathsHelper(
    const RenderLayerHierarchy& currentHierarchy,
    std::vector<PatchIndexPath>& vector) {
  vector.push_back(currentHierarchy.layerPath);

  for (const auto& sublayerHierarchy : currentHierarchy.sublayers) {
    _recursivelyFlattenIndexPathsHelper(sublayerHierarchy, vector);
  }

  for (const auto& maskedLayerHierarchy : currentHierarchy.maskedLayers) {
    _recursivelyFlattenIndexPathsHelper(maskedLayerHierarchy, vector);
  }
}

bool RenderLayerHierarchy::addSubHierarchy(
    const RenderLayerSubHierarchy& subhierarchy) {
  return _insertHierarchyHelper(*this, subhierarchy);
}

std::vector<PatchIndexPath> RenderLayerHierarchy::removeLayer(
    const PatchIndexPath& path) {
  const auto removedHierarchy = _removeHierarchyHelper(*this, *this, path);
  if (removedHierarchy.has_value()) {
    std::vector<PatchIndexPath> vec;
    _recursivelyFlattenIndexPathsHelper(*removedHierarchy, vec);
    return vec;
  }

  return {};
}

static void getSparseCopyVectorHelper(
    const std::vector<RenderLayerHierarchy>& toCopy,
    std::vector<RenderLayerHierarchy>& destination,
    const FrameNumber includeChangesAfterFrame) {
  destination.reserve(toCopy.size());
  for (const auto& layer : toCopy) {
    destination.push_back(layer.getSparseCopy(includeChangesAfterFrame));
  }
}

RenderLayerHierarchy RenderLayerHierarchy::getSparseCopy(
    const FrameNumber includeChangesAfterFrame) const {
  RenderLayerHierarchy copy = {
      .layerPath = layerPath,
      .recursiveChildAddedOrDeletedFrame = recursiveChildAddedOrDeletedFrame};

  // If the flag says we haven't updated this part of the tree, then we can
  // skip adding the children / maskedLayers. That is what makes this tree
  // "sparse"
  if (recursiveChildAddedOrDeletedFrame > includeChangesAfterFrame) {
    getSparseCopyVectorHelper(
        sublayers, copy.sublayers, includeChangesAfterFrame);
    getSparseCopyVectorHelper(
        maskedLayers, copy.maskedLayers, includeChangesAfterFrame);
  }
  return copy;
}

static void updateUsingSparseHierarchyHelper(
    std::vector<RenderLayerHierarchy>& originalSlice,
    const std::vector<RenderLayerHierarchy>& sparseHierarchySlice,
    folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy>*
        outDeletedHierarchies) {
  auto originalSliceIt = originalSlice.begin();
  for (const auto& sparseLayer : sparseHierarchySlice) {
    if (originalSliceIt == originalSlice.end()) {
      // We definitely need to add this as a new layer, because it didn't
      // exist in originalSlice. No need to recurse, because by copying this
      // new layer we get all the children automatically
      originalSliceIt = originalSlice.insert(originalSliceIt, sparseLayer);
      std::advance(
          originalSliceIt, 1); // Advance to point to the one *after* this
      continue;
    }

    if (originalSliceIt->layerPath != sparseLayer.layerPath) {
      // There is an existing layer that doesn't match the next layer in the
      // new hierarchy. We need to decide if this layer should be deleted or
      // not. We do this by skipping ahead to see if sparseLayer exists later
      // on in the slice.
      auto findLaterMatchIt = std::next(originalSliceIt, 1);
      while (findLaterMatchIt != originalSlice.end() &&
             findLaterMatchIt->layerPath != sparseLayer.layerPath) {
        std::advance(findLaterMatchIt, 1);
      }

      if (findLaterMatchIt == originalSlice.end()) {
        // No existing layer was found. That means that this sparseLayer is
        // new and should be inserted. When we copy sparseLayer into the
        // hierarchy we get all the children of the sparseLayer automatically,
        // so there is no need to recurse.
        originalSliceIt = originalSlice.insert(originalSliceIt, sparseLayer);
        std::advance(
            originalSliceIt, 1); // Advance to point to the one *after* this
        continue;
      } else {
        // This means we found a match later on in the slice! All layers from
        // originalSliceIt to findLaterMatchIt have been deleted and need to
        // be removed
        if (outDeletedHierarchies) {
          // Keep track of these deleted layers
          for (auto deletedLayerIterator = originalSliceIt;
               deletedLayerIterator != findLaterMatchIt;
               ++deletedLayerIterator) {
            const auto& renderLayerHierarchy = *deletedLayerIterator;
            outDeletedHierarchies->emplace(
                renderLayerHierarchy.layerPath, renderLayerHierarchy);
          }
        }

        originalSliceIt =
            originalSlice.erase(originalSliceIt, findLaterMatchIt);
        // originalSliceIt should now be pointing to the layer we matched
        // earlier. We want this to now fall through to the next if statement
        // that will see it matches and will update it recursively
      }
    }

    if (originalSliceIt != originalSlice.end() &&
        originalSliceIt->layerPath == sparseLayer.layerPath) {
      // A match! This layer already existed in the original slice.
      // If the recursiveChildAddedOrDeletedFrame is out of date then we need
      // to recurse and update all the children. If they already match, then
      // there is nothing to do
      if (originalSliceIt->recursiveChildAddedOrDeletedFrame !=
          sparseLayer.recursiveChildAddedOrDeletedFrame) {
        originalSliceIt->recursiveChildAddedOrDeletedFrame =
            sparseLayer.recursiveChildAddedOrDeletedFrame;
        // We need to update the children to match
        updateUsingSparseHierarchyHelper(
            originalSliceIt->sublayers,
            sparseLayer.sublayers,
            outDeletedHierarchies);
        updateUsingSparseHierarchyHelper(
            originalSliceIt->maskedLayers,
            sparseLayer.maskedLayers,
            outDeletedHierarchies);
      }
    } else {
      // Something went wrong!
#if DEBUG
      assert(
          false && "The incremental update of the RenderLayerHierarchy failed");
#endif
    }
    std::advance(originalSliceIt, 1);
  }

  if (originalSliceIt != originalSlice.end()) {
    // Any leftover layers must have been deleted because they weren't in the
    // new hierarchy
    if (outDeletedHierarchies) {
      // Keep track of these deleted layers
      for (auto deletedLayerIterator = originalSliceIt;
           deletedLayerIterator != originalSlice.end();
           ++deletedLayerIterator) {
        const auto& renderLayerHierarchy = *deletedLayerIterator;
        outDeletedHierarchies->emplace(
            renderLayerHierarchy.layerPath, renderLayerHierarchy);
      }
    }
    originalSliceIt = originalSlice.erase(originalSliceIt, originalSlice.end());
  }
}

void RenderLayerHierarchy::updateUsingSparseHierarchy(
    const RenderLayerHierarchy& sparseHierarchy,
    folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy>*
        outDeletedHierarchies) {
  this->layerPath = sparseHierarchy.layerPath;
  if (this->recursiveChildAddedOrDeletedFrame !=
      sparseHierarchy.recursiveChildAddedOrDeletedFrame) {
    this->recursiveChildAddedOrDeletedFrame =
        sparseHierarchy.recursiveChildAddedOrDeletedFrame;

    updateUsingSparseHierarchyHelper(
        this->sublayers, sparseHierarchy.sublayers, outDeletedHierarchies);
    updateUsingSparseHierarchyHelper(
        this->maskedLayers,
        sparseHierarchy.maskedLayers,
        outDeletedHierarchies);
  }
}

static void _traverseHierarchyForChanges(
    std::set<PatchIndexPath>& changes,
    RenderLayerHierarchy const& v,
    const FrameNumber frame) {
  for (const auto& vv : v.maskedLayers) {
    _traverseHierarchyForChanges(changes, vv, frame);
  }

  if (v.recursiveChildAddedOrDeletedFrame > frame) {
    changes.insert(v.layerPath);
  }

  for (const auto& vv : v.sublayers) {
    _traverseHierarchyForChanges(changes, vv, frame);
  }
}

std::set<PatchIndexPath> RenderLayerHierarchy::changedHierarchiesSinceFrame(
    const FrameNumber frame) const {
  std::set<PatchIndexPath> changes;
  _traverseHierarchyForChanges(changes, *this, frame);
  return changes;
}

const RenderLayer& invalidRenderLayer(void) {
  // A RenderLayer is invalid if enabled is false and it has no layer path
  // specified.
  static RenderLayer invalidRenderLayer{.enable = false};
  return invalidRenderLayer;
}

} // namespace diamond::engine
