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

#include "ExecComposition.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "../composition/composition.h"
#include "ExecComponent.h"
#include "ExecComponentInstance.h"
#include "ExecExternalComponent.h"
#include "ExecPatchInstance.h"
#include "ExecRoot.h"
#include "ExecStaticValueProvider.h"

namespace diamond::engine {

#pragma mark - Component Reference

/// Returns the component reference in the form that should be used for the key
/// in our lookup map.
static ComponentReference _componentReferenceKey(
    const ComponentReference& componentReference) {
  if (componentReference.isDocumentComponentMain() ||
      componentReference.isDocumentComponentInstance()) {
    // Refer to document components by their mainUUID with everything else
    // empty.
    return ComponentReference(
        componentReference.mainUUID(),
        ComponentReference::SourceUUID::empty(),
        ComponentReference::VersionUUID::empty(),
        "");
  } else if (componentReference.isExternalComponent()) {
    // Refer to external components by full reference without legacy prototype.
    return ComponentReference(
        componentReference.mainUUID(),
        componentReference.sourceUUID(),
        componentReference.versionUUID(),
        "");
  } else {
    DEReportMustFix(
        "Component reference is not document or external component main: %s",
        componentReference.description().c_str());
    return ComponentReference::empty();
  }
}

#pragma mark - ExecComposition

ExecComposition::ExecComposition(
    std::shared_ptr<const BuiltinRegistry> builtinRegistry)
    : builtinRegistry_(std::move(builtinRegistry)) {}

void ExecComposition::updateFromComposition(
    const std::shared_ptr<const Composition>& composition) {
  // This method is called only when loading the composition from the file.
  // When this happens, if we are reading from component references, then
  // we want to skip empty ones, because they will be migrated after this
  // initial load and then we be sent updated ones which we can then process.

  const bool skipEmptyComponentReferences =
      preferences::enableComponentReferenceReads2();

  // External components
  if (preferences::enableComponentReferenceReads2()) {
    rebuildExecExternalComponentsByReference(
        composition, skipEmptyComponentReferences);
  } else {
    execExternalComponentsByPrototype_.clear();
    const auto externalComponents = composition->externalComponents();
    for (const auto& externalComponentPair : externalComponents) {
      addOrUpdateExternalComponent(
          externalComponentPair.first, externalComponentPair.second);
    }
  }

  // Document components
  if (!preferences::enableComponentReferenceReads2()) {
    execDocumentComponentsByPrototype_.clear();
  }
  addOrUpdateDocumentComponents(
      composition->documentComponents(), skipEmptyComponentReferences);

  // Root
  setRoot(composition->rootPatch());
}

ExecCompositionGraphVersion ExecComposition::graphVersion(void) const {
  return graphVersion_;
}

#pragma mark - Root

const std::shared_ptr<const ExecRoot>& ExecComposition::root(void) const {
  return execRoot_;
}

void ExecComposition::setRoot(const std::shared_ptr<const Patch>& root) {
  // NOTE: We do not pass the static values to the root, so it will fallback to
  // loading them from global values.
  execRoot_ = std::make_shared<const ExecRoot>(
      root, nullptr, shared_from_this(), builtinRegistry_);
  graphVersion_++;
}

#pragma mark - Document Components

std::vector<std::shared_ptr<const ExecComponent>>
ExecComposition::test_execDocumentComponents(void) const {
  std::vector<std::shared_ptr<const ExecComponent>> result;
  if (preferences::enableComponentReferenceReads2()) {
    result.reserve(execDocumentComponentsByReference_.size());
    std::transform(
        execDocumentComponentsByReference_.begin(),
        execDocumentComponentsByReference_.end(),
        std::back_inserter(result),
        [](const auto& pair) { return pair.second; });
  } else {
    result.reserve(execDocumentComponentsByPrototype_.size());
    std::transform(
        execDocumentComponentsByPrototype_.begin(),
        execDocumentComponentsByPrototype_.end(),
        std::back_inserter(result),
        [](const auto& pair) { return pair.second; });
  }
  return result;
}

void ExecComposition::addOrUpdateDocumentComponent(
    const std::string& prototype,
    const ComponentAndValues& component,
    const bool skipEmptyComponentReferences) {
  const auto documentComponent = std::make_shared<const Patch>(component.patch);

  // NOTE: We do not pass the static values to document components, so they will
  // fallback to loading them from global values.
  auto execComponent = std::make_shared<const ExecComponent>(
      documentComponent, nullptr, shared_from_this(), builtinRegistry_);

  if (preferences::enableComponentReferenceReads2()) {
    const auto& componentReference = execComponent->componentReference();
    if (skipEmptyComponentReferences && componentReference.isEmpty()) {
      return;
    }
    auto key = _componentReferenceKey(componentReference);
    if (componentReference.isEmpty()) {
      DEReportMustFix(
          "Unable to add document component with component reference to map: %s",
          componentReference.description().c_str());
    } else {
      execDocumentComponentsByReference_[std::move(key)] =
          std::move(execComponent);
    }
  } else {
    execDocumentComponentsByPrototype_[prototype] = std::move(execComponent);
  }

  graphVersion_++;
}

void ExecComposition::addOrUpdateDocumentComponents(
    const diamond::map<std::string, ComponentAndValues>& documentComponents,
    const bool skipEmptyComponentReferences) {
  // Process in order based on dependencies.
  auto documentComponentOrder =
      documentComponentOrderedPrototypes(documentComponents);
  for (const auto& prototype : documentComponentOrder) {
    addOrUpdateDocumentComponent(
        prototype,
        documentComponents.at(prototype),
        skipEmptyComponentReferences);
  }
}

void ExecComposition::deleteDocumentComponent(const std::string& prototype) {
  if (preferences::enableComponentReferenceReads2()) {
    // For now, we will still find the component based on the prototype to erase
    // it, since there will be only one document component with this prototype.
    for (auto it = execDocumentComponentsByReference_.begin();
         it != execDocumentComponentsByReference_.end();
         ++it) {
      if (it->second->prototype() == prototype) {
        execDocumentComponentsByReference_.erase(it);
        break;
      }
    }
  } else {
    execDocumentComponentsByPrototype_.erase(prototype);
  }

  graphVersion_++;
}

#pragma mark - External Components

std::vector<std::shared_ptr<const ExecExternalComponent>>
ExecComposition::test_execExternalComponents(void) const {
  std::vector<std::shared_ptr<const ExecExternalComponent>> result;
  if (preferences::enableComponentReferenceReads2()) {
    result.reserve(execExternalComponentsByReference_.size());
    std::transform(
        execExternalComponentsByReference_.begin(),
        execExternalComponentsByReference_.end(),
        std::back_inserter(result),
        [](const auto& pair) { return pair.second; });
  } else {
    result.reserve(execExternalComponentsByPrototype_.size());
    std::transform(
        execExternalComponentsByPrototype_.begin(),
        execExternalComponentsByPrototype_.end(),
        std::back_inserter(result),
        [](const auto& pair) { return pair.second; });
  }
  return result;
}

std::shared_ptr<const ExecExternalComponent>
ExecComposition::makeExecExternalComponent(
    const std::string& prototype,
    const ExternalComponent& component) {
  std::shared_ptr<const IStaticValueProvider> staticValueProvider = nullptr;

  if (auto oldStaticValueProvider =
          folly::get_default(execStaticValueProviders_, prototype, nullptr)) {
    oldStaticValueProvider->replaceStaticValues(component.container.values);
    staticValueProvider = std::move(oldStaticValueProvider);
  } else {
    auto newStaticValueProvider =
        std::make_shared<ExecStaticValueProvider>(component.container.values);
    execStaticValueProviders_[prototype] = newStaticValueProvider;
    staticValueProvider = std::move(newStaticValueProvider);
  }

  const auto externalComponent =
      std::make_shared<const ExternalComponent>(component);
  return std::make_shared<const ExecExternalComponent>(
      externalComponent, staticValueProvider, builtinRegistry_);
}

void ExecComposition::addOrUpdateExternalComponent(
    const std::string& prototype,
    const ExternalComponent& component) {
  if (preferences::enableComponentReferenceReads2()) {
    DEReportMustFix(
        "ExecComposition::addOrUpdateExternalComponent should not be called when reading from component references.");
    return;
  }

  auto execExternalComponent = makeExecExternalComponent(prototype, component);

  // NOTE: ExecExternalComponent are their own component main providers,
  // but you cannot access it as shared pointer during creation.
  execExternalComponent->setComponentByPrototypeProvider(execExternalComponent);

  execExternalComponentsByPrototype_[prototype] =
      std::move(execExternalComponent);

  graphVersion_++;
}

void ExecComposition::deleteExternalComponent(const std::string& prototype) {
  if (preferences::enableComponentReferenceReads2()) {
    DEReportMustFix(
        "ExecComposition::deleteExternalComponent should not be called when reading from component references.");
    return;
  }

  execExternalComponentsByPrototype_.erase(prototype);
  graphVersion_++;
}

void ExecComposition::rebuildExecExternalComponentsByReference(
    const std::shared_ptr<const Composition>& composition,
    const bool skipEmptyComponentReferences) {
  // Grab a copy so that we can reuse already built components.
  auto const oldExecExternalComponentsByReference =
      execExternalComponentsByReference_;
  // Clear out map.
  execExternalComponentsByReference_.clear();
  // Rebuild the map recursively starting with external components in
  // composition.
  rebuildExecExternalComponentsByReferenceHelper(
      composition->externalComponents(),
      execExternalComponentsByReference_,
      oldExecExternalComponentsByReference,
      skipEmptyComponentReferences);
  graphVersion_++;
}

void ExecComposition::rebuildExecExternalComponentsByReferenceHelper(
    const diamond::map<std::string, diamond::engine::ExternalComponent>&
        externalComponents,
    ExecExternalComponentByReferenceMap& execExternalComponentsByReference,
    const ExecExternalComponentByReferenceMap&
        oldExecExternalComponentsByReference,
    const bool skipEmptyComponentReferences) {
  for (auto const& [prototype, externalComponent] : externalComponents) {
    const auto& componentReference =
        externalComponent.container.patch.componentReference;
    if (skipEmptyComponentReferences && componentReference.isEmpty()) {
      continue;
    }
    auto key = _componentReferenceKey(componentReference);
    if (execExternalComponentsByReference.contains(key)) {
      // Skip if we already have a copy of this.
      continue;
    } else if (
        auto oldExecComponent =
            folly::get_default(oldExecExternalComponentsByReference, key)) {
      // Reuse from the old map, if we have it already.
      execExternalComponentsByReference[std::move(key)] =
          std::move(oldExecComponent);
    } else {
      // Have to actually build this since we don't have it already.
      execExternalComponentsByReference[std::move(key)] =
          makeExecExternalComponent(prototype, externalComponent);
    }
    // Recurse on any direct dependencies.
    rebuildExecExternalComponentsByReferenceHelper(
        externalComponent.directDependencies,
        execExternalComponentsByReference,
        oldExecExternalComponentsByReference,
        skipEmptyComponentReferences);
  }
}

#pragma mark - Helpers

std::shared_ptr<ExecComposition> ExecComposition::compile(
    const std::shared_ptr<const Composition>& composition,
    const std::shared_ptr<const BuiltinRegistry>& builtinRegistry) {
  auto execComposition = std::make_shared<ExecComposition>(builtinRegistry);
  execComposition->updateFromComposition(composition);
  return execComposition;
}

/// Since document components can contain other document components (but not in
/// a cycle) and we link instances to their main, we need to process document
/// components in an order that dependencies are processed first.
std::vector<std::string> ExecComposition::documentComponentOrderedPrototypes(
    const diamond::map<std::string, ComponentAndValues>& documentComponents) {
  // We will return a vector with all prototypes of all the document components
  // in an order such that any document components found within a document
  // component would be listed before in this prototype ordering.
  std::vector<std::string> order;
  order.reserve(documentComponents.size());

  // Build the dependency map for each document component.
  std::map<std::string, std::unordered_set<std::string>> dependencies;
  for (auto documentComponentIt = documentComponents.begin();
       documentComponentIt != documentComponents.end();
       documentComponentIt++) {
    const auto& documentComponentPrototype = documentComponentIt->first;

    // Add any subpatches that exist in the document component map.
    std::unordered_set<std::string> componentDependencies;
    const auto& subpatches = documentComponentIt->second.patch.subpatches;
    for (auto subpatchIt = subpatches.begin(); subpatchIt != subpatches.end();
         subpatchIt++) {
      const auto& subpatchPrototype = subpatchIt->prototype;
      if (documentComponents.find(subpatchPrototype) !=
          documentComponents.end()) {
        componentDependencies.insert(subpatchPrototype);
      }
    }
    dependencies[documentComponentPrototype] = std::move(componentDependencies);
  }

  // Process until all dependencies resolved (or somehow stuck).
  size_t previousCount = SIZE_MAX;
  while (!dependencies.empty() && previousCount != dependencies.size()) {
    previousCount = dependencies.size();

    // Copy dependencies, so we can mutate it while iterating over the current
    // one.
    auto nextDependencies = dependencies;

    // Process dependencies
    for (auto dependencyIt = dependencies.begin();
         dependencyIt != dependencies.end();
         dependencyIt++) {
      // If no more dependencies for this component, then ready to process!
      if (dependencyIt->second.empty()) {
        // Add it to the order.
        order.push_back(dependencyIt->first);
        // Remove this component from all other component dependencies.
        for (auto nextDependencyIt = nextDependencies.begin();
             nextDependencyIt != nextDependencies.end();
             nextDependencyIt++) {
          nextDependencyIt->second.erase(dependencyIt->first);
        }
        // Remove this component from dependencies map.
        nextDependencies.erase(dependencyIt->first);
      }
    }

    // Update dependencies with (potentially) mutated next dependencies.
    dependencies = std::move(nextDependencies);
  }

  // Make sure that we processed all dependencies.
  if (dependencies.size()) {
    DEReportMustFix(
        "Issue determining order of document component dependencies.");
    // We did not process some, so just push everything left into the order.
    for (auto dependencyIt = dependencies.begin();
         dependencyIt != dependencies.end();
         dependencyIt++) {
      order.push_back(dependencyIt->first);
    }
  }

  return order;
}

#pragma mark - IExecComponentByPrototypeProvider

std::shared_ptr<const ExecComponent> ExecComposition::componentForPrototype(
    const std::string& prototype) const {
  if (preferences::enableComponentReferenceReads2()) {
    DEReportMustFix(
        "ExecComposition::componentForPrototype should not be called when reading from component references.");
    return nullptr;
  }

  // Check document components and then fallback to external components.
  return folly::get_default(execDocumentComponentsByPrototype_, prototype)
      ?: folly::get_default(execExternalComponentsByPrototype_, prototype);
}

#pragma mark - IExecComponentByReferenceProvider

std::shared_ptr<const ExecComponent> ExecComposition::componentForReference(
    const ComponentReference& componentReference) const {
  // Map component reference to lookup key.
  const auto key = _componentReferenceKey(componentReference);
  if (key.isEmpty()) {
    return nullptr;
  }
  // Check document components and then fallback to external components.
  if (auto documentComponent =
          folly::get_default(execDocumentComponentsByReference_, key)) {
    return documentComponent;
  } else if (
      auto externalComponent =
          folly::get_default(execExternalComponentsByReference_, key)) {
    return externalComponent;
  }
  // Unable to find a component for the component reference, probably an issue.
  DEReportMustFix(
      "Unable to provide component for component reference: %s",
      componentReference.description().c_str());
  return nullptr;
}

#pragma mark - IExecComponentDebugEnumerator

void ExecComposition::debugEnumerateAllPatchContainers(
    std::function<void(std::shared_ptr<const ExecPatchContainer>)> eachFn)
    const {
  // First the root
  eachFn(execRoot_);

  // Then all document components
  for (const auto& pair : execDocumentComponentsByPrototype_) {
    eachFn(pair.second);
  }

  // Then all external components
  for (const auto& pair : execExternalComponentsByPrototype_) {
    eachFn(pair.second);
  }
}
} // namespace diamond::engine
