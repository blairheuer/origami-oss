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

#include "EvalLayerEnumerator.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <folly/container/F14Set.h>
#include "../renderer/IntermediateLayer.h"
#include "../renderer/IntermediateLayerLoopContext.h"
#include "../renderer/IntermediateLayerSlice.h"
#include "EvalContainerInstance.h"
#include "EvalLayerBuiltinInstance.h"
#include "EvalLayerComponentInstance.h"
#include "EvalLayerComponentSublayerPlaceholder.h"
#include "EvalLayerComponentVirtualSublayer.h"
#include "EvalLayerPatchInstance.h"
#include "EvalLayerRootInstance.h"
#include "EvalPatchInstance.h"

namespace diamond::engine::EvalLayerEnumerator {
using renderer::IntermediateLayer;
using renderer::IntermediateLayerLoopContext;
using renderer::IntermediateLayerSlice;

/// Returns the number of iterations to perform for the instance.
inline static LoopCount _iterations(
    const IntermediateLayerLoopContext& parentLoopContext,
    const LoopCount instanceLoopCount) {
  // If the outside is not already looped, then we can loop based on instance.
  // Otherwise, we must default to not looped as we will be looped by the
  // parent.
  return parentLoopContext.count == 1 ? instanceLoopCount : 1;
}

struct BuildResult {
  /// Whether any child layer exists for the build operation.
  bool childLayerExists = false;
  /// Whether any layer has been added/removed/updated recursively.
  bool recursiveLayerChange = false;
};

/// Builds out the a layers and any other layers recursively, such as sublayers
/// and masked layers. Note: For easier profiling, avoid adding an intermediate
/// helper function for handling multiple layers and prefer to have this call
/// itself, so recursion can be flattened and actual costs identified.
static BuildResult buildLayer(
    EvalLayerPatchInstance* const layer,
    IntermediateLayerSlice& slice,
    const IntermediateLayerLoopContext& containerLoopContext,
    const PatchIndexPath& containerPath,
    const bool containerIsLooped,
    const IntermediateLayerLoopContext&
        containerLoopContextForSublayerPlaceholder,
    const PatchIndexPath& containerPathForSublayerPlaceholder,
    const bool containerIsLoopedForSublayerPlaceholder,
    const folly::F14FastSet<PatchID>& forceEnableArtboardIDs,
    const bool forceEnableSublayerPlaceholderForArtboard,
    const bool forceEnableLayer,
    const bool forceUpdate,
    const bool parentZIndexForChildrenHasChanged,
    const FrameNumber currentFrame,
    const std::optional<PatchIndexPath> renamedPatchIndexPath = std::nullopt) {
  BuildResult result = {};

  // Handle differently based on the type of layer.
  if (auto* const builtinLayer = layer->asBuiltinInstance()) {
    const PatchID builtinID = layer->identifier();

    // Check if we actually have to process this builtin at all.
    if (!forceUpdate &&
        !builtinLayer
             ->recursivelyHasChangeThatWouldAffectIntermediateLayerHierarchy(
                 currentFrame)) {
      slice.skipLayerForBuiltin(
          containerPath,
          builtinID,
          parentZIndexForChildrenHasChanged,
          currentFrame);
      return result;
    }

    auto* const builtinInstance = builtinLayer->builtinInstance();

    // NOTE: ModelLayerEnumerator excludes the Sublayer Placeholder inside
    // looped components for additional loops, so we have to do Virtual Sublayer
    // checks here instead of in the Virtual Sublayer branch below for
    // consistency. We should be able to still render this and just not render
    // the Virtual Sublayers once we are not going for 1:1 consistency.

    // Determine if this is a sublayer container and determine state based on if
    // it is.
    const bool isSublayerContainer =
        builtinInstance->builtin() == Builtin::SUBLAYER_CONTAINER;

    // If this is a sublayer and the container context has more than one count,
    // then this will be treated differently below.
    const bool isSublayerContainerInLoopedContainer =
        isSublayerContainer && containerIsLooped;

    // Determine the number of iterations and loop count.
    const LoopCount iterations =
        _iterations(containerLoopContext, builtinLayer->loopCount());

    // Enumerate each loop index and build up the layer hierarchy
    for (LoopIndex iteration = 0; iteration < iterations; ++iteration) {
      // Note: loopContext.index actually iterates backwards down to 0. See
      // comment in IntermediateLayerLoopContext.
      auto loopContext = IntermediateLayerLoopContext(
          iteration, iterations, containerLoopContext);

      // Instead of rebuilding the IntermediateLayer hierarchy from scratch
      // every frame, we try to update an existing hierarchy. The "slice" points
      // at the list we are updating. It should always be one of three cases:
      // 1. The iterator is pointing at an existing, matching IntermediateLayer.
      // This is great, just move forward.
      // 2. The iterator is pointing at an existing IntermediateLayer which
      // existed last frame but should no longer exist. We remove it.
      // 3. The iterator is pointing at the next layer (or the end of the list).
      // We need to insert a new IntermediateLayer into this spot. The iterator
      // should never, for example, be pointing at an IntermediateLayer which is
      // *before* the current layer. It should only ever point at a matching
      // layer or something further down.
      const bool layerAlreadyExists =
          slice.nextLayerMatches(containerPath, builtinID, loopContext.index);

      // We skip disabled layers, unless force enabled: a sublayer container
      // for an artboard, or a layer laid out to be measured.
      if (!builtinLayer->isEnabled(loopContext.index) && !forceEnableLayer &&
          !forceEnableArtboardIDs.contains(builtinID) &&
          !(isSublayerContainer && forceEnableSublayerPlaceholderForArtboard)) {
        if (layerAlreadyExists) {
          // This layer existed last frame, but on this frame it should no
          // longer exist. Remove it.
          slice.iterator = slice.list.erase(slice.iterator);
          result.recursiveLayerChange = true;
        }
        continue;
      }

      // We have to force update recursively if this layer did not already
      // exist. Otherwise, sublayers will be skipped if they have not been
      // updated on this frame or later, so they will not be included if they
      // have not changed and we will have missing layer, but should now be
      // included as part of this hierarchy.
      const bool builtinForceUpdate = forceUpdate || !layerAlreadyExists;

      // If the sublayer container itself is looped, we can only loop it
      // directly if the container itself is not looped, as it would cause
      // duplicate layers. So skip any additional loops on this if the container
      // is looped and this is a non-zero loop of a sublayer container.
      if (isSublayerContainerInLoopedContainer && loopContext.index > 0) {
        continue;
      }

      // Note that we have a layer.
      result.childLayerExists = true;

      // Create and insert the IntermediateLayer if it does not already exist.
      if (!layerAlreadyExists) {
        // Put the layer into the result.
        slice.iterator = slice.list.emplace(
            slice.iterator,
            builtinLayer->builtinInstance(),
            // This is the original PatchIndexPath regardless of how this is
            // used in the layer hierarchy.
            containerPath.child(builtinID, loopContext.index),
            // If a renamedPatchIndexPath has been passed in, then it is the
            // path for the component that we should be masquerading as, so
            // provide to the IntermediateLayer to use if present. Note that if
            // we have this and the conatiner is not looped, but we ARE looped,
            // then we must override the loop index with our loop index so that
            // the component will be looped.
            ((renamedPatchIndexPath.has_value() && !containerIsLooped &&
              iterations > 1)
                 ? renamedPatchIndexPath->withLastLoopIndex(loopContext.index)
                 : renamedPatchIndexPath),
            currentFrame);
        result.recursiveLayerChange = true;
      }

      // Grab a reference to the layer that we just inserted (or already
      // existed)
      IntermediateLayer& intermediate = *slice.iterator;

      // Advance the iterator to point past this IntermediateLayer
      std::advance(slice.iterator, 1);

      // Track whether our child z-indices have changed because this can affect
      // sublayers AND it can affect the layers masked to our sublayers. We will
      // pass this down to sublayers as parentZIndexForChildrenHasChanged so we
      // can be sure to mark those layers as needing and update if they have
      // masked layers.
      const bool zIndexForChildrenHasChanged =
          layer->zIndexForChildrenHasChanged(currentFrame);

      // We will determine if the layer has a change recursively, by recursively
      // updating this bool with the result from children, but by default this
      // is false, but will be true if the z-indices for children have changed
      // (and thus we need to redo our children).
      bool recursiveLayerChange = zIndexForChildrenHasChanged;

      // Mark on the intermediate layer whether it should reverse sublayer
      // z-index. Note that we do not reverse the children HERE because we want
      // them in the same order for layout, but will use this flag to reverse
      // the order when sending to the render state.
      intermediate.setReverseSublayerZIndex(
          layer->shouldReverseZIndex(loopContext.index));

      // Set the z-index on the sublayer.
      intermediate.setZIndex(layer->zIndex(loopContext.index));

      // Next, recurse on sublayers.
      const auto& sublayers = builtinLayer->sublayers();
      if (!sublayers.empty()) {
        // If this is the sublayer placeholder, then use the information passed
        // down for it. Otherwise, use the current information.

        // The loop context is a bit unique in that we only want to use the
        // information passed down for it if this is a sublayer container in a
        // looped container. Otherwise, we want to use the current information
        // as that the sublayer container (or any layer) can be looped by the
        // parent.
        const auto& recursiveContainerLoopContext =
            isSublayerContainerInLoopedContainer
            ? containerLoopContextForSublayerPlaceholder
            : loopContext;

        const auto& recursiveContainerPath = isSublayerContainer
            ? containerPathForSublayerPlaceholder
            : containerPath;

        const auto recursiveContainerIsLooped = isSublayerContainer
            ? containerIsLoopedForSublayerPlaceholder
            : containerIsLooped;

        // Keep passing along information for sublayer placeholder if this is
        // not the sublayer placeholder. Otherwise, send down empty values as
        // you cannot have a sublayer placeholder within another one.
        const auto& recursiveContainerLoopContextForSublayerPlaceholder =
            isSublayerContainer
            ? renderer::defaultIntermediateLayerLoopContext()
            : containerLoopContextForSublayerPlaceholder;

        const auto& recursiveContainerPathForSublayerPlaceholder =
            isSublayerContainer ? emptyPatchIndexPath()
                                : containerPathForSublayerPlaceholder;

        const auto recursiveContainerIsLoopedForSublayerPlaceholder =
            isSublayerContainer ? false
                                : containerIsLoopedForSublayerPlaceholder;

        auto sublayerSlice = IntermediateLayerSlice(intermediate.sublayers);
        for (auto* const sublayer : sublayers) {
          const auto sublayerBuildResult = buildLayer(
              sublayer,
              sublayerSlice,
              recursiveContainerLoopContext,
              recursiveContainerPath,
              recursiveContainerIsLooped,
              recursiveContainerLoopContextForSublayerPlaceholder,
              recursiveContainerPathForSublayerPlaceholder,
              recursiveContainerIsLoopedForSublayerPlaceholder,
              forceEnableArtboardIDs,
              forceEnableSublayerPlaceholderForArtboard,
              false, // Do not force enable layer
              builtinForceUpdate,
              zIndexForChildrenHasChanged,
              currentFrame);
          if (sublayerBuildResult.recursiveLayerChange) {
            recursiveLayerChange = true;
          }
        }
        sublayerSlice.assertThatIteratorIsAtEnd();
      }

      // Finally, recurse on masked layers
      // We don't do this for the root layer of a component, which handles masks
      // differently
      if (!renamedPatchIndexPath.has_value()) {
        auto maskedLayerSlice =
            IntermediateLayerSlice(intermediate.maskedLayers);
        const auto& maskedLayers = builtinLayer->maskedLayers();
        // If parentZIndexForChildrenHasChanged and we have masked layers, then
        // we need to be marked as changed so that our masked layers will have
        // their z-index order updated.
        if (parentZIndexForChildrenHasChanged && !maskedLayers.empty()) {
          recursiveLayerChange = true;
        }
        for (auto* const maskedLayer : maskedLayers) {
          const auto maskedLayerBuildResult = buildLayer(
              maskedLayer,
              maskedLayerSlice,
              loopContext, // Use for layer to which we are masked
              containerPath,
              containerIsLooped,
              containerLoopContextForSublayerPlaceholder,
              containerPathForSublayerPlaceholder,
              containerIsLoopedForSublayerPlaceholder,
              forceEnableArtboardIDs,
              forceEnableSublayerPlaceholderForArtboard,
              false, // Do not force enable layer
              builtinForceUpdate,
              false, // Do not pass zIndexForChildrenHasChanged to masks
              currentFrame);
          if (maskedLayerBuildResult.recursiveLayerChange) {
            recursiveLayerChange = true;
          }
        }
        maskedLayerSlice.assertThatIteratorIsAtEnd();
      }

      if (recursiveLayerChange) {
        result.recursiveLayerChange = true;
        intermediate.setRecursiveChildAddedOrDeleted(currentFrame);
      }
    }

    // If the loop count decreased from the last frame, then we need to remove
    // any leftover layers from that old larger loop count.
    if (slice.removeExcessLayerLoopsForBuiltin(containerPath, builtinID)) {
      result.recursiveLayerChange = true;
    }
  } else if (auto* const componentLayer = layer->asComponentInstance()) {
    const PatchID componentID = layer->identifier();

    // Check if we actually have to process this component at all.
    if (!forceUpdate &&
        !componentLayer
             ->recursivelyHasChangeThatWouldAffectIntermediateLayerHierarchy(
                 currentFrame)) {
      slice.skipLayerForComponent(
          containerPath,
          componentID,
          parentZIndexForChildrenHasChanged,
          currentFrame);
      return result;
    }

    auto* const containerInstance = componentLayer->containerInstance();

    const bool isForceEnabledArtboard =
        forceEnableArtboardIDs.contains(componentID);

    // Determine the number of iterations and loop count.
    const LoopCount iterations =
        _iterations(containerLoopContext, componentLayer->loopCount());

    // Whether this component can use new looping behavior.
    const bool componentUsesInputLoopBehaviors =
        containerInstance->usesInputLoopBehaviors();

    // If a component DIRECTLY has changes that affect the hierarchy, then we
    // need to make sure to update everything DOWNWARDS from here by forcing an
    // update. This may just affect one loop of the component, so we could be
    // smarter, but this is safer/simpler for now.
    const bool componentForceUpdate = forceUpdate ||
        componentLayer
            ->directlyHasChangeThatWouldAffectIntermediateLayerHierarchy(
                currentFrame);

    // We can pass down different loop contexts based on things other than
    // whether the component is looped, so we will separately pass this down
    // into the container so we can know if we are inside a looped component.
    const bool componentIsLooped = iterations > 1;

    // Enumerate each loop index and build up the layer hierarchy
    for (LoopIndex iteration = 0; iteration < iterations; ++iteration) {
      // Note: loopContext.index actually iterates backwards down to 0. See
      // comment in IntermediateLayerLoopContext.
      const auto loopContext = IntermediateLayerLoopContext(
          iteration, iterations, containerLoopContext);

      // First, make sure there aren't any earlier looped instances that are
      // still here but should be removed. We iterate in loop indices going from
      // high to low, so if we are on index 4 we need to remove anything > 4
      // that wasn't specifically enabled this frame. Note that here we check
      // the layerPath, which comes from this component instance, and not the
      // originalLayerPath, which comes from the first-enabled-sublayer.
      while (slice.iterator != slice.list.end() &&
             slice.iterator->layerPath().matchesParentAndPatchID(
                 containerPath, componentID) &&
             slice.iterator->layerPath().lastLoopIndex() > loopContext.index) {
        slice.iterator = slice.list.erase(slice.iterator);
        result.recursiveLayerChange = true;
      }

      // We skip disabled layers, unless a force enabled artboard.
      if (!componentLayer->isEnabled(loopContext.index) && !forceEnableLayer &&
          !isForceEnabledArtboard) {
        continue;
      }

      // Grab the container for the loop index. If the component uses loop
      // behavior, then it will have containers for each loop index, otherwise,
      // it will just have one.
      const LoopIndex containerLoopIndex =
          componentUsesInputLoopBehaviors ? loopContext.index : 0;

      // Note that this container could be looped by the parent layer, so the
      // container itself could not have a loop count, so we actually need to do
      // our standard loop modulo with the container's loop count to make sure
      // that this maps to a loop index of the container.
      const LoopCount containerLoopCount = componentLayer->containerLoopCount();
      const auto* componentContainer = componentLayer->containerForLoopIndex(
          containerLoopIndex % containerLoopCount);
      if (componentContainer == nullptr) {
        DEReportMustFix(
            "Unable to find container for component at loopIndex %zu. Skipping.",
            containerLoopIndex);
        continue;
      }

      // If this component is loopable, then we do not want to pass down the
      // loopContext to sublayers, but rather have it render as if it was just
      // one instance internally. Otherwise, pass in our current loopContext for
      // existing behavior.
      const auto sublayerLoopContext = componentUsesInputLoopBehaviors
          ? IntermediateLayerLoopContext(0, 1)
          : loopContext;

      // The component itself may not be looped, but may be looped by the layer
      // hierarchy, so we have to create a path for the container and pass that
      // in instead of asking for it off of whatever container we have
      // recursively.
      const auto componentContainerPath =
          containerPath.child(componentID, loopContext.index);

      // We will determine if the component has a change recursively, by
      // recursively updating this bool with the result from the first enabled
      // child and masked layers.
      bool recursiveLayerChange = false;

      // Rather than just putting this layer into the slice, we go through and
      // find the first enabled sublayer and let it be the next thing in the
      // layer hierarchy. It is like that child replaces the component itself.
      // It even gets the ID of the component.
      for (auto* const containerSublayer : componentContainer->sublayers()) {
        const auto recursiveResult = buildLayer(
            containerSublayer,
            slice,
            sublayerLoopContext,
            componentContainerPath,
            // NOTE: Pass whether the component is looped here instead of
            // containerIsLooped.
            componentIsLooped,
            // NOTE: Pass in the loop context for the sublayer placeholder.
            loopContext,
            // NOTE: Pass in the container path for the sublayer placeholder.
            containerPath,
            // NOTE: Pass in container is looped for the sublayer placeholder.
            containerIsLooped,
            forceEnableArtboardIDs,
            isForceEnabledArtboard, // Force enable sublayer placeholder, if
                                    // artboard
            isForceEnabledArtboard, // Force enable first sublayer, if artboard
            componentForceUpdate,
            false, // Do not pass zIndexForChildrenHasChanged to component
                   // sublayer
            currentFrame,
            // NOTE: Pass in path to this component to use inside for first
            // enabled child.
            componentContainerPath);
        if (recursiveResult.recursiveLayerChange) {
          recursiveLayerChange = true;
        }
        if (recursiveResult.childLayerExists) {
          // If we get here it means we will render this component using this
          // first-enabled-sublayer that we found. We break out of the loop
          // soon.
          auto previouslyInsertedLayerIterator = std::next(slice.iterator, -1);
          IntermediateLayer& firstEnabledSublayer =
              *previouslyInsertedLayerIterator;
          // Now that we know the component will be rendered we will also
          // configure the layers that are being masked by the component. They
          // go into our first-enabled-sublayer's list of masked layers.
          auto maskedLayerSlice =
              IntermediateLayerSlice(firstEnabledSublayer.maskedLayers);
          const auto& maskedLayers = componentLayer->maskedLayers();
          // If parentZIndexForChildrenHasChanged and we have masked layers,
          // then we need to be marked as changed so that our masked layers will
          // have their z-index order updated.
          if (parentZIndexForChildrenHasChanged && !maskedLayers.empty()) {
            recursiveLayerChange = true;
          }
          for (auto* const maskedLayer : maskedLayers) {
            const auto maskedLayerBuildResult = buildLayer(
                maskedLayer,
                maskedLayerSlice,
                containerLoopContext,
                containerPath,
                containerIsLooped,
                containerLoopContextForSublayerPlaceholder,
                containerPathForSublayerPlaceholder,
                containerIsLoopedForSublayerPlaceholder,
                forceEnableArtboardIDs,
                forceEnableSublayerPlaceholderForArtboard,
                false, // Do not force enable layer
                forceUpdate,
                false, // Do not pass zIndexForChildrenHasChanged to masks
                currentFrame);
            if (maskedLayerBuildResult.recursiveLayerChange) {
              recursiveLayerChange = true;
            }
          }
          maskedLayerSlice.assertThatIteratorIsAtEnd();
          if (recursiveLayerChange) {
            firstEnabledSublayer.setRecursiveChildAddedOrDeleted(currentFrame);
          }
          break; // We only render the first enabled sublayer of a component.
        }
      }
      if (recursiveLayerChange) {
        result.recursiveLayerChange = true;
      }
    }

    // If the next layer in the slice matches our mainID then it was from the
    // last frame and is no longer enabled/looped that large.
    if (slice.removeExcessLayerLoopsForComponent(containerPath, componentID)) {
      result.recursiveLayerChange = true;
    }
  } else if (
      auto* const virtualSublayer = layer->asComponentVirtualSublayer()) {
    // Handle Virtual Sublayers

    // If a virtual sublayer has changes, then that means that it was added,
    // which can happen when we increase the loop count of a component. The
    // actual layers will not necessarily have had changes at this time, but we
    // have to update them completely in this path of the hierarchy, so override
    // the forceUpdate flag when the virtual sublayer has changes to ensure we
    // update all layers.
    const bool virtualSublayerForceUpdate = forceUpdate ||
        virtualSublayer
            ->recursivelyHasChangeThatWouldAffectIntermediateLayerHierarchy(
                currentFrame);

    auto* const placeholder = virtualSublayer->placeholder();
    for (auto* const sublayer : placeholder->sublayers()) {
      const auto sublayerBuildResult = buildLayer(
          sublayer,
          slice,
          containerLoopContext,
          containerPath,
          containerIsLooped,
          containerLoopContextForSublayerPlaceholder,
          containerPathForSublayerPlaceholder,
          containerIsLoopedForSublayerPlaceholder,
          forceEnableArtboardIDs,
          false, // Do not propagate this to another sublayer placeholder
          false, // Do not force enable layer
          virtualSublayerForceUpdate,
          false, // Do not pass zIndexForChildrenHasChanged to virtual sublayers
          currentFrame);
      if (sublayerBuildResult.childLayerExists) {
        result.childLayerExists = true;
      }
      if (sublayerBuildResult.recursiveLayerChange) {
        result.recursiveLayerChange = true;
      }
    }
    slice.assertThatIteratorIsAtEnd();
  } else {
    DEReportMustFix(
        "Unexpected subclasss of EvalLayerPatchInstance passed to buildLayer().");
  }
  return result;
}

bool updateIntermediateLayers(
    EvalLayerRootInstance* const rootEvalLayer,
    std::list<renderer::IntermediateLayer>& intermediateLayers,
    const folly::F14FastSet<PatchID>& forceEnableArtboardIDs,
    const bool forceUpdate,
    const FrameNumber currentFrame) {
  // Check if we actually have to process the root (and everything!) at all.
  if (!forceUpdate &&
      !rootEvalLayer
           ->recursivelyHasChangeThatWouldAffectIntermediateLayerHierarchy(
               currentFrame)) {
    return false;
  }

  const bool zIndexForChildrenHasChanged =
      diamond::engine::preferences::enableZIndexPort() &&
      rootEvalLayer->zIndexForChildrenHasChanged(currentFrame);

  // We will determine if the layer has a change recursively, by recursively
  // updating this bool with the result from children, but by default this
  // is false, but will be true if the z-indices for children have changed
  // (and thus we need to redo our children), but ignore this on the first frame
  // as it will always be true, but we may not have any children so in that case
  // let the recursive calls set this.
  bool recursiveLayerChanged = zIndexForChildrenHasChanged && currentFrame > 1;

  auto intermediateLayerSlice = IntermediateLayerSlice(intermediateLayers);
  for (auto* const layer : rootEvalLayer->sublayers()) {
    const auto sublayerBuildResult = buildLayer(
        layer,
        intermediateLayerSlice,
        renderer::defaultIntermediateLayerLoopContext(),
        emptyPatchIndexPath(),
        false,
        renderer::defaultIntermediateLayerLoopContext(),
        emptyPatchIndexPath(),
        false,
        forceEnableArtboardIDs,
        false, // Not a sublayer container
        false, // Do not force enable layer
        forceUpdate,
        zIndexForChildrenHasChanged,
        currentFrame);
    if (sublayerBuildResult.recursiveLayerChange) {
      recursiveLayerChanged = true;
    }
  }
  intermediateLayerSlice.assertThatIteratorIsAtEnd();
  return recursiveLayerChanged;
};
} // namespace diamond::engine::EvalLayerEnumerator
