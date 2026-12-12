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

#include "EvalTreeBuilder.h"

#include <optional>

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier_component_mapping.h>
#include "../execution/ExecBuiltinInstance.h"
#include "../execution/ExecComponent.h"
#include "../execution/ExecComponentInstance.h"
#include "../execution/ExecPatchContainer.h"
#include "../execution/ExecPatchInstance.h"
#include "EvalBuiltinInstance.h"
#include "EvalContainerInstance.h"
#include "EvalLayerBuiltinInstance.h"
#include "EvalLayerRootInstance.h"

namespace diamond::engine::EvalTreeBuilder {
#pragma mark - Instances

void buildEvalContainer(
    EvalContainer* evalContainer,
    const EvalContainerInstance* const evalContainerInstance,
    const std::shared_ptr<const ExecPatchContainer>& execContainer,
    const IStaticValueProvider* const containerStaticValueProvider,
    const IStaticValueProvider* const compositionStaticValueManager,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber) {
  evalContainer->beginUpdatingChildInstances(frameNumber);

  const auto& componentByPrototypeProvider =
      execContainer->componentByPrototypeProvider();

  folly::F14FastSet<PatchID> patchesWithUpdatedEvalPorts;
  // If this is an update, only some patches will need their evalPorts linked up
  // again. We track those here. If this is the first frame, all evalPorts need
  // to be linked up so no need to make this
  auto* patchesThatNeedEvalPortPointers =
      evalContainer->isFirstFrameThatThisHasExisted(frameNumber)
      ? nullptr
      : &patchesWithUpdatedEvalPorts;

  folly::F14FastSet<PatchID> currentSubpatchIDs;
  currentSubpatchIDs.reserve(execContainer->subpatches().size());

  // Process all subpatches from container.
  for (const auto& subpatch : execContainer->subpatches()) {
    // Compute the identifier for the instance.
    const PatchID subpatchMainID = subpatch->identifier();
    currentSubpatchIDs.emplace(subpatchMainID);

    // Handle based on the subpatch instance type.
    if (const auto* execBuiltinInstance = subpatch->asBuiltinInstance()) {
      // Create or update EvalBuiltinInstance for ExecBuiltinInstance.
      const auto* evalBuiltinInstance = evalContainer->builtinInstanceWithID(
          subpatchMainID,
          execBuiltinInstance,
          evalContainerInstance,
          evalContainer,
          containerStaticValueProvider,
          patchesThatNeedEvalPortPointers,
          builtinInstanceLifecycleObserver,
          frameNumber);
      if (!evalBuiltinInstance) {
        DEReportMustFix(
            "Unable to get EvalBuiltinInstance for builtin: %hu. Skipping!",
            execBuiltinInstance->builtin());
      }
    } else if (
        const auto* execComponentInstance = subpatch->asComponentInstance()) {
      // Find the main ExecComponent for the ExecComponentInstance.
      const auto& execComponent = execComponentInstance->mainExecComponent(
          componentByPrototypeProvider.get(),
          compositionComponentByReferenceProvider);
      if (!execComponent) {
        if (preferences::enableComponentReferenceReads2()) {
          DEReportMustFix(
              "Unable to get ExecComponent for component with component reference: %s. Skipping!",
              execComponentInstance->componentReference()
                  .description()
                  .c_str());
        } else {
          DEReportMustFix(
              "Unable to get ExecComponent for component with prototype: %s. Skipping!",
              execComponentInstance->prototype().c_str());
        }
        continue;
      }

      const auto execComponentInstancePtr =
          std::dynamic_pointer_cast<const ExecComponentInstance>(subpatch);

      // Create or update EvalComponentInstance for ExecComponentInstance.
      auto* evalComponentContainerInstance =
          evalContainer->patchContainerInstanceWithID(
              subpatchMainID,
              execComponentInstancePtr,
              execContainer,
              evalContainerInstance,
              compositionStaticValueManager,
              compositionComponentByReferenceProvider,
              patchesThatNeedEvalPortPointers,
              frameNumber);
      if (!evalComponentContainerInstance) {
        if (preferences::enableComponentReferenceReads2()) {
          DEReportMustFix(
              "Unable to get EvalComponentInstance for component with component reference: %s. Skipping!",
              execComponent->componentReference().description().c_str());
        } else {
          DEReportMustFix(
              "Unable to get EvalComponentInstance for component with prototype: %s. Skipping!",
              execComponent->prototype().c_str());
        }
        continue;
      }

      // Recursely build out each container for this instance.
      evalComponentContainerInstance->ensureEvalContainersForLoopCount(
          evalComponentContainerInstance->staticValueProvider(
              compositionStaticValueManager),
          compositionComponentByReferenceProvider,
          builtinInstanceLifecycleObserver,
          frameNumber,
          true // force build all eval containers
      );
    } else {
      DEReportMustFix(
          "Unknown instance type for subpatch ID %llu. Skipping!",
          subpatchMainID);
    }
  }
  evalContainer->endUpdatingChildInstances(
      currentSubpatchIDs, builtinInstanceLifecycleObserver, frameNumber);

  // Now that all of the child instances are created, create their EvalPorts
  // (which point at each other, so it must be done last)
  evalContainer->connectChildInstanceEvalPorts(
      execContainer,
      evalContainerInstance,
      evalContainerInstance->staticValueProvider(compositionStaticValueManager),
      patchesThatNeedEvalPortPointers,
      frameNumber);
}

#pragma mark - Layers

static void buildEvalLayerComponentInstance(
    EvalLayerComponentInstance* const evalLayerComponentInstance,
    EvalContainerInstance* const evalContainerInstance,
    const FrameNumber currentFrame);

static std::vector<EvalLayerPatchInstance*> buildEvalLayers(
    const std::vector<ModelLayer>& layers,
    EvalContainer* evalContainer,
    EvalLayerComponentInstance* const parentEvalLayerComponentInstance,
    folly::F14FastSet<PatchID>& currentEvalLayerIDs,
    const FrameNumber currentFrame) {
  std::vector<EvalLayerPatchInstance*> evalLayers;
  evalLayers.reserve(layers.size());

  for (const auto& layer : layers) {
    EvalLayerPatchInstance* evalLayer = nullptr;

    const PatchID layerID = layer.identifier;

    auto* const instance = evalContainer->childInstanceWithID(layerID);
    if (!instance) {
      DEReportWarning(
          "Unable to find instance for layer with identifier %llu.", layerID);
      continue;
    }

    if (auto* const builtinInstance = instance->asBuiltinInstance()) {
      // Make sure we have an eval builtin instance layer for this identifier.
      EvalLayerBuiltinInstance* evalLayerBuiltinInstance =
          evalContainer->ensureEvalLayerBuiltinInstanceWithInstance(
              builtinInstance, currentFrame);
      if (!evalLayerBuiltinInstance) {
        DEReportWarning(
            "Unable to ensure EvalLayer with identifier %llu.", layerID);
        continue;
      }

      // Build and set the sublayers recursively.
      if (builtinInstance->builtin() == Builtin::SUBLAYER_CONTAINER) {
        // If this is a sublayer placeholder, then put a virtual sublayer as
        // sublayer. If we do not have a parent, then this is likely just the
        // main of a component and we skip putting in the virtual sublayer.
        std::vector<EvalLayerPatchInstance*> evalSublayers = {};
        if (parentEvalLayerComponentInstance) {
          if (auto* const sublayerPlaceholder =
                  parentEvalLayerComponentInstance->sublayerPlaceholder(
                      builtinInstance->identifier())) {
            evalSublayers.push_back(sublayerPlaceholder->virtualSublayer(
                evalContainer->loopIndex()));
          }
        }
        evalLayerBuiltinInstance->setSublayers(std::move(evalSublayers));
      } else {
        // Otherwise, use the layers on the layer itself.
        auto evalSublayers = buildEvalLayers(
            layer.sublayers,
            evalContainer,
            parentEvalLayerComponentInstance,
            currentEvalLayerIDs,
            currentFrame);
        evalLayerBuiltinInstance->setSublayers(std::move(evalSublayers));
      }

      {
        // Build and set the masked layers recursively.
        auto evalMaskedLayers = buildEvalLayers(
            layer.maskedLayers,
            evalContainer,
            parentEvalLayerComponentInstance,
            currentEvalLayerIDs,
            currentFrame);
        evalLayerBuiltinInstance->setMaskedLayers(std::move(evalMaskedLayers));
      }

      // Set to add this layer as a sublayer.
      evalLayer =
          static_cast<EvalLayerPatchInstance*>(evalLayerBuiltinInstance);
    } else if (
        auto* const containerInstance = instance->asContainerInstance()) {
      // Make sure we have an eval layer for this EvalContainerInstance.
      EvalLayerComponentInstance* evalLayerComponentInstance =
          evalContainer->ensureEvalLayerComponentInstanceWithInstance(
              containerInstance, currentFrame);
      if (!evalLayerComponentInstance) {
        DEReportWarning(
            "Unable to ensure EvalLayer with identifier %llu.", layerID);
        continue;
      }

      // Grab the sublayers to set on the component instance to be used inside
      // for sublayer placeholder.
      if (const auto sublayerPlaceholderID =
              containerInstance->main()->defaultSublayerPlaceholderID()) {
        // Set the placeholders.
        evalLayerComponentInstance->setSublayerPlaceholderIDs(
            {sublayerPlaceholderID});

        // Populate the default sublayer placeholder with the sublayers.
        auto* const placeholder =
            evalLayerComponentInstance->sublayerPlaceholder(
                sublayerPlaceholderID);
        auto evalSublayers = buildEvalLayers(
            layer.sublayers,
            evalContainer,
            parentEvalLayerComponentInstance,
            currentEvalLayerIDs,
            currentFrame);
        placeholder->setSublayers(std::move(evalSublayers));
      } else {
        // Make sure to clear any sublayer placeholders.
        evalLayerComponentInstance->setSublayerPlaceholderIDs({});
      }

      // Recurse into the component instance.
      buildEvalLayerComponentInstance(
          evalLayerComponentInstance, containerInstance, currentFrame);

      {
        // Build and set the masked layers recursively.
        auto evalMaskedLayers = buildEvalLayers(
            layer.maskedLayers,
            evalContainer,
            parentEvalLayerComponentInstance,
            currentEvalLayerIDs,
            currentFrame);
        evalLayerComponentInstance->setMaskedLayers(
            std::move(evalMaskedLayers));
      }

      // Set to add this layer as a sublayer.
      evalLayer =
          static_cast<EvalLayerPatchInstance*>(evalLayerComponentInstance);
    } else {
      DEReportWarning(
          "Unsupported instance type for EvalLayer for layer with identifier %llu.",
          layerID);
    }

    if (evalLayer != nullptr) {
      // Add to the vector of sublayers.
      evalLayers.push_back(evalLayer);

      // Note that this eval layer exists.
      currentEvalLayerIDs.insert(layerID);
    }
  }

  return evalLayers;
}

void buildEvalContainerLayers(
    EvalContainer* const evalContainer,
    const std::vector<ModelLayer>& layers,
    IEvalLayerCanSetSublayers* const sublayerOwner,
    EvalLayerComponentInstance* const parentEvalLayerComponentInstance,
    const FrameNumber frameNumber) {
  evalContainer->beginUpdatingChildEvalLayers();
  folly::F14FastSet<PatchID> currentEvalLayerIDs;

  // Build container with sublayers.
  auto evalLayers = buildEvalLayers(
      layers,
      evalContainer,
      parentEvalLayerComponentInstance,
      currentEvalLayerIDs,
      frameNumber);
  sublayerOwner->setSublayers(evalLayers);

  evalContainer->endUpdatingChildEvalLayers(currentEvalLayerIDs);
}

static void buildEvalLayerComponentInstance(
    EvalLayerComponentInstance* const evalLayerComponentInstance,
    EvalContainerInstance* const evalContainerInstance,
    const FrameNumber frameNumber) {
  const auto& layers = evalContainerInstance->main()->sublayers();

  const LoopCount loopCount = evalContainerInstance->evaluationLoopCount();
  evalLayerComponentInstance->setContainerLoopCount(loopCount, frameNumber);

  for (LoopIndex loopIndex = 0; loopIndex < loopCount; ++loopIndex) {
    EvalContainer* evalContainer =
        evalContainerInstance->evalContainer(loopIndex);
    if (!evalContainer) {
      DEReportWarning(
          "Did not find EvalContainer for loop index %zu.", loopIndex);
      continue;
    }

    EvalLayerComponentContainer* evalLayerComponentContainer =
        evalLayerComponentInstance->containerForLoopIndex(loopIndex);
    if (!evalLayerComponentContainer) {
      DEReportWarning(
          "Did not find EvalLayerComponentContainer for loop index %zu.",
          loopIndex);
      continue;
    }

    buildEvalContainerLayers(
        evalContainer,
        layers,
        static_cast<IEvalLayerCanSetSublayers*>(evalLayerComponentContainer),
        evalLayerComponentInstance,
        frameNumber);
  }
}

#pragma mark - API

void buildRootContainerInstance(
    std::unique_ptr<EvalContainerInstance>& rootEvalContainerInstance,
    const std::shared_ptr<const ExecPatchContainer>& rootExecContainer,
    std::unique_ptr<EvalLayerRootInstance>& rootEvalLayer,
    EvalContainerRunLoop* const runLoop,
    const IStaticValueProvider* const compositionStaticValueManager,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber) {
  // If there is no execContainer, then make sure to clear dependent items.
  if (rootExecContainer == nullptr) {
    rootEvalContainerInstance = nullptr;
    rootEvalLayer = nullptr;
    return;
  }

  // Create or update the rootEvalContainerInstance using the rootExecContainer.
  if (rootEvalContainerInstance == nullptr ||
      rootEvalContainerInstance->main()->identifier() !=
          rootExecContainer->identifier()) {
    // Make sure to reset the eval layer, so it is rebuilt with this.
    rootEvalLayer = nullptr;
    // Create because we have none or it is not for this mainContainer.
    rootEvalContainerInstance = std::make_unique<EvalContainerInstance>(
        rootExecContainer,
        nullptr, // Root does not have an instance ExecPatch
        nullptr, // Root does not have an EvalContainerInstance
        nullptr, // Root does not have an EvalContainer
        compositionStaticValueManager,
        std::nullopt, // Root does not have a parent PatchIndexPath
        frameNumber,
        runLoop);
  } else {
    // Update because it exists and corresponds to this rootExecContainer.
    rootEvalContainerInstance->updateMain(rootExecContainer, frameNumber);
  }

  // Create the root eval layer, if necessary.
  if (rootEvalLayer == nullptr) {
    rootEvalLayer = std::make_unique<EvalLayerRootInstance>(
        rootEvalContainerInstance.get(), frameNumber);
  }

  // Roots only have one EvalContainer
  EvalContainer* const rootEvalContainer =
      rootEvalContainerInstance->evalContainer(0);

  // Recursively build container
  buildEvalContainer(
      rootEvalContainer,
      rootEvalContainerInstance.get(),
      rootExecContainer,
      // container static value provider is composition
      compositionStaticValueManager,
      compositionStaticValueManager,
      compositionComponentByReferenceProvider,
      builtinInstanceLifecycleObserver,
      frameNumber);

  // Recursively build layers
  buildEvalContainerLayers(
      rootEvalContainer,
      rootExecContainer->sublayers(),
      static_cast<IEvalLayerCanSetSublayers*>(rootEvalLayer.get()),
      nullptr, // root is not inside a component
      frameNumber);
}
} // namespace diamond::engine::EvalTreeBuilder
