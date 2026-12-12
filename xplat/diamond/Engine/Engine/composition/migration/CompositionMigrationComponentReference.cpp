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

#include "CompositionMigrationComponentReference.h"

#include <Engine/composition/composition.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ComponentReference.h>
#include <diamond/foundation/ComponentReferenceUtils.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {

using _VersionsForPrototype = folly::F14FastMap<
    std::string,
    folly::F14FastMap<ComponentReference, ExternalComponent>>;

/// Removes component references recursively so we can compare two external
/// components to know if they are equal, ignoring component references.
static ExternalComponent
_externalComponentWithoutComponentReferencesRecursively(
    const ExternalComponent& externalComponent) {
  auto result = externalComponent;

  // Remove component reference on external component.
  result.container.patch.componentReference = ComponentReference::empty();

  // Remove on direct dependencies recursively.
  for (const auto& [prototype, directDependency] :
       externalComponent.directDependencies) {
    result.directDependencies[prototype] =
        _externalComponentWithoutComponentReferencesRecursively(
            directDependency);
  }

  return result;
}

static ComponentReference _processExternalComponentReference(
    ExternalComponent externalComponent,
    _VersionsForPrototype& versions,
    const bool shouldGenerate,
    const bool shouldTrack) {
  const auto& prototype = externalComponent.container.patch.prototype;
  auto& componentVersions = versions[prototype];

  // Remove all component references so that comparison will be component
  // reference agnostic.
  externalComponent = _externalComponentWithoutComponentReferencesRecursively(
      externalComponent);

  // See if we already have stored this version of the external component with a
  // component reference.
  for (const auto& [candidateComponentReference, candidateExternalComponent] :
       componentVersions) {
    if (candidateExternalComponent == externalComponent) {
      // We already have this one tracked, so we can stop collecting on this and
      // recursive.
      return candidateComponentReference;
    }
  }

  ComponentReference result = ComponentReference::empty();
  if (!shouldTrack) {
    return result;
  }

  // We haven't seen this before, so determine component reference.
  const auto& currentComponentReference =
      externalComponent.container.patch.componentReference;
  if (!currentComponentReference.isEmpty()) {
    // The external component already has an external component reference, so
    // keep it.
    result = currentComponentReference;
  } else if (shouldGenerate) {
    DEReportMustFixIf(
        !currentComponentReference.isEmpty(),
        "Current external component main component reference (%s) is not a valid external component reference, so will generate a new one.",
        currentComponentReference.description().c_str());

    // The external component does not have an external component reference, so
    // generate one. If there is a similar version, then we will borrow some
    // items from it.
    const ComponentReference similarComponentReference =
        componentVersions.empty() ? ComponentReference::empty()
                                  : componentVersions.cbegin()->first;

    // If we have a similar component reference, then use the same
    // sourceUUID. Otherwise, if this is a data kit patch, then use the
    // data kit source. Otherwise, use the migrated sourceUUID to indicate
    // that we migrated this.
    const ComponentReference::SourceUUID sourceUUID =
        similarComponentReference.isEmpty()
        ? componentReferenceMigratedExternalComponentSourceUUID()
        : similarComponentReference.sourceUUID();

    // If we have any other versions of this component, then use the same
    // mainUUID. Otherwise, we will generate a new mainUUID.
    const ComponentReference::MainUUID mainUUID =
        similarComponentReference.isEmpty()
        ? ComponentReference::MainUUID::generate()
        : similarComponentReference.mainUUID();

    // Always generate a new versionUUID.
    const ComponentReference::VersionUUID versionUUID =
        ComponentReference::VersionUUID::generate();

    // Put together the component reference and be sure to include the prototype
    // as the legacy prototype so that we know this came from a migration.
    result = ComponentReference(
        std::move(mainUUID),
        std::move(sourceUUID),
        std::move(versionUUID),
        externalComponent.container.patch.prototype);
  }

  // Store the pair of this new component reference for this external component,
  // so we will use the same component reference if we encounter this external
  // component again.
  if (!result.isEmpty()) {
    componentVersions[result] = std::move(externalComponent);
  }

  return result;
}

static void collectVersionsForExternalComponent(
    const ExternalComponent& externalComponent,
    _VersionsForPrototype& versions) {
  // Process this component. Track but do not generate new ones.
  const bool shouldTrack = true;
  const bool shouldGenerate = false;
  _processExternalComponentReference(
      externalComponent, versions, shouldGenerate, shouldTrack);

  // Recurse
  for (auto const& [_, directDependency] :
       externalComponent.directDependencies) {
    collectVersionsForExternalComponent(directDependency, versions);
  }
}

static bool _migrateContainer(
    Patch& container,
    const folly::F14FastMap<std::string, ComponentReference>&
        componentReferenceForPrototype) {
  bool anyUpdates = false;

  auto subpatches = std::vector<Patch>(
      container.subpatches.begin(), container.subpatches.end());
  for (auto& subpatch : subpatches) {
    // Update component reference on instance, if necessary.
    if (auto* const componentReference =
            folly::get_ptr(componentReferenceForPrototype, subpatch.prototype);
        componentReference != nullptr && !componentReference->isEmpty() &&
        *componentReference != subpatch.componentReference) {
      DEReportMustFixIf(
          subpatch.componentReference.isEmpty(),
          "Migrating document component instance component reference, but it wasn't empty.");
      subpatch.componentReference = *componentReference;
      anyUpdates = true;
    }

    // Update unlinked component reference in editor data on instance, if
    // necessary.
    if (const auto unlinkedPrototype =
            folly::get_default(
                subpatch.editorData, "unlinkedPrototype", Unstructured(""))
                .asString();
        !unlinkedPrototype.empty()) {
      if (auto* const unlinkedComponentReference =
              folly::get_ptr(componentReferenceForPrototype, unlinkedPrototype);
          unlinkedComponentReference != nullptr &&
          !unlinkedComponentReference->isEmpty()) {
        // We build up the map directly to set the unlinked component reference
        // to match the migrated one. This is like -[DComponentReference
        // toDictionaryRepresentation] in Objective-C, but is a one-off here.
        Unstructured::Map unlinkedComponentReferenceMap;
        if (const auto& mainUUID = unlinkedComponentReference->mainUUID();
            !mainUUID.isEmpty()) {
          unlinkedComponentReferenceMap["mainUUID"] =
              static_cast<std::string>(mainUUID);
        }
        if (const auto& sourceUUID = unlinkedComponentReference->sourceUUID();
            !sourceUUID.isEmpty()) {
          unlinkedComponentReferenceMap["sourceUUID"] =
              static_cast<std::string>(sourceUUID);
        }
        if (const auto& versionUUID = unlinkedComponentReference->versionUUID();
            !versionUUID.isEmpty()) {
          unlinkedComponentReferenceMap["versionUUID"] =
              static_cast<std::string>(versionUUID);
        }
        if (const auto& legacyPrototype =
                unlinkedComponentReference->legacyPrototype();
            !legacyPrototype.empty()) {
          unlinkedComponentReferenceMap["legacyPrototype"] = legacyPrototype;
        }
        subpatch.editorData["unlinkedComponentReferences"] =
            Unstructured::Array{
                std::move(unlinkedComponentReferenceMap),
            };
      }
    }
  }

  if (anyUpdates) {
    container.subpatches = subpatches;
  }

  return anyUpdates;
}

/// Makes sure that an external component has a component reference.
static bool _ensureExternalComponentHasComponentReference(
    ExternalComponent& externalComponent,
    _VersionsForPrototype& versions) {
  // Process this component. Tracking and generate new ones, if needed.
  const bool shouldTrack = true;
  const bool shouldGenerate = true;
  auto const componentReference = _processExternalComponentReference(
      externalComponent, versions, shouldTrack, shouldGenerate);
  if (!componentReference.isExternalComponent()) {
    DEReportMustFix(
        "External component main component reference not migrated because unable to determine valid external component main component reference.");
    return false;
  } else if (
      componentReference !=
      externalComponent.container.patch.componentReference) {
    // Update external component to include the component reference.
    externalComponent.container.patch.componentReference = componentReference;
    return true;
  }
  return false;
}

/// Migrates the external component and all recursive direct dependencies to
/// have component references.
static bool _migrateExternalComponentRecursively(
    ExternalComponent& externalComponent,
    _VersionsForPrototype& versions) {
  bool anyChanges = false;

  folly::F14FastMap<std::string, ComponentReference>
      componentReferenceForPrototype;

  // Update the component reference on this external component.
  _ensureExternalComponentHasComponentReference(externalComponent, versions);

  // Recurse on all the direct dependencies
  if (!externalComponent.directDependencies.empty()) {
    componentReferenceForPrototype.reserve(
        externalComponent.directDependencies.size());

    for (auto& [prototype, directDependency] :
         externalComponent.directDependencies) {
      // Recurse to update inside this direct dependency and its recursive
      // direct dependency.
      if (_migrateExternalComponentRecursively(directDependency, versions)) {
        anyChanges = true;
      }

      // Create a map regardless of whether we just updated the direct
      // dependency, so we will update all instances.
      componentReferenceForPrototype[prototype] =
          directDependency.container.patch.componentReference;
    }
  }

  // Make sure that all the instances for the direct dependencies are migrated
  // in this container.
  if (!componentReferenceForPrototype.empty()) {
    // Update component instances in this external component.
    if (_migrateContainer(
            externalComponent.container.patch,
            componentReferenceForPrototype)) {
      anyChanges = true;
    }
  }

  return anyChanges;
}

bool CompositionMigrationComponentReference::migrate(
    const std::shared_ptr<Composition>& composition) {
  // If the preference is disabled, we will do this in Objective-C and should
  // skip here.
  if (!preferences::xplatMigrateComponentReference()) {
    return false;
  }

  // NOTE: This is not run on documents that represent components themselves.
  // Those will be loaded into the library and they will be migrated upon
  // insertion into another document, if they do not already have component
  // references.
  if (!composition->rootPatch()->prototype.empty()) {
    return false;
  }

  // Get current root, document components, and external components and store a
  // flag as to whether we have changed them defauled to false.
  bool anyChangesToRoot = false;
  auto updatedRoot = *(composition->rootPatch());
  bool anyChangesToDocumentComponentMains = false;
  auto updatedComponents = composition->documentComponents();
  bool anyChangesToExternalComponentMains = false;
  auto updatedExternalComponents = composition->externalComponents();

  // Build up a versions map by prototype for all external components.
  _VersionsForPrototype versions;
  for (auto const& [prototype, externalComponent] : updatedExternalComponents) {
    collectVersionsForExternalComponent(externalComponent, versions);
  }

  folly::F14FastMap<std::string, ComponentReference>
      componentReferenceForPrototype;
  componentReferenceForPrototype.reserve(
      updatedExternalComponents.size() + updatedComponents.size());

  // Update external component mains.
  for (auto& [prototype, externalComponent] : updatedExternalComponents) {
    // Update external component to have component reference and update direct
    // dependencies recursively.
    if (_migrateExternalComponentRecursively(externalComponent, versions)) {
      anyChangesToExternalComponentMains = true;
    }
    // Create a map regardless of whether we just updated the main, so we will
    // update all instances.
    componentReferenceForPrototype[prototype] =
        externalComponent.container.patch.componentReference;
  }

  // Update document component mains.
  for (auto& [prototype, componentAndValues] : updatedComponents) {
    if (componentAndValues.patch.componentReference.isEmpty()) {
      componentAndValues.patch.componentReference =
          componentReferenceForNewDocumentComponentMain();
      anyChangesToDocumentComponentMains = true;
    } else if (!componentAndValues.patch.componentReference
                    .isDocumentComponentMain()) {
      DEReportMustFix(
          "Document component main component reference not migrated because it already had a non-document component main component reference.");
    }
    // Create a map regardless of whether we just updated the main, so we will
    // update all instances.
    componentReferenceForPrototype[prototype] =
        componentReferenceForInstanceOfMain(
            componentAndValues.patch.componentReference);
  }

  // Update document and external component instances in root and document
  // component mains.
  if (!componentReferenceForPrototype.empty()) {
    // Component mains updated, so make sure to update all the instances that
    // correspond to them.

    // Update component instances in root.
    if (_migrateContainer(updatedRoot, componentReferenceForPrototype)) {
      anyChangesToRoot = true;
    }

    // Update component instances in document components (and store updated
    // document component mains).
    for (auto& [prototype, componentAndValues] : updatedComponents) {
      if (_migrateContainer(
              componentAndValues.patch, componentReferenceForPrototype)) {
        anyChangesToDocumentComponentMains = true;
      }
    }
  }

  if (anyChangesToRoot) {
    composition->setRootPatch(std::move(updatedRoot));
  }
  if (anyChangesToDocumentComponentMains) {
    composition->setDocumentComponents(std::move(updatedComponents));
  }
  if (anyChangesToExternalComponentMains) {
    composition->setExternalComponents(std::move(updatedExternalComponents));
  }

  // No-op for now, to be implemented.
  return anyChangesToRoot || anyChangesToDocumentComponentMains ||
      anyChangesToExternalComponentMains;
}

} // namespace diamond::engine
