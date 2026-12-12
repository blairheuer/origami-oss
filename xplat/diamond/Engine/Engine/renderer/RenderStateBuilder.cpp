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

#include "RenderStateBuilder.h"

#include <algorithm>
#include <vector>

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/utils/comparisons.h>
#include <folly/MapUtil.h>
#include "../builtins/DeviceOrientationPatch.h"
#include "../builtins/GesturePatch.h"
#include "../builtins/HoverPatch.h"
#include "../builtins/InteractionPatch.h"
#include "../builtins/layers.h"
#include "../builtins/media_capture_patches.h"
#include "../builtins/media_capture_state.h"
#include "../evaluation/EvalContainerInstance.h"
#include "../evaluation/EvalLayerEnumerator.h"
#include "../evaluation/EvalLayerRootInstance.h"
#include "../resource/ResourceManager.h"
#include "CachedRenderState.h"
#include "RenderStateBuilderConfig.h"
#include "RendererPatchInfo.h"
#include "YogaNodeContext.h"

#define DSetLayerPropertyIfChanged(layer, propertyName, newValue, frameNumber) \
  {                                                                            \
    const auto tempNewValueToPreventEvaluatingTwice = newValue;                \
    if (!diamond::comparisons::isEqual(                                        \
            (layer).propertyName, tempNewValueToPreventEvaluatingTwice)) {     \
      (layer).propertyName = tempNewValueToPreventEvaluatingTwice;             \
      (layer).lastDirtiedEngineFrame = frameNumber;                            \
    }                                                                          \
  }

namespace diamond::engine {
#pragma mark - RenderStateBuilder

// If you just use YGNodeSetChildren, then the old parent still has a reference
// to the child. We ran into a bug where the old parent would get new children
// and it would set all of the old children to have a nil owner, even though
// those children already had a new owner.
static inline void setYogaChildrenAfterRemovingOldParent(
    YGNodeRef newParent,
    const std::vector<YGNodeRef>& newChildren) {
  for (const auto& newChild : newChildren) {
    YGNodeRef oldParent = YGNodeGetOwner(newChild);
    if (oldParent && oldParent != newParent) {
      YGNodeRemoveChild(oldParent, newChild);
    }
  }
  YGNodeSetChildren(newParent, newChildren.data(), newChildren.size());
}

static inline void attachYogaNodesHelper(
    const renderer::IntermediateLayer& hierarchy,
    const RenderLayer& layer,
    renderer::CachedRenderStateSubHierarchy& state,
    const FrameNumber currentFrame) {
  if (hierarchy.recursiveChildAddedOrDeleted() < currentFrame) {
    // This piece of the hierarchy hasn't changed at all this frame, so we can
    // skip it and keep the same Yoga tree already set up.
    return;
  }

  YGNodeRef node = layer.yogaNode;

  std::vector<YGNodeRef> childNodes;
  childNodes.reserve(hierarchy.sublayers.size());

  for (const auto& child : hierarchy.sublayers) {
    const auto& childLayer = state.getLayerMustCheckIfValid(child.layerPath());
    if (childLayer.isValid()) {
      childNodes.emplace_back(childLayer.yogaNode);
      attachYogaNodesHelper(child, childLayer, state, currentFrame);

      if (const size_t maskedLayerCount = child.maskedLayers.size()) {
        // Masked layers are more like siblings than children. For each masked
        // layer we add them to the same parent
        childNodes.reserve(maskedLayerCount + childNodes.size());
        for (const auto& maskedByChild : child.maskedLayers) {
          const auto& maskedByChildLayer =
              state.getLayerMustCheckIfValid(maskedByChild.layerPath());
          if (maskedByChildLayer.isValid()) {
            childNodes.emplace_back(maskedByChildLayer.yogaNode);
            attachYogaNodesHelper(
                maskedByChild, maskedByChildLayer, state, currentFrame);
          } else {
            DEReportMustFix(
                "Unable to find masked child layer for attaching yoga nodes.");
          }
        }
      }
    } else {
      DEReportMustFix("Unable to find child layer for attaching yoga nodes.");
    }
  }

  // Alas, the model contains the children in an order opposite of what you'd
  // think. Reverse
  std::reverse(childNodes.begin(), childNodes.end());
  setYogaChildrenAfterRemovingOldParent(node, childNodes);
}

static inline void attachYogaNodes(
    YGNodeRef rootNode,
    renderer::CachedRenderStateSubHierarchy& subHierarchy,
    const FrameNumber currentFrame) {
  std::vector<YGNodeRef> childNodes;
  childNodes.reserve(subHierarchy.rootHierarchy.sublayers.size());

  for (const auto& hierarchy : subHierarchy.intermediateLayers) {
    const auto& layer =
        subHierarchy.getLayerMustCheckIfValid(hierarchy.layerPath());
    if (layer.isValid()) {
      attachYogaNodesHelper(hierarchy, layer, subHierarchy, currentFrame);
      childNodes.push_back(layer.yogaNode);
    } else {
      DEReportMustFix("Unable to find layer for attaching yoga nodes.");
    }

    for (const auto& masked : hierarchy.maskedLayers) {
      const auto& maskedLayer =
          subHierarchy.getLayerMustCheckIfValid(masked.layerPath());
      if (maskedLayer.isValid()) {
        attachYogaNodesHelper(masked, maskedLayer, subHierarchy, currentFrame);
        childNodes.push_back(maskedLayer.yogaNode);
      } else {
        DEReportMustFix(
            "Unable to find masked layer for attaching yoga nodes.");
      }
    }
  }

  std::reverse(childNodes.begin(), childNodes.end());
  setYogaChildrenAfterRemovingOldParent(rootNode, childNodes);
}

static inline void copyLayoutFromYoga(
    const RenderLayerHierarchy& hierarchy,
    renderer::CachedRenderStateSubHierarchy& state,
    FrameNumber currentFrame,
    const FloatVec2& parentSize) {
  auto& layer = state.getLayerMustCheckIfValid(hierarchy.layerPath);
  if (!layer.isValid()) {
    DEReportMustFix("Could not find layer from which to copy yoga layout.");
    return;
  }

  YGNodeRef node = layer.yogaNode;

  // Check for early return conditions.
  if (YGNodeGetHasNewLayout(node)) {
    // If we have new layout, then clear and continue to process this layer to
    // update from layout.
    YGNodeSetHasNewLayout(node, false);
  } else {
    // If we do not have new layout, then we can skip copying layout.
    return;
  }

  if (YogaNodeContext* context = (YogaNodeContext*)YGNodeGetContext(node)) {
    DSetLayerPropertyIfChanged(
        layer, alignmentInsets, context->alignmentInsets(), currentFrame);
  }

  engine::Float width = YGNodeLayoutGetWidth(node);
  engine::Float height = YGNodeLayoutGetHeight(node);

  // These are still needed for fills that size to the parent ignoring padding.
  if (layer.shouldSizeToParentWidth) {
    width = parentSize.x;
  }
  if (layer.shouldSizeToParentHeight) {
    height = parentSize.y;
  }

  width -= layer.alignmentInsets.x + layer.alignmentInsets.z;
  height -= layer.alignmentInsets.y + layer.alignmentInsets.w;

  DSetLayerPropertyIfChanged(
      layer, size, (FloatVec2{width, height}), currentFrame);

  DSetLayerPropertyIfChanged(
      layer,
      position,
      (FloatVec3{
          YGNodeLayoutGetLeft(node) + layer.alignmentInsets.x,
          YGNodeLayoutGetTop(node) + layer.alignmentInsets.y,
          layer.position.z}),
      currentFrame);

  // Now, adjust the position to take into account the anchor and pivot,
  // relative to parent size
  const FloatVec2 alignOffset{
      -width * (layer.relativeTo.x - layer.pivot.x),
      -height * (layer.relativeTo.y - layer.pivot.y)};
  DSetLayerPropertyIfChanged(
      layer,
      origin,
      (FloatVec2{
          parentSize.x * layer.relativeTo.x + layer.position.x + alignOffset.x,
          parentSize.y * layer.relativeTo.y + layer.position.y + alignOffset.y,
      }),
      currentFrame);

  for (const RenderLayerHierarchy& child : hierarchy.sublayers) {
    copyLayoutFromYoga(child, state, currentFrame, layer.size);
  }
  for (const RenderLayerHierarchy& child : hierarchy.maskedLayers) {
    copyLayoutFromYoga(child, state, currentFrame, parentSize);
  }
}

RenderStateBuilder::RenderStateBuilder() {
  cachedRenderState_.rootHierarchy = {
      .layerPath = rootLayer_.layerPath,
  };
}

inline static void setLayerIsInteractive(
    RenderLayer& renderLayer,
    const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
    const FrameNumber currentFrame) {
  DSetLayerPropertyIfChanged(
      renderLayer,
      hitTest,
      layerIsInteractiveProvider->layerIsInteractive(renderLayer.layerPath),
      currentFrame);
}

inline static void setLayerIsHoverable(
    RenderLayer& renderLayer,
    const ILayerIsHoverableProvider* const layerIsHoverableProvider,
    const FrameNumber currentFrame) {
  DSetLayerPropertyIfChanged(
      renderLayer,
      wantsHover,
      layerIsHoverableProvider->layerIsHoverable(renderLayer.layerPath),
      currentFrame);
}

static RenderLayerConfigurator& ensureConfiguratorExists(
    renderer::CachedRenderStateSubHierarchy& cachedRenderState,
    const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
    const ILayerIsHoverableProvider* const layerIsHoverableProvider,
    FrameNumber currentFrame,
    const renderer::IntermediateLayer* const layer) {
  static RenderLayerConfigurator invalidRenderLayerConfigurator =
      RenderLayerConfigurator(false);
  if (layer == nullptr) {
    DEReportMustFix("ensureConfiguratorExists called with null layer.");
    return invalidRenderLayerConfigurator;
  }

  const PatchIndexPath& layerPath = layer->layerPath();
  if (auto& existingConfigurator = cachedRenderState.getConfigurator(layerPath);
      existingConfigurator.isValid()) {
    // Confirm that the existing configuration is valid for the current
    // intermediate layer. See method for reasons that this may not be the case.
    if (existingConfigurator.isValidForIntermediateLayer(layer)) {
#if DEBUG
      if (existingConfigurator.lastRebuiltFrame == currentFrame) {
        DEReportMustFix(
            "This layer was visited twice, which means there is a duplicate IntermediateLayer. This is bad!");
      }
#endif
      existingConfigurator.lastRebuiltFrame = currentFrame;
      return existingConfigurator;
    } else {
      // Remove it so we can construct in place.
      cachedRenderState.configurators.erase(layerPath);
    }
  }

  // Create a new configurator in place in the map.
  auto insert = cachedRenderState.configurators.emplace(
      std::piecewise_construct,
      std::forward_as_tuple(layerPath),
      std::forward_as_tuple(layer));
  if (!insert.second) {
    DEReportMustFix("Failed to insert new RenderLayerConfigurator for layer.");
    return invalidRenderLayerConfigurator;
  }

  // Finish setting up and return configurator.
  auto& configurator = insert.first->second;
  configurator.lastRebuiltFrame = currentFrame;

  // Set interactive/hoverable on creation so that it is in sync
  setLayerIsInteractive(
      configurator.renderLayer, layerIsInteractiveProvider, currentFrame);
  setLayerIsHoverable(
      configurator.renderLayer, layerIsHoverableProvider, currentFrame);

  return configurator;
}

// Converts a std::list of layers to a std::vector of layer pointers to those
// same layers, so that we can access the layers in a different order than
// specified by potentially sorting (since they are in layout order but we
// want to send in z-index) order.
static std::vector<const renderer::IntermediateLayer*> _layerListToVector(
    const std::list<renderer::IntermediateLayer>& layers) {
  // Build vector of pointers that we can sort and do random access.
  std::vector<const renderer::IntermediateLayer*> result;
  result.reserve(layers.size());
  for (const auto& layer : layers) {
    result.emplace_back(&layer);
  }
  return result;
}

static bool sortByZIndex(
    const renderer::IntermediateLayer* a,
    const renderer::IntermediateLayer* b) {
  return a->zIndex() < b->zIndex();
}

// A Reflective Container renders one merged glass from its Reflective Element
// children; any other child cannot participate in the glass and must not render
// there. Skip such children so they never enter the render tree — the renderer
// never builds them (no CALayer, no video/audio side effects). They remain in
// the Editor model, simply inert no-ops in the render output.
static bool shouldSkipReflectiveContainerChild(
    const renderer::IntermediateLayer* const parent,
    const renderer::IntermediateLayer* const child) {
  return parent != nullptr && child != nullptr &&
      parent->builtin() == Builtin::PRIVATE_REFLECTIVE_CONTAINER &&
      child->builtin() != Builtin::PRIVATE_REFLECTIVE_ELEMENT;
}

static void rebuildFromIntermediateHelper(
    renderer::CachedRenderStateSubHierarchy& cachedRenderState,
    const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
    const ILayerIsHoverableProvider* const layerIsHoverableProvider,
    FrameNumber currentFrame,
    const PatchIndexPath& rootSublayerPath,
    const renderer::IntermediateLayer* const layer,
    const renderer::IntermediateLayer* const parent,
    const renderer::IntermediateLayer* const mask,
    std::vector<RenderLayerHierarchy>& slice) {
  if (layer == nullptr) {
    DEReportMustFix("rebuildFromIntermediateHelper called with null layer.");
    return;
  }

  auto& configurator = ensureConfiguratorExists(
      cachedRenderState,
      layerIsInteractiveProvider,
      layerIsHoverableProvider,
      currentFrame,
      layer);
  if (!configurator.isValid()) {
    return;
  }

  slice.push_back(
      {.layerPath = layer->layerPath(),
       .recursiveChildAddedOrDeletedFrame =
           layer->recursiveChildAddedOrDeleted()});
  RenderLayerHierarchy& hierarchy = slice.back();

  // Handle sublayers
  if (auto sublayers = _layerListToVector(layer->sublayers);
      !sublayers.empty()) {
    hierarchy.sublayers.reserve(sublayers.size());

    // Stable sort the sublayers into z-index order.
    if (diamond::engine::preferences::enableZIndexPort()) {
      std::stable_sort(sublayers.begin(), sublayers.end(), &sortByZIndex);
    }

    if (layer->shouldReverseSublayerZIndex()) {
      for (auto it = sublayers.crbegin(); it != sublayers.crend(); ++it) {
        if (shouldSkipReflectiveContainerChild(layer, *it)) {
          continue;
        }
        rebuildFromIntermediateHelper(
            cachedRenderState,
            layerIsInteractiveProvider,
            layerIsHoverableProvider,
            currentFrame,
            rootSublayerPath,
            *it,
            layer,
            nullptr,
            hierarchy.sublayers);
      }
    } else {
      for (const auto& sublayer : sublayers) {
        if (shouldSkipReflectiveContainerChild(layer, sublayer)) {
          continue;
        }
        rebuildFromIntermediateHelper(
            cachedRenderState,
            layerIsInteractiveProvider,
            layerIsHoverableProvider,
            currentFrame,
            rootSublayerPath,
            sublayer,
            layer,
            nullptr,
            hierarchy.sublayers);
      }
    }
  }

  // Handle masked layers
  if (auto maskedLayers = _layerListToVector(layer->maskedLayers);
      !maskedLayers.empty()) {
    hierarchy.maskedLayers.reserve(maskedLayers.size());

    // Stable sort the masked layers into z-index order.
    if (diamond::engine::preferences::enableZIndexPort()) {
      std::stable_sort(maskedLayers.begin(), maskedLayers.end(), &sortByZIndex);
    }

    // Masked layers are more like siblings than children. They lay out in our
    // common parent with us. We pass along information from our parent.

    // NOTE: Masked layers should be reversed based on their parent's sublayer
    // stacking, so we check this property on the parent, not the layer.
    if (parent && parent->shouldReverseSublayerZIndex()) {
      for (auto it = maskedLayers.crbegin(); it != maskedLayers.crend(); ++it) {
        rebuildFromIntermediateHelper(
            cachedRenderState,
            layerIsInteractiveProvider,
            layerIsHoverableProvider,
            currentFrame,
            rootSublayerPath,
            *it,
            parent,
            layer,
            hierarchy.maskedLayers);
      }
    } else {
      for (const auto& maskedLayer : maskedLayers) {
        // Masked layers are more like siblings than children. They lay out in
        // our common parent with us. We pass along information from our parent.
        rebuildFromIntermediateHelper(
            cachedRenderState,
            layerIsInteractiveProvider,
            layerIsHoverableProvider,
            currentFrame,
            rootSublayerPath,
            maskedLayer,
            parent,
            layer,
            hierarchy.maskedLayers);
      }
    }
  }

  // Now remap the ID if necessary
  if (!layer->isRoot()) {
    const PatchIndexPath& parentLayerPath =
        parent ? parent->layerPath() : emptyPatchIndexPath();

    // Update the layer with its parent identifier, in case it is renamed.
    configurator.renderLayer.parentLayerPath = parentLayerPath;

    // Update the layer mask if it has one.
    const PatchIndexPath& maskLayerPath =
        mask ? mask->layerPath() : emptyPatchIndexPath();
    configurator.renderLayer.maskLayerPath = maskLayerPath;

    const bool isSublayerContainer =
        layer->builtin() == Builtin::SUBLAYER_CONTAINER;
    if (isSublayerContainer) {
      const bool isSublayerContainerForArtboard =
          cachedRenderState.allArtboardIDs.contains(
              parentLayerPath.lastPatchID());
      if (isSublayerContainerForArtboard) {
        const PatchIndexPath& layerPath = layer->layerPath();
        cachedRenderState.subHierarchiesByRenderRootPath[layerPath] = hierarchy;
        // Append the render root id to keep track which root sublayer the root
        // render belongs to
        auto& subHierarchyRenderRootIds =
            cachedRenderState.subHierarchyRenderRootPathsByRootSublayerPath
                [rootSublayerPath];
        subHierarchyRenderRootIds.push_back(layerPath);
      }
    }
  }
}

static void updateLoopCountForLayerPath(
    const PatchIndexPath& layerPath,
    folly::F14FastMap<PatchIndexPath, folly::F14FastMap<ID, LoopCount>>&
        nextLoopCounts,
    folly::F14FastMap<PatchIndexPath, folly::F14FastMap<ID, LoopCount>>&
        previousLoopCounts,
    folly::F14FastSet<PatchIndexPath>& layersWithUpdatedLoopCount) {
  const auto containerPath = layerPath.parent();
  if (!containerPath.has_value()) {
    return;
  }

  // Increment in the next loop count.
  {
    auto& containerLoopCounts = nextLoopCounts[*containerPath];
    const auto mainPatchID = layerPath.lastPatchID();
    // Find so we can increment if found or insert if not found.
    auto it = containerLoopCounts.find(mainPatchID);
    if (it == containerLoopCounts.end()) {
      // Not found, so insert with count of 1 for this layer.
      containerLoopCounts[mainPatchID] = 1;
    } else {
      // Found, so increment by 1 for this layer.
      it->second++;
    }
  }

  // Adjust in the previous loop count to track loop count changes.
  bool loopCountChanged = false;

  auto& containerLoopCounts = previousLoopCounts[*containerPath];
  const auto mainPatchID = layerPath.lastPatchID();
  auto it = containerLoopCounts.find(mainPatchID);
  if (it == containerLoopCounts.end()) {
    // Layer was not in previous count, but exists on this frame, so its loop
    // count has changed from zero to something.
    loopCountChanged = true;
    // Set the loop count to LoopCountMax as a marker that we have already
    // processed this layer, so we can skip it in we find again.
    containerLoopCounts[mainPatchID] = LoopMaxCount;
  } else if (it->second == 0) {
    // Loop count is zero, so we must have a higher loop count now, so we
    // should record this as changed.
    loopCountChanged = true;
    // Set the loop count to LoopCountMax as a marker that we have already
    // processed this layer, so we can skip it in we find again.
    it->second = LoopMaxCount;
  } else if (it->second != LoopMaxCount) {
    // Loop count is greater than zero and not the LoopMaxCount marker,
    // so just decrement to consume a loop index.
    it->second--;
  }

  // Include the layer if the loop count changed.
  if (loopCountChanged) {
    // Note that we do not include the loop index as we are referring to the
    // entire layer.
    layersWithUpdatedLoopCount.insert(
        layerPath.withLastLoopIndex(LoopIndexAny));
  }
}

static void rebuildFromIntermediate(
    renderer::CachedRenderStateSubHierarchy& cachedRenderState,
    const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
    const ILayerIsHoverableProvider* const layerIsHoverableProvider,
    const FrameNumber currentFrame,
    folly::F14FastSet<PatchIndexPath>& layersWithUpdatedLoopCount,
    folly::F14FastSet<PatchIndexPath>& layersWithUpdatedInfo) {
  cachedRenderState.rootHierarchy.sublayers.clear();
  cachedRenderState.rootHierarchy.recursiveChildAddedOrDeletedFrame =
      currentFrame;
  cachedRenderState.subHierarchiesByRenderRootPath.clear();
  cachedRenderState.subHierarchyRenderRootPathsByRootSublayerPath.clear();

  // Grab the previous loop counts by swap to reset for next.
  folly::F14FastMap<PatchIndexPath, folly::F14FastMap<ID, LoopCount>>
      previousLoopCounts;
  std::swap(cachedRenderState.loopCounts_, previousLoopCounts);

  if (auto layers = _layerListToVector(cachedRenderState.intermediateLayers);
      !layers.empty()) {
    cachedRenderState.rootHierarchy.sublayers.reserve(layers.size());

    // Stable sort the sublayers into z-index order.
    if (diamond::engine::preferences::enableZIndexPort()) {
      std::stable_sort(layers.begin(), layers.end(), &sortByZIndex);
    }

    for (const auto& layer : layers) {
      rebuildFromIntermediateHelper(
          cachedRenderState,
          layerIsInteractiveProvider,
          layerIsHoverableProvider,
          currentFrame,
          layer->layerPath(),
          layer,
          nullptr,
          nullptr,
          cachedRenderState.rootHierarchy.sublayers);
    }
  }

  // Remove any RenderLayerConfigurators which weren't visited, and also update
  // loop count
  auto& nextLoopCounts = cachedRenderState.loopCounts_;
  for (auto iter = cachedRenderState.configurators.begin();
       iter != cachedRenderState.configurators.end();) {
    const auto& configurator = iter->second;
    if (configurator.lastRebuiltFrame != currentFrame) {
      layersWithUpdatedInfo.emplace(configurator.renderLayer.layerPath);
      iter = cachedRenderState.configurators.erase(iter);
    } else {
      updateLoopCountForLayerPath(
          configurator.renderLayer.layerPath,
          nextLoopCounts,
          previousLoopCounts,
          layersWithUpdatedLoopCount);
      ++iter;
    }
  }

  // Anything left in previousLoopCounts that does not have a loop count of zero
  // or is the LoopMaxCount marker that we have processed it, is a layer that
  // had had larger loop count before and a smaller loop count now, so we must
  // add it to our set of layers with updated loop counts.
  for (const auto& container : previousLoopCounts) {
    const auto& containerPath = container.first;
    for (const auto& layerCount : container.second) {
      if (layerCount.second > 0 && layerCount.second < LoopMaxCount) {
        // Reconstruct the layer path from the container and main identifier.
        // Note that we do not include the loop index as we are referring to the
        // entire layer.
        layersWithUpdatedLoopCount.emplace(
            containerPath.child(layerCount.first, LoopIndexAny));
      }
    }
  }
}

static bool runFinalizeConfiguration(
    const RenderLayerHierarchy& layer,
    const ParentToChildLayerConfigurationState& parentContext,
    const bool parentContextChanged,
    const bool screenScaleChanged,
    const RenderLayerConfigurator::ImageSizeGetter& imageSizeGetter,
    renderer::CachedRenderStateSubHierarchy& cachedRenderState,
    const bool isFirstChild,
    const FrameNumber currentFrame) {
  auto& configurator = cachedRenderState.getConfigurator(layer.layerPath);
  if (!configurator.isValid()) {
    return false;
  }

  if (parentContextChanged || screenScaleChanged ||
      configurator.layoutNeedsFinalization) {
    configurator.finalizeLayoutConfiguration(
        parentContext, imageSizeGetter, isFirstChild, currentFrame);
  }

  // We have to finalize layout in the layout stacking order so that we know
  // which one is "first" in the layout order so that we can properly apply
  // modifications to it.
  const bool reverse =
      configurator.configurationStateForChildren.layoutSublayerStacking ==
      SublayerStacking::LastOnTop;
  if (reverse) {
    bool isFirstChildSublayer = true;
    // Reverse iterate
    for (auto it = layer.sublayers.rbegin(); it != layer.sublayers.rend();
         ++it) {
      if (runFinalizeConfiguration(
              *it,
              configurator.configurationStateForChildren,
              configurator.configurationStateForChildrenChanged,
              screenScaleChanged,
              imageSizeGetter,
              cachedRenderState,
              isFirstChildSublayer,
              currentFrame)) {
        isFirstChildSublayer = false;
      }
    }
  } else {
    bool isFirstChildSublayer = true;
    // Forward iterate
    for (const auto& sublayer : layer.sublayers) {
      if (runFinalizeConfiguration(
              sublayer,
              configurator.configurationStateForChildren,
              configurator.configurationStateForChildrenChanged,
              screenScaleChanged,
              imageSizeGetter,
              cachedRenderState,
              isFirstChildSublayer,
              currentFrame)) {
        isFirstChildSublayer = false;
      }
    }
  }
  for (const auto& masked : layer.maskedLayers) {
    runFinalizeConfiguration(
        masked,
        parentContext,
        parentContextChanged,
        screenScaleChanged,
        imageSizeGetter,
        cachedRenderState,
        false, // Masked layers are not considered the first child ever
        currentFrame);
  }
  configurator.configurationStateForChildrenChanged = false;

  return true;
}

void RenderStateBuilder::updateHierarchy(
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
    const folly::F14FastSet<PatchID>& forceEnabledArtboardIDs) {
#if D_DISABLE_LAYER_CONFIGURATION_CACHE
  forceUpdate = true;
#endif

  // Artboards can be delayed, so force an update when it changes.
  // NOTE: Eventually the config.shouldRenderDisabledArtboards will just be
  // passed into EvalTreeBuilder to mark the layers as they are created.
  if (config.shouldRenderDisabledArtboards &&
      cachedRenderState.forceEnabledArtboardIDs != forceEnabledArtboardIDs) {
    forceUpdate = true;
  }

  if (forceUpdate) {
    // Force a rebuild from scratch
    cachedRenderState.intermediateLayers.clear();
  }

  // Generate IntermediateLayers from the EvalLayers.
  intermediateLayersChanged_ = EvalLayerEnumerator::updateIntermediateLayers(
      evalLayerRootInstance,
      cachedRenderState.intermediateLayers,
      forceEnabledArtboardIDs,
      forceUpdate,
      currentFrame);

  // Determine whether we need to rebuild the from the intermediate layers.
  const bool needsRebuild = forceUpdate || intermediateLayersChanged_ ||
      cachedRenderState.allArtboardIDs != allArtboardIDs ||
      cachedRenderState.forceEnabledArtboardIDs != forceEnabledArtboardIDs;

  // Clear out layers with updated loop count, so that it will be empty if we
  // do not change the hierarchy and recomputed cleanly otherwise.
  layersWithUpdatedLoopCount_.clear();
  // Clear out layers with updated info, so that we can add layers that are
  // removed while we rebuild from intermediate. We will add actually changed
  // layers at the end of this method, as other things could trigger actual
  // updates.
  layersWithUpdatedInfo_.clear();
  if (needsRebuild) {
    cachedRenderState.allArtboardIDs = allArtboardIDs;
    cachedRenderState.forceEnabledArtboardIDs = forceEnabledArtboardIDs;
    rebuildFromIntermediate(
        cachedRenderState,
        layerIsInteractiveProvider,
        layerIsHoverableProvider,
        currentFrame,
        layersWithUpdatedLoopCount_,
        layersWithUpdatedInfo_);
    // Note the frame for this rebuild.
    layerHierarchyChangedOnFrame_ = currentFrame;
  }

  // Update all layers, if necessary.
  for (auto& layerConfiguratorIt : cachedRenderState.configurators) {
    layerConfiguratorIt.second.configure(forceUpdate, currentFrame);
  }

  const auto screenScale = config.screenScale;
  const bool screenScaleChanged = cachedRenderState.screenScale != screenScale;
  cachedRenderState.screenScale = screenScale;

  // Avoid copying the shared_ptr to the resource manager in the image getter
  // function.
  const auto* const resourceManagerPtr = resourceManager.get();
  const auto imageSizeGetter = [resourceManagerPtr,
                                screenScale](const ID resourceID) -> FloatVec2 {
    const auto& resource = resourceManagerPtr->getResource(resourceID);
    if (resourceIsImage(resource)) {
      const auto image = resourceAsImage(resource);
      const Float scale = image->scale() ?: screenScale;
      return {image->width() / scale, image->height() / scale};
    }
    return {0, 0};
  };

  // We want to always have layout enabled for the main components.
  // This would not affect any of the instances.
  ParentToChildLayerConfigurationState emptyParentState{
      .layoutEnabled = config.containerHasLayout,
  };
  for (const auto& hierarchy : cachedRenderState.rootHierarchy.sublayers) {
    runFinalizeConfiguration(
        hierarchy,
        emptyParentState,
        false,
        screenScaleChanged,
        imageSizeGetter,
        cachedRenderState,
        false, // isFirstChild does not matter from root
        currentFrame);
  }

  if (needsRebuild) {
    attachYogaNodes(
        cachedRenderState.yogaRoot, cachedRenderState, currentFrame);
  }

  // Calculate layout and apply the values. We always do this because the
  // containerSize may have changed. Yoga has internal caching that should help.
  const FloatVec2& containerSize = config.containerSize;
  YGNodeCalculateLayout(
      cachedRenderState.yogaRoot,
      containerSize.x,
      containerSize.y,
      YGDirectionLTR);
  // Apply our layout to our render layers
  for (const auto& hierarchy : cachedRenderState.rootHierarchy.sublayers) {
    copyLayoutFromYoga(
        hierarchy, cachedRenderState, currentFrame, containerSize);
  }

  if (needsRebuild) {
    updateRenderRootSubHierachy(
        cachedRenderState, allArtboardIDs, currentFrame);
  }

  // Track which layers were updated this frame. We do this here instead of as
  // they are updated since they are updated in many places and we don't want to
  // miss any cases.
  for (auto& layerConfiguratorIt : cachedRenderState.configurators) {
    if (layerConfiguratorIt.second.renderLayer.lastDirtiedEngineFrame ==
        currentFrame) {
      layersWithUpdatedInfo_.emplace(layerConfiguratorIt.first);
    }
  }
}

void RenderStateBuilder::updateRenderRootSubHierachy(
    renderer::CachedRenderStateSubHierarchy& cachedRenderState,
    const folly::F14FastSet<PatchID>& artboardIDs,
    const FrameNumber currentFrame) {
  if (artboardIDs.empty()) {
    // This is special behavior we do only in Canvas. If there are no artboard
    // IDs then we know there is nothing to do here
    return;
  }
  // Any child of the root which is *not* an artboard will show up in all
  // artboards below it. This is so a navigation bar or tab bar can be rendered
  // in all artboards. This only changes how Canvas is rendered
  std::vector<RenderLayerHierarchy> topLevelHierarchyLayersForArtboards;

  const auto& subHierarchyRenderRootPathsByRootSublayerPath =
      cachedRenderState.subHierarchyRenderRootPathsByRootSublayerPath;
  const auto& subHierarchiesByRenderRootPath =
      cachedRenderState.subHierarchiesByRenderRootPath;
  const auto& rootSubHierarchy = cachedRenderState.rootHierarchy.sublayers;

  for (auto it = rootSubHierarchy.rbegin(); it != rootSubHierarchy.rend();
       ++it) {
    const RenderLayerHierarchy& renderLayerHierarchy = *it;
    const PatchIndexPath& layerPath = renderLayerHierarchy.layerPath;

    const bool isArtboard = artboardIDs.contains(layerPath.lastPatchID());

    const auto rootSublayerIdAndRenderRootPaths =
        subHierarchyRenderRootPathsByRootSublayerPath.find(layerPath);

    // For each root sub layer, get their render root id of all the
    // sub-hierarchies (which are artboards for Canvas)
    if (rootSublayerIdAndRenderRootPaths !=
        subHierarchyRenderRootPathsByRootSublayerPath.end()) {
      for (const auto& renderRootPath :
           rootSublayerIdAndRenderRootPaths->second) {
        // For each sub-hierarchy found (artboard for canvas), we want to add
        // all previous top-level layers inside this artboard, so that things
        // like navbars show in the artboard in Canvas.
        const auto renderRootIdAndSubHierarchy =
            subHierarchiesByRenderRootPath.find(renderRootPath);
        if (renderRootIdAndSubHierarchy !=
            subHierarchiesByRenderRootPath.end()) {
          RenderLayerHierarchy artboardHierarchy =
              renderRootIdAndSubHierarchy->second;
          artboardHierarchy.sublayers.insert(
              artboardHierarchy.sublayers.begin(),
              topLevelHierarchyLayersForArtboards.begin(),
              topLevelHierarchyLayersForArtboards.end());
          artboardHierarchy.recursiveChildAddedOrDeletedFrame = currentFrame;
          cachedRenderState.subHierarchiesByRenderRootPath[renderRootPath] =
              std::move(artboardHierarchy);
        }
      }
    }

    if (!isArtboard) {
      topLevelHierarchyLayersForArtboards.insert(
          topLevelHierarchyLayersForArtboards.begin(), renderLayerHierarchy);
    }
  }
}

void RenderStateBuilder::computeRenderState(
    const EvalContainerInstance* const containerInstance,
    EvalLayerRootInstance* const evalLayerRootInstance,
    const std::shared_ptr<const ResourceManager>& resourceManager,
    const RenderStateBuilderConfig& config,
    const ILayerIsInteractiveProvider* const layerIsInteractiveProvider,
    const ILayerIsHoverableProvider* const layerIsHoverableProvider,
    const folly::F14FastSet<PatchID>& artboardIDs,
    const bool forceUpdate,
    const FrameNumber currentFrame) {
  static folly::F14FastSet<PatchID> emptyForceEnabledArtboardIDs = {};

  const std::shared_ptr<ModelLayer>& rootLayerHierarchy =
      containerInstance->mainExecPatch()->layerHierarchy;
  if (!rootLayerHierarchy) {
    return;
  }

  // Pass down artboards to force enable if we want them to be enabled, with
  // the layers the evaluator force enables.
  const auto& forceEnabledArtboards = config.shouldRenderDisabledArtboards
      ? artboardIDs
      : emptyForceEnabledArtboardIDs;
  const bool forceEnablesLayers =
      config.forceEnabledLayerIDs && !config.forceEnabledLayerIDs->empty();
  folly::F14FastSet<PatchID> forceEnabledArtboardsAndLayers;
  if (forceEnablesLayers) {
    forceEnabledArtboardsAndLayers = forceEnabledArtboards;
    forceEnabledArtboardsAndLayers.insert(
        config.forceEnabledLayerIDs->begin(),
        config.forceEnabledLayerIDs->end());
  }
  const auto& forceEnabledArtboardIDs = forceEnablesLayers
      ? forceEnabledArtboardsAndLayers
      : forceEnabledArtboards;

  DSetLayerPropertyIfChanged(
      rootLayer_, size, config.containerSize, currentFrame);

  updateHierarchy(
      containerInstance,
      evalLayerRootInstance,
      resourceManager,
      config,
      layerIsInteractiveProvider,
      layerIsHoverableProvider,
      cachedRenderState_,
      *rootLayerHierarchy,
      forceUpdate,
      currentFrame,
      artboardIDs,
      forceEnabledArtboardIDs);

  // Perform occlusion culling if enabled for this evaluator.
  // Canvas rendering (isPrimaryEvaluator=false) typically disables this to keep
  // layers selectable. Viewer rendering (isPrimaryEvaluator=true) enables it
  // for performance optimization.
  if (config.enableOcclusionCulling) {
    renderer::OcclusionTracker tracker;
    for (auto it = cachedRenderState_.rootHierarchy.sublayers.rbegin();
         it != cachedRenderState_.rootHierarchy.sublayers.rend();
         ++it) {
      performOcclusionCullingRecursive(
          cachedRenderState_, *it, tracker, 0.0, 0.0, currentFrame);
    }
  }

  // Sync interactive layers if they changed on this frame.
  if (layerIsInteractiveProvider->interactiveLayersChanged(currentFrame)) {
    for (auto& configuratorPair : cachedRenderState_.configurators) {
      setLayerIsInteractive(
          configuratorPair.second.renderLayer,
          layerIsInteractiveProvider,
          currentFrame);
    }
  }

  // Sync hoverable layers if they changed on this frame.
  if (layerIsHoverableProvider->hoverableLayersChanged(currentFrame)) {
    for (auto& configuratorPair : cachedRenderState_.configurators) {
      setLayerIsHoverable(
          configuratorPair.second.renderLayer,
          layerIsHoverableProvider,
          currentFrame);
    }
  }
}

const RenderLayerHierarchy& RenderStateBuilder::rootHierarchy(void) const {
  return cachedRenderState_.rootHierarchy;
}

const RenderLayer& RenderStateBuilder::getLayerMustCheckIfValid(
    const PatchIndexPath& path) const {
  if (rootLayer_.layerPath == path) {
    return rootLayer_;
  }
  return cachedRenderState_.getLayerMustCheckIfValid(path);
}

size_t RenderStateBuilder::totalLayerCount(void) const {
  // There is a configurator for each layer and then plus one for the root;
  return cachedRenderState_.configurators.size() + 1;
}

LoopCount RenderStateBuilder::layerLoopCount(
    const PatchIndexPath& path,
    const LoopCount defaultLoopCount) const {
  // If the path refers to a specific loop index, it does not want the full loop
  // count and should just always see it as having a loop count of one.
  if (path.lastLoopIndex() != LoopIndexAny) {
    return 1;
  }

  const auto containerPath = path.parent();
  if (!containerPath.has_value()) { // If no parent, then cannot have loop count
    return defaultLoopCount;
  }

  return folly::get_default(
      cachedRenderState_.loopCounts_,
      *containerPath,
      path.lastPatchID(),
      defaultLoopCount);
}

const folly::F14FastMap<ID, LoopCount>&
RenderStateBuilder::layerLoopCountsForContainer(
    const PatchIndexPath& containerPath) const {
  static folly::F14FastMap<ID, LoopCount> emptyLoopCount = {};
  return folly::get_ref_default(
      cachedRenderState_.loopCounts_, containerPath, emptyLoopCount);
}

RenderState RenderStateBuilder::getSparseRenderState(
    const FrameNumber includeChangesAfterFrame) const {
  auto partial = RenderState(includeChangesAfterFrame);

  partial.setRootHierarchy(
      cachedRenderState_.rootHierarchy.getSparseCopy(includeChangesAfterFrame));

  for (const auto& renderRootSubHierarchyPair :
       cachedRenderState_.subHierarchiesByRenderRootPath) {
    partial.setHierarchyForRenderRootID(
        // These are accessed in Studio using the legacy identifier in Canvas,
        // so key it by that.
        renderRootSubHierarchyPair.first.legacyPatchID(),
        renderRootSubHierarchyPair.second.getSparseCopy(
            includeChangesAfterFrame));
  }

  if (rootLayer_.lastDirtiedEngineFrame > includeChangesAfterFrame) {
    partial.addLayer(rootLayer_);
  }
  for (const auto& configuratorPair : cachedRenderState_.configurators) {
    const auto& renderLayer = configuratorPair.second.renderLayer;
    if (renderLayer.lastDirtiedEngineFrame > includeChangesAfterFrame) {
      partial.addLayer(renderLayer);
    }
  }

  return partial;
}

const folly::F14FastSet<PatchIndexPath>&
RenderStateBuilder::layersWithUpdatedLoopCount(void) const {
  return layersWithUpdatedLoopCount_;
}

const folly::F14FastSet<PatchIndexPath>&
RenderStateBuilder::layersWithUpdatedInfo(void) const {
  return layersWithUpdatedInfo_;
}

const bool RenderStateBuilder::layerHierarchyChangedOnFrame(
    const FrameNumber frame) const {
  return layerHierarchyChangedOnFrame_ == frame;
}

void RenderStateBuilder::performOcclusionCullingRecursive(
    renderer::CachedRenderStateSubHierarchy& cachedRenderState,
    const RenderLayerHierarchy& hierarchy,
    renderer::OcclusionTracker& tracker,
    Float offsetX,
    Float offsetY,
    const FrameNumber currentFrame) {
  for (auto it = hierarchy.sublayers.rbegin(); it != hierarchy.sublayers.rend();
       ++it) {
    const auto& sublayer = *it;
    auto configuratorIt =
        cachedRenderState.configurators.find(sublayer.layerPath);
    if (configuratorIt != cachedRenderState.configurators.end()) {
      RenderLayer& layer = configuratorIt->second.renderLayer;
      if (layer.enable) {
        const Float absX = layer.position.x + offsetX;
        const Float absY = layer.position.y + offsetY;
        const renderer::BoundsRect absoluteBounds{
            absX, absY, absX + layer.size.x, absY + layer.size.y};

        const bool isOccluded =
            layer.masksToBounds && tracker.isFullyOccluded(absoluteBounds);

        if (isOccluded) {
          if (!layer.isOcclusionCulled) {
            layer.isOcclusionCulled = true;
            layer.lastDirtiedEngineFrame = currentFrame;
          }
        } else {
          if (layer.isOcclusionCulled) {
            layer.isOcclusionCulled = false;
            layer.lastDirtiedEngineFrame = currentFrame;
          }

          performOcclusionCullingRecursive(
              cachedRenderState, sublayer, tracker, absX, absY, currentFrame);

          if (layer.masksToBounds && layer.canOccludeLayersBehind()) {
            if (layer.hasCornerRadius()) {
              // Use inscribed bounds for rounded corners to account for
              // corner cutouts that reveal content behind
              auto inscribed = renderer::getInscribedBounds(
                  absoluteBounds,
                  layer.cornerRadius.x, // topLeft
                  layer.cornerRadius.y, // topRight
                  layer.cornerRadius.z, // bottomLeft
                  layer.cornerRadius.w); // bottomRight
              tracker.addOpaqueRegion(inscribed);
            } else {
              tracker.addOpaqueRegion(absoluteBounds);
            }
          }
        }
      }
    }
  }
}

#pragma mark - ITestRenderStateBuilder

const std::list<renderer::IntermediateLayer>&
RenderStateBuilder::test_intermediateLayers(void) const {
  return cachedRenderState_.intermediateLayers;
}

bool RenderStateBuilder::test_intermediateLayersChanged(void) const {
  return intermediateLayersChanged_;
}
} // namespace diamond::engine
