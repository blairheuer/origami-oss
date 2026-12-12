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

#pragma once

#include <map>
#include <mutex>
#include <vector>

#include <diamond/core/map.h>
#include <diamond/foundation/ComponentReference.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "IExecComponentByPrototypeProvider.h"
#include "IExecComponentByReferenceProvider.h"
#include "IExecComponentDebugEnumerator.h"

namespace diamond::engine {
class BuiltinRegistry;
class Composition;
class ExecRoot;
class ExecComponent;
class ExecExternalComponent;
class ExecPatchContainer;
class ExecStaticValueProvider;
struct ExternalComponent;
struct Patch;
struct ComponentAndValues;

using ExecDocumentComponentByPrototypeMap =
    folly::F14FastMap<std::string, std::shared_ptr<const ExecComponent>>;
using ExecExternalComponentByPrototypeMap = folly::
    F14FastMap<std::string, std::shared_ptr<const ExecExternalComponent>>;
using ExecDocumentComponentByReferenceMap =
    folly::F14FastMap<ComponentReference, std::shared_ptr<const ExecComponent>>;
using ExecExternalComponentByReferenceMap = folly::F14FastMap<
    ComponentReference,
    std::shared_ptr<const ExecExternalComponent>>;
using ExecCompositionGraphVersion = uint64_t;

/**
 * This is the "compiled" version of Composition, ready to *execute*. This is
 * global to the entire engine, shared across all evaluators. The
 * Exec(Patch|Container|Port|Etc) hierarchy doesn't have runtime state that
 * mutates with each frame. Changes only happen when the Editor sends commands
 * to mutate the composition. Any static optimizations we can make should be
 * here.
 *
 * Each container (root and components) are built into an ExecPatchContainer.
 * (See comments there for more details)
 *
 * In Objective-C, the analogy to ExecPatchContainer a runtime Class object.
 * Just like how every Objective-C object has an isa pointer back to the Class
 * object, every EvalBuiltinInstance or EvalContainerInstance has a pointer back
 * to the ExecPatch.
 */
class ExecComposition final
    : public IExecComponentByPrototypeProvider,
      public IExecComponentByReferenceProvider,
      public IExecComponentDebugEnumerator,
      public std::enable_shared_from_this<ExecComposition> {
 public:
  explicit ExecComposition(
      std::shared_ptr<const BuiltinRegistry> builtinRegistry);
  ~ExecComposition() = default;

  /// Updates everything from the current values in the Composition. Should only
  /// be used for initial setup or reseting; call direct methods for incremental
  /// updates.
  void updateFromComposition(
      const std::shared_ptr<const Composition>& composition);

  /// Returns the version of this composition. Any change to the graph of the
  /// root or any component should bump this version. This may increment
  /// multiple times with a single change (root and document components). This
  /// is not great, but can be used to tell if anything has changed and consider
  /// the graph to have been updated in the evaluator.
  ExecCompositionGraphVersion graphVersion(void) const;

#pragma mark - Root

  /// Returns the root.
  const std::shared_ptr<const ExecRoot>& root(void) const;

  /// Updates the root.
  void setRoot(const std::shared_ptr<const Patch>& root);

#pragma mark - Document Components

  /// Returns the document components.
  std::vector<std::shared_ptr<const ExecComponent>> test_execDocumentComponents(
      void) const;

  /// Adds or updates a document component.
  void addOrUpdateDocumentComponent(
      const std::string& prototype,
      const ComponentAndValues& component,
      const bool skipEmptyComponentReferences = false);

  /// Adds or updates a document components. Document components can have
  /// dependencies, so use this whenever updating multiple document components
  /// at once to make sure they are processed in dependency order.
  void addOrUpdateDocumentComponents(
      const diamond::map<std::string, ComponentAndValues>& documentComponents,
      const bool skipEmptyComponentReferences = false);

  /// Deletes a document component.
  void deleteDocumentComponent(const std::string& prototype);

#pragma mark - External Components

  /// Returns the external components.
  std::vector<std::shared_ptr<const ExecExternalComponent>>
  test_execExternalComponents(void) const;

  /// Adds or updates an external component.
  void addOrUpdateExternalComponent(
      const std::string& prototype,
      const ExternalComponent& component);

  /// Deletes an external component.
  void deleteExternalComponent(const std::string& prototype);

  /// Rebuilds the map of ExecExternalComponents by ComponentReference.
  /// This should be called when adding/removing components instead of the
  /// methods above so that it can rebuild it completely.
  void rebuildExecExternalComponentsByReference(
      const std::shared_ptr<const Composition>& composition,
      const bool skipEmptyComponentReferences);

#pragma mark - Helpers

  /// Returns an ExecComposition based on the current state of the Composition.
  static std::shared_ptr<ExecComposition> compile(
      const std::shared_ptr<const Composition>& composition,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);

  /// Returns the document component prototypes in an order such that
  /// dependencies come before the document components that depend on them.
  static std::vector<std::string> documentComponentOrderedPrototypes(
      const diamond::map<std::string, ComponentAndValues>& documentComponents);

#pragma mark - IExecComponentByPrototypeProvider

  std::shared_ptr<const ExecComponent> componentForPrototype(
      const std::string& prototype) const override;

#pragma mark - IExecComponentByReferenceProvider

  std::shared_ptr<const ExecComponent> componentForReference(
      const ComponentReference& componentReference) const override;

#pragma mark - IExecComponentDebugEnumerator

  void debugEnumerateAllPatchContainers(
      std::function<void(std::shared_ptr<const ExecPatchContainer>)> eachFn)
      const override;

#pragma mark -

 private:
  /// Makes a new ExecExternalComponent for the given ExternalComponent.
  std::shared_ptr<const ExecExternalComponent> makeExecExternalComponent(
      const std::string& prototype,
      const ExternalComponent& component);

  std::shared_ptr<const ExecRoot> execRoot_;

  // Maps of components keyed by prototype.
  ExecDocumentComponentByPrototypeMap execDocumentComponentsByPrototype_;
  ExecExternalComponentByPrototypeMap execExternalComponentsByPrototype_;

  /// Map of all document components keyed by component reference.
  ExecDocumentComponentByReferenceMap execDocumentComponentsByReference_;
  /// Map of all external components (including dependencies) keyed by component
  /// reference. Kept in a separate map from document components because when we
  /// delete an external component, we have to rebuild to make sure we (1)
  /// remove any dependencies and (2) keep it if it was a dependency.
  ExecExternalComponentByReferenceMap execExternalComponentsByReference_;

  /// Helper to rebuild our map of ExecExternalComponents keyed by
  /// ComponentReference. This is called recursively to build up for the
  /// external components in the composition and all their direct dependencies.
  void rebuildExecExternalComponentsByReferenceHelper(
      const diamond::map<std::string, diamond::engine::ExternalComponent>&
          externalComponents,
      ExecExternalComponentByReferenceMap& execExternalComponentsByReference,
      const ExecExternalComponentByReferenceMap&
          oldExecExternalComponentsByReference,
      const bool skipEmptyComponentReferences);

  // Start at 1 just so 0 can always be the default for something that needs to
  // check if it is in sync with this and it will always need to sync at least
  // once.
  ExecCompositionGraphVersion graphVersion_ = 1;

  // ExecExternalComponents have an ExecStaticValueProvider that is referenced
  // inside Evaluator with a raw pointer, so if an external component is updated
  // or deleted, its static value provider could be freed, but we would still
  // have a raw pointer pointing to it. To avoid a crash in this case, we keep a
  // map of static value providers so that (1) they will not go away and (2) if
  // we update them we can reuse the existing one with the new static values.
  // TODO: Avoid the need for this.
  folly::F14FastMap<std::string, std::shared_ptr<ExecStaticValueProvider>>
      execStaticValueProviders_;

  /// Pointer to the shared builtin registry.
  const std::shared_ptr<const BuiltinRegistry> builtinRegistry_;
};
} // namespace diamond::engine
