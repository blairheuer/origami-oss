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

#include "ModelLayerEnumerator.h"

#include <algorithm>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/prototypes.h>
#include "../builtins/layers.h"
#include "../evaluation/EvalBuiltinInstance.h"
#include "../evaluation/EvalContainer.h"
#include "../evaluation/EvalContainerInstance.h"
#include "../evaluation/EvalPatchInstance.h"
#include "../execution/ExecBuiltinInstance.h"
#include "../execution/ExecComponent.h"
#include "../execution/ExecPatchContainer.h"
#include "IntermediateLayerLoopContext.h"
#include "IntermediateLayerSlice.h"

/**
 LayerMacro patches can have subpatches: make a component with a splitter inside
 The model layer for LayerMaco patches can have sublayers (very typical
 component).

 There can be a sublayer container (it's a secret patch you can insert in the
 component) in the patch. In the editor the component then gets the ability to
 have sublayers. The sublayers are rendered as children of the sublayer
 container.

 Note that ExecPatch.subpatches contains all layer + patch subpatches.
 Group layers DO NOT have subpatches, but their equivalent model layer has
 sublayers. The ExecPatch just stores the whole thing as a flat list of
 subpatches. The exception being when we hit another component in the layer
 hierarchy. Components/MacroPatches act as a boundary so their subpatches aren't
 in their parent.subpatches list.
 */

using namespace diamond::engine;
using namespace diamond::engine::renderer;

namespace diamond::engine::renderer {
struct BuildRecursiveResult final {
  BuildRecursiveResult() = default;
  // When you call buildRecursive with a single layer, that layer might expand
  // to multiple layers (looped) or 0 layers. This shows how many it expanded
  // to. It is not recursive
  int expandedLayerCount = 0;
  bool recursiveLayerUpdatedOrDestroyed = false;
};

// Holds the context for a container. Note that we pass around one for the
// current container and one for the container to use for the sublayer
// placeholder, if one.
class BuildRecursiveContext final {
 public:
  // Empty context
  BuildRecursiveContext()
      : containerPath_(emptyPatchIndexPath()),
        containerLoopContext_(defaultIntermediateLayerLoopContext()) {}

  // Populated context
  BuildRecursiveContext(
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const PatchIndexPath& containerPath,
      const IntermediateLayerLoopContext& containerLoopContext)
      : containerInstance_(containerInstance),
        container_(container),
        containerPath_(containerPath),
        containerLoopContext_(containerLoopContext) {}

  const EvalContainerInstance* const containerInstance(void) const {
    return containerInstance_;
  }

  const EvalContainer* const container(void) const {
    return container_;
  }

  const PatchIndexPath& containerPath(void) const {
    return containerPath_;
  }

  const IntermediateLayerLoopContext& containerLoopContext(void) const {
    return containerLoopContext_;
  }

 private:
  const EvalContainerInstance* const containerInstance_ = nullptr;
  const EvalContainer* const container_ = nullptr;
  const PatchIndexPath& containerPath_;
  const IntermediateLayerLoopContext& containerLoopContext_;
};
} // namespace diamond::engine::renderer

ModelLayerEnumerator::ModelLayerEnumerator(
    folly::F14FastSet<PatchID> forceEnableArtboardIDs)
    : forceEnabledArtboardIDs_(std::move(forceEnableArtboardIDs)) {}

static const std::vector<ModelLayer>& emptySublayers(void) {
  static std::vector<ModelLayer> emptySublayers = {};
  return emptySublayers;
}

static const BuildRecursiveContext& emptyContainerContext(void) {
  static BuildRecursiveContext emptyContainerContext = BuildRecursiveContext();
  return emptyContainerContext;
}

bool ModelLayerEnumerator::updateIntermediateLayers(
    const ModelLayer& root,
    const EvalContainerInstance* const containerInstance,
    const FrameNumber currentFrame,
    std::list<IntermediateLayer>& layersToUpdate) {
  const auto& rootLoopContext = defaultIntermediateLayerLoopContext();

  // The root cannot be looped, so we always grab the zeroth EvalContainer.
  const auto* container = containerInstance->evalContainer(0);

  const BuildRecursiveContext rootContainerContext = BuildRecursiveContext(
      containerInstance,
      container,
      container->patchIndexPath(),
      rootLoopContext);

  auto itermediateLayerSlice = IntermediateLayerSlice(layersToUpdate);
  bool recursiveLayersChanged = false;
  for (const auto& sublayer : root.sublayers) {
    const auto recursiveResult = buildRecursive(
        sublayer,
        itermediateLayerSlice,
        rootLoopContext,
        rootContainerContext,
        emptyContainerContext(),
        emptySublayers(),
        currentFrame);
    recursiveLayersChanged |= recursiveResult.recursiveLayerUpdatedOrDestroyed;
  }
  itermediateLayerSlice.assertThatIteratorIsAtEnd();
  return recursiveLayersChanged;
}

/// Returns the number of iterations to perform for the instance.
inline static LoopCount _iterations(
    const PatchID mainID,
    const IntermediateLayerLoopContext& parentLoopContext,
    const EvalPatchInstance* const instance) {
  // If the outside is not already looped, then we can loop based on ourselves.
  if (parentLoopContext.count == 1) {
    if (const LoopCount patchLoopCount = instance->loopCount()) {
      return patchLoopCount;
    }
    DEReportMustFix(
        "Unable to find cached loop count for patch: %llu.", mainID);
  }
  // Default to not looped.
  return 1;
}

BuildRecursiveResult ModelLayerEnumerator::buildRecursive(
    const ModelLayer& layer,
    IntermediateLayerSlice& slice,
    const IntermediateLayerLoopContext& parentLoopContext,
    const BuildRecursiveContext& containerContext,
    const BuildRecursiveContext& sublayerPlaceholderContainerContext,
    const std::vector<ModelLayer>& sublayerPlaceholderSublayers,
    const FrameNumber currentFrame,
    const std::optional<PatchIndexPath> renamedPatchIndexPath) {
  const auto* containerInstance = containerContext.containerInstance();
  const auto* container = containerContext.container();
  const auto& containerPath = containerContext.containerPath();

  BuildRecursiveResult result = {};

  const PatchID mainID = layer.identifier;

  // Check whether this is an artboard that should be force enabled.
  const bool forceEnabledArtboard = forceEnabledArtboardIDs_.contains(mainID);

  // Check whether we want to force enable this layer.
  const bool forceEnable =
      forceEnabledArtboard || forceEnabledLayerIDs_.contains(mainID);

  // Handle differently based on the whether a component or a builtin.

  if (auto* builtinInstance = container->builtinInstanceWithID(mainID)) {
    // Determine the number of iterations and loop count.
    const LoopCount iterations =
        _iterations(mainID, parentLoopContext, builtinInstance);

    // Find the enabled port for the builtin. Only needed if we are not already
    // force enabled.
    const EvalPort* const enablePort = forceEnable
        ? nullptr
        : builtinInstance->inputPortWithTag(LayerPorts::Enable);
    const Loop& enableLoop = enablePort ? enablePort->readLoop() : nullLoop();

    // Determine if this is a sublayer container and determine state based on if
    // it is.
    const bool isSublayerContainer =
        builtinInstance->builtin() == Builtin::SUBLAYER_CONTAINER;
    if (isSublayerContainer) {
      const size_t sublayerCount = layer.sublayers.size();
      if (sublayerCount == 0) {
        // No problem with no sublayers
      } else if (sublayerCount > 1) {
        DEReportMustFix(
            "A sublayer container should never have multiple sublayers.");
      } else if (!containerInstance->isVirtualSublayerID(
                     layer.sublayers.at(0).identifier)) {
        // sublayerCount == 1 and it is not a Virtual Sublayer
        DEReportMustFix(
            "A sublayer container should not have its own sublayers other than a virtual sublayer.");
      }
    }

    // If this is a sublayer and the container context has more than one count,
    // then this will be treated differently below.
    const bool isSublayerContainerInLoopedContainer = isSublayerContainer &&
        containerContext.containerLoopContext().count > 1;

    // If this is the sublayer container, then we will use the passed in
    // sublayers for the sublayer container for the sublayers. Otherwise, use
    // our sublayers as usual.
    const auto& sublayers =
        isSublayerContainer ? sublayerPlaceholderSublayers : layer.sublayers;
    // If this is the sublayer container, then do not continue to pass down the
    // passed in sublayers for the sublayer container to the sublayers, instead
    // we want to pass down an empty array of layers. Otherwise, continue to
    // pass along the passed in sublayers for the sublayer container.
    const auto& recursiveSublayerPlaceholderSublayers =
        isSublayerContainer ? emptySublayers() : sublayerPlaceholderSublayers;
    // If this is a sublayer container, then we want to pass the container for
    // the sublayer container so that it will be the container used for the
    // sublayers. This is likely our parent container from which the sublayers
    // for the sublayer container came. Otherwise, use our current container.
    const auto& recursiveContainerContext = isSublayerContainer
        ? sublayerPlaceholderContainerContext
        : containerContext;
    // If this is the sublayer container, then we are passing an empty array of
    // sublayers for the sublayer container to the recursive call and should
    // just pass in nullptr as the container for the sublayer container.
    // Otherwise, continue to pass along the passed in container for the
    // sublayer container.
    const auto& recursiveSublayerContainerContext = isSublayerContainer
        ? emptyContainerContext()
        : sublayerPlaceholderContainerContext;

    // Enumerate each loop index and build up the layer hierarchy
    for (LoopIndex iteration = 0; iteration < iterations; iteration++) {
      // Note: loopContext.index actually iterates backwards down to 0. See
      // comment in IntermediateLayerLoopContext.
      const auto loopContext = IntermediateLayerLoopContext(
          iteration, iterations, parentLoopContext);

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
          slice.nextLayerMatches(containerPath, mainID, loopContext.index);

      // We skip disabled layers.
      const bool enableLayer = forceEnable || !enablePort ||
          valueAtLoopIndex(enableLoop, loopContext.index);
      if (!enableLayer) {
        if (layerAlreadyExists) {
          // This layer existed last frame, but on this frame it should no
          // longer exist. Remove it.
          slice.iterator = slice.list.erase(slice.iterator);
          result.recursiveLayerUpdatedOrDestroyed = true;
        }
        continue;
      }

      // If the sublayer container itself is looped, we can only loop it
      // directly if the container itself is not looped, as it would cause
      // duplicate layers. So skip any additional loops on this if the container
      // is looped and this is a non-zero loop of a sublayer container.
      if (isSublayerContainerInLoopedContainer && loopContext.index > 0) {
        continue;
      }

      result.expandedLayerCount += 1;
      if (!layerAlreadyExists) {
        // Put the layer into the result.
        slice.iterator = slice.list.emplace(
            slice.iterator,
            builtinInstance,
            // This is the original PatchIndexPath regardless of how this is
            // used in the layer hierarchy.
            containerPath.child(mainID, loopContext.index),
            // If a renamedPatchIndexPath has been passed in, then it is the
            // path for the component that we should be masquerading as, so use
            // that. Fallback to our originalLayerPath.
            renamedPatchIndexPath,
            currentFrame);
        result.recursiveLayerUpdatedOrDestroyed = true;
      }

      // Grab a reference to the layer that we just inserted (or already
      // existed)
      IntermediateLayer& intermediate = *slice.iterator;

      // Advance the iterator to point past this IntermediateLayer
      std::advance(slice.iterator, 1);

      bool recursiveChildCreatedOrDestroyed = false;

      // If this is a sublayer container in a looped container, then we want to
      // pass down the container's IntermediateLayerLoopContext instead of the
      // one of this sublayer placeholder itself. This allows the sublayers to
      // be looped by the component like they would be looped by a Group.
      // Otherwise, pass the normal loopContext.
      const auto& recursiveLoopContext = isSublayerContainerInLoopedContainer
          ? containerContext.containerLoopContext()
          : loopContext;

      // Next, recurse on sublayers.
      auto sublayerSlice = IntermediateLayerSlice(intermediate.sublayers);
      for (const ModelLayer& sublayer : sublayers) {
        const auto recursiveResult = buildRecursive(
            sublayer,
            sublayerSlice,
            recursiveLoopContext,
            recursiveContainerContext,
            recursiveSublayerContainerContext,
            recursiveSublayerPlaceholderSublayers,
            currentFrame);
        recursiveChildCreatedOrDestroyed |=
            recursiveResult.recursiveLayerUpdatedOrDestroyed;
      }
      sublayerSlice.assertThatIteratorIsAtEnd();

      // Finally, recurse on masked layers
      // We don't do this for the root layer of a component, which handles masks
      // differently
      if (!renamedPatchIndexPath.has_value()) {
        auto maskedLayerSlice =
            IntermediateLayerSlice(intermediate.maskedLayers);
        for (const ModelLayer& maskLayer : layer.maskedLayers) {
          const auto recursiveResult = buildRecursive(
              maskLayer,
              maskedLayerSlice,
              loopContext,
              // Note: We pass the normal container context to the masked layer
              // since even if this is the sublayer container, the mask will
              // exist within the same container.
              containerContext,
              // Note: We pass the recursive container context to masks, because
              // if this was the sublayer container, then we do not want to
              // continue loooking for one within our masked layers.
              recursiveSublayerContainerContext,
              recursiveSublayerPlaceholderSublayers,
              currentFrame);
          recursiveChildCreatedOrDestroyed |=
              recursiveResult.recursiveLayerUpdatedOrDestroyed;
        }
        maskedLayerSlice.assertThatIteratorIsAtEnd();
      }

      if (recursiveChildCreatedOrDestroyed) {
        result.recursiveLayerUpdatedOrDestroyed = true;
        intermediate.setRecursiveChildAddedOrDeleted(currentFrame);
      }
    }

    // If the loop count decreased from the last frame, then we need to remove
    // any leftover layers from that old larger loop count.
    if (slice.removeExcessLayerLoopsForBuiltin(containerPath, mainID)) {
      result.recursiveLayerUpdatedOrDestroyed = true;
    }
  } else if (
      const auto* componentInstance =
          container->patchContainerInstanceWithID(mainID)) {
    // If this is a force enabled artboard, then add main layer ids from inside
    // the artboard that must also be enabled for it to be enabled.
    if (forceEnabledArtboard) {
      forceEnableLayersForArtboard(componentInstance);
    }

    // Determine the number of iterations and loop count.
    const LoopCount iterations =
        _iterations(mainID, parentLoopContext, componentInstance);

    // Find the enabled port for the component. Only needed if we are not
    // already force enabled.
    const EvalPort* enablePort = forceEnable
        ? nullptr
        : componentInstance->inputPortWithTag(LayerPorts::Enable);
    const Loop& enableLoop = enablePort ? enablePort->readLoop() : nullLoop();

    // Get the sublayers for the component, which will be used to determine the
    // sublayers of this layer, instead of the direct sublayers which will be
    // passed in as sublayers for the sublayer container.
    const std::vector<ModelLayer>& componentSublayers =
        componentInstance->main()->sublayers();

    // Whether this component can use new looping behavior.
    const bool componentUsesInputLoopBehaviors =
        componentInstance->usesInputLoopBehaviors();

    // Enumerate each loop index and build up the layer hierarchy
    for (LoopIndex iteration = 0; iteration < iterations; iteration++) {
      // Note: loopContext.index actually iterates backwards down to 0. See
      // comment in IntermediateLayerLoopContext.
      const auto loopContext = IntermediateLayerLoopContext(
          iteration, iterations, parentLoopContext);

      // First, make sure there aren't any earlier looped instances that are
      // still here but should be removed. We iterate in loop indices going from
      // high to low, so if we are on index 4 we need to remove anything > 4
      // that wasn't specifically enabled this frame. Note that here we check
      // the layerPath, which comes from this component instance, and not the
      // originalLayerPath, which comes from the first-enabled-sublayer.
      while (slice.iterator != slice.list.end() &&
             slice.iterator->layerPath().matchesParentAndPatchID(
                 containerPath, mainID) &&
             slice.iterator->layerPath().lastLoopIndex() > loopContext.index) {
        slice.iterator = slice.list.erase(slice.iterator);
        result.recursiveLayerUpdatedOrDestroyed = true;
      }

      // We skip disabled layers.
      const bool enableLayer = forceEnable || !enablePort ||
          valueAtLoopIndex(enableLoop, loopContext.index);
      if (!enableLayer) {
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
      const LoopCount containerLoopCount =
          componentInstance->existingEvalContainerCount();
      const auto* componentContainer = componentInstance->evalContainer(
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
          containerPath.child(mainID, loopContext.index);

      const BuildRecursiveContext componentContext = BuildRecursiveContext(
          componentInstance,
          componentContainer,
          componentContainerPath,
          // Note: Pass the original loop context here so that the sublayer
          // container can use it to loop the sublayers appropriately.
          loopContext);

      // Rather than just putting this layer into the slice, we go through and
      // find the first enabled sublayer and let it be the next thing in the
      // layer hierarchy. It is like that child replaces the component itself.
      // It even gets the ID of the component.
      for (const ModelLayer& sublayer : componentSublayers) {
        const auto recursiveResult = buildRecursive(
            sublayer,
            slice,
            sublayerLoopContext,
            // NOTE: We pass ourselves as the container to be used for layers
            // inside.
            componentContext,
            // NOTE: We pass our context as as the
            // sublayerPlaceholderContainerContext and our sublayers as the
            // sublayerPlaceholderSublayers.
            containerContext,
            layer.sublayers,
            currentFrame,
            // NOTE: Pass in path to this component to use inside for first
            // enabled child.
            componentContainerPath);
        result.recursiveLayerUpdatedOrDestroyed |=
            recursiveResult.recursiveLayerUpdatedOrDestroyed;
        if (recursiveResult.expandedLayerCount > 0) {
          result.expandedLayerCount +=
              recursiveResult.expandedLayerCount; // We count them as if they
                                                  // were our layers
          // If we get here it means we will render this component using this
          // first-enabled-sublayer that we found. We break out of the loop
          // soon.
          auto previouslyInsertedLayerIterator = std::next(slice.iterator, -1);
          IntermediateLayer& firstEnabledSublayer =
              *previouslyInsertedLayerIterator;
          // Now that we know the component will be rendered we will also
          // configure the layers that are being masked by the component. They
          // go into our first-enabled-sublayer's list of masked layers.
          bool recursiveChildCreatedOrDestroyed = false;
          auto maskedLayerSlice =
              IntermediateLayerSlice(firstEnabledSublayer.maskedLayers);
          for (const ModelLayer& maskLayer : layer.maskedLayers) {
            const auto recursiveMaskResult = buildRecursive(
                maskLayer,
                maskedLayerSlice,
                loopContext,
                containerContext,
                sublayerPlaceholderContainerContext,
                sublayerPlaceholderSublayers,
                currentFrame);
            recursiveChildCreatedOrDestroyed |=
                recursiveMaskResult.recursiveLayerUpdatedOrDestroyed;
          }
          maskedLayerSlice.assertThatIteratorIsAtEnd();

          if (recursiveChildCreatedOrDestroyed) {
            result.recursiveLayerUpdatedOrDestroyed = true;
            firstEnabledSublayer.setRecursiveChildAddedOrDeleted(currentFrame);
          }
          break; // We only render the first enabled sublayer of a component.
        }
      }
    }

    // If the next layer in the slice matches our mainID then it was from the
    // last frame and is no longer enabled/looped that large.
    if (slice.removeExcessLayerLoopsForComponent(containerPath, mainID)) {
      result.recursiveLayerUpdatedOrDestroyed = true;
    }
  } else {
    DEReportMustFix(
        "Unable to find instance for layer with identifier %llu. This is a serious issue!",
        mainID);
  }
  return result;
}

void ModelLayerEnumerator::forceEnableLayersForArtboard(
    const EvalContainerInstance* const componentInstance) {
  const auto& main = componentInstance->main();

  // Make sure that the first sublayer is enabled.
  const auto& firstSublayer = main->sublayers().front();
  forceEnabledLayerIDs_.insert(firstSublayer.identifier);

  // Make sure that the sublayer container is enabled.
  for (const auto& subpatch : main->subpatches()) {
    if (const auto* execBuiltinInstance = subpatch->asBuiltinInstance()) {
      if (execBuiltinInstance->builtin() == Builtin::SUBLAYER_CONTAINER) {
        forceEnabledLayerIDs_.insert(execBuiltinInstance->identifier());
        break;
      }
    }
  }
}
