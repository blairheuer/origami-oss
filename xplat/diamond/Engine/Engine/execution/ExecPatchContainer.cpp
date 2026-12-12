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

#include "ExecPatchContainer.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ComponentReference.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/prototypes.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Map.h>
#include "../builtins/BuiltinRegistry.h"
#include "../core/IStaticValueProvider.h"
#include "../evaluation/VirtualSublayerUtils.h"
#include "../evaluator/evaluation_plan.h"
#include "../evaluator/topological_sort.h"
#include "ExecBuiltinInstance.h"
#include "ExecComponent.h"
#include "ExecComponentInstance.h"

namespace diamond::engine {
ExecPatchContainer::ExecPatchContainer(
    const std::shared_ptr<const Patch>& patch,
    std::shared_ptr<const IStaticValueProvider> staticValueProvider,
    std::shared_ptr<const IExecComponentByPrototypeProvider>
        componentByPrototypeProvider,
    const std::shared_ptr<const BuiltinRegistry>& builtinRegistry)
    : identifier_(patch->identifier),
      staticValueProvider_(std::move(staticValueProvider)) {
  /// Create the ExecPatch from the Patch, non-const so we can modify first.
  auto rootExecPatch = std::make_shared<ExecPatch>(*patch);

  // Compute the evaluation plan for the graph, also updates rootExecPatch based
  // on plan.
  const auto evaluationPlan = evaluationPlanForGraph(*patch, *rootExecPatch);

  // Now that rootExecPatch has been modified store it in our const member
  // variable.
  execPatch_ = std::static_pointer_cast<const ExecPatch>(rootExecPatch);

  // Copy results from evaluation plan.
  portToDelayedSourceMap_ = evaluationPlan.portToDelayedSourceMap;
  backwardsEdges_ = evaluationPlan.backwardsEdges;

  // Build up our subpatches.
  buildSubpatchInstances(patch, builtinRegistry);

  // Store our component main provider.
  setComponentByPrototypeProvider(std::move(componentByPrototypeProvider));

  // Build set of root sublayer identifiers.
  for (const auto& sublayer : sublayers()) {
    rootSublayerIDs_.insert(sublayer.identifier);
  }
}

ExecPatchContainer::~ExecPatchContainer() = default;

const std::shared_ptr<const ExecPatch>& ExecPatchContainer::execPatch(
    void) const {
  return execPatch_;
}

const std::shared_ptr<const IStaticValueProvider>&
ExecPatchContainer::staticValueProvider(void) const {
  return staticValueProvider_;
}

const std::shared_ptr<const PortToDelayedSourceMap>&
ExecPatchContainer::portToDelayedSourceMap(void) const {
  return portToDelayedSourceMap_;
}

const std::shared_ptr<const BackwardsEdges>& ExecPatchContainer::backwardsEdges(
    void) const {
  return backwardsEdges_;
}

static void buildComponentLayerToSublayersMapHelper(
    folly::F14FastMap<PatchID, std::vector<PatchID>>& map,
    const ModelLayer& layer,
    const folly::F14FastSet<PatchID>& componentIDs) {
  // If this layer is a component, then add it and its children to the map.
  if (componentIDs.contains(layer.identifier)) {
    const std::vector<ModelLayer>& sublayers = layer.sublayers;
    std::vector<PatchID> children;
    children.reserve(sublayers.size());
    // We store the sublayers backwards in the ModelLayer, so we are iterating
    // backwards here to get the correct order.
    std::transform(
        sublayers.rbegin(),
        sublayers.rend(),
        std::back_inserter(children),
        [](const ModelLayer& sublayer) { return sublayer.identifier; });
    map[layer.identifier] = std::move(children);
  }

  // Recurse on children to continue building out map.
  for (const auto& child : layer.sublayers) {
    buildComponentLayerToSublayersMapHelper(map, child, componentIDs);
  }
  for (const auto& child : layer.maskedLayers) {
    buildComponentLayerToSublayersMapHelper(map, child, componentIDs);
  }
}

/// Used by buildSubpatchInstances to build a map of layerIds->sublayers.
static folly::F14FastMap<PatchID, std::vector<PatchID>>
buildComponentLayerToSublayersMap(
    const ModelLayer& layer,
    const folly::F14FastSet<PatchID>& componentIDs) {
  folly::F14FastMap<PatchID, std::vector<PatchID>> map;
  buildComponentLayerToSublayersMapHelper(map, layer, componentIDs);
  return map;
}

void ExecPatchContainer::buildSubpatchInstances(
    const std::shared_ptr<const Patch>& patch,
    const std::shared_ptr<const BuiltinRegistry>& builtinRegistry) {
  // We will need the prototype from the Patch for each component instance so
  // build a map for this.
  folly::F14FastMap<PatchID, std::pair<std::string, ComponentReference>>
      componentToInfoMap;
  folly::F14FastSet<PatchID> componentIDs;
  for (const auto& subpatch : patch->subpatches) {
    if (subpatch.kind == PatchKind::COMPONENT_INSTANCE) {
      componentToInfoMap[subpatch.identifier] =
          std::make_pair(subpatch.prototype, subpatch.componentReference);
      // Skip if virtual sublayers not enabled.
      componentIDs.insert(subpatch.identifier);
    }
  }

  // Build up subpatch instances using ordered ExecPatch subpatches.
  subpatches_.reserve(execPatch_->subpatches().size());
  for (const auto& execSubpatchStruct : execPatch_->subpatches()) {
    // Insert proper instance based on type.
    if (execSubpatchStruct.kind == PatchKind::COMPONENT_INSTANCE) {
      // Component
      auto it = componentToInfoMap.find(execSubpatchStruct.identifier);
      if (it == componentToInfoMap.end()) {
        DEReportMustFix(
            "Unable to find info from Patch for ExecComponentInstance prototype/ComponentReference. This should not happen as a Patch should exist for each ExecPatch.");
        subpatches_.emplace_back(
            std::make_shared<const ExecComponentInstance>(
                execSubpatchStruct, "", ComponentReference()));
      } else {
        const bool isVirtualSublayerPrototype =
            prototypes::isVirtualSublayerPrototype(it->second.first);
        // NOTE: We can std::move the info as it is only used by this subpatch.
        subpatches_.emplace_back(
            std::make_shared<const ExecComponentInstance>(
                execSubpatchStruct,
                std::move(it->second.first),
                std::move(it->second.second)));
        if (isVirtualSublayerPrototype) {
          virtualSublayer_ = subpatches_.back()->asComponentInstance();
        }
      }
    } else {
      // Builtin
      subpatches_.emplace_back(
          std::make_shared<const ExecBuiltinInstance>(
              execSubpatchStruct, builtinRegistry));
      if (execSubpatchStruct.builtin == Builtin::SUBLAYER_CONTAINER) {
        sublayerPlaceholderIDs_.insert(execSubpatchStruct.identifier);
      }
    }
  }

  // Set sublayers on component subpatches
  // Note: this algorithm could be more efficient by looping thru
  // layerToSublayerMap components and then using a while to find the sublayer
  // vector; this only runs when the graph changes and and the
  // Order depends mostly on the number of subpatches, so is not a big
  // performance concern, but this algorithm is shorter and easier to read.

  // First, build layerToSublayerMap to be able to tell which are the sublayers
  // of the component instances
  const auto layerToSublayerMap =
      buildComponentLayerToSublayersMap(patch->layerHierarchy, componentIDs);

  // Then, go thru the subpatches to find the sublayers
  for (const auto& subpatch : subpatches_) {
    const auto it = layerToSublayerMap.find(subpatch->identifier());
    if (it !=
        layerToSublayerMap.end()) { // Skip if not a component with sublayers.
      subpatch->setSublayerIDs(it->second);
    }
  }
}

PatchID ExecPatchContainer::identifier(void) const {
  return identifier_;
}

const std::vector<std::shared_ptr<const ExecPatchInstance>>&
ExecPatchContainer::subpatches() const {
  return subpatches_;
}

const std::vector<ModelLayer>& ExecPatchContainer::sublayers(void) const {
  return execPatch_->layerHierarchy->sublayers;
}

const folly::F14FastSet<PatchID>& ExecPatchContainer::rootSublayerIDs(
    void) const {
  return rootSublayerIDs_;
}

std::shared_ptr<const IExecComponentByPrototypeProvider>
ExecPatchContainer::componentByPrototypeProvider(void) const {
  // Grabs a strong reference or returns null if already freed.
  return componentByPrototypeProvider_.lock();
}

void ExecPatchContainer::setComponentByPrototypeProvider(
    std::shared_ptr<const IExecComponentByPrototypeProvider>
        componentByPrototypeProvider) const {
  componentByPrototypeProvider_ = std::move(componentByPrototypeProvider);
}

const ExecComponentInstance* ExecPatchContainer::virtualSublayer(void) const {
  return virtualSublayer_;
}

PatchID ExecPatchContainer::defaultSublayerPlaceholderID(void) const {
  // There should zero or one identifiers (for now) so return invalid or the
  // first identifier.
  return sublayerPlaceholderIDs_.empty() ? IDInvalid
                                         : *(sublayerPlaceholderIDs_.begin());
}
} // namespace diamond::engine
