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

#include <diamond/foundation/array.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Set.h>
#include "../evaluator/portmap.h"

namespace diamond::engine {
struct ExecPatch;
struct ExecPort;
struct Patch;
class BuiltinRegistry;
class ExecPatchInstance;
class IExecComponentByPrototypeProvider;
class IStaticValueProvider;
class ExecComponentInstance;

/**
 * This is the "compiled", ready-to-execute version of a container. There are
 * subclasses for ExecRoot, ExecComponent, and ExecExternalComponent. See
 * comments in ExecComposition to read more about why we have an Exec model of
 * the Composition.
 *
 * All patches and subpatches become ExecPatches. The ExecPatch subpatches are
 * ordered based on evaluation (see EvaluationPlan), which puts them in an order
 * where patches are evaluated before their outputs are needed by other patch
 * inputs.
 *
 * The Ports on the Patches are transformed into ExecPorts on the ExecPatches.
 * These are augmented with readsFrom and writesTo information based on the
 * Connections.
 */
class ExecPatchContainer {
 public:
  ExecPatchContainer(
      const std::shared_ptr<const Patch>& patch,
      std::shared_ptr<const IStaticValueProvider> staticValueProvider,
      std::shared_ptr<const IExecComponentByPrototypeProvider>
          componentByPrototypeProvider,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);
  virtual ~ExecPatchContainer() = 0;

  /// Returns the identifier of the patch container.
  PatchID identifier(void) const;

  /// The subpatches of this container. Note that this are in the order in which
  /// they should be evaluated!
  const std::vector<std::shared_ptr<const ExecPatchInstance>>& subpatches(
      void) const;

  /// The sublayers of this container. Can be empty if this does not contain
  /// layers.
  const std::vector<ModelLayer>& sublayers(void) const;

  /// The set of root sublayer identifiers, if any. Used to know which layer
  /// identifiers may need to be replaced with the layer identifier of this
  /// container.
  const folly::F14FastSet<PatchID>& rootSublayerIDs(void) const;

  /// Returns the ExecPatch for this.
  const std::shared_ptr<const ExecPatch>& execPatch(void) const;

  /// Returns the static value provider.
  const std::shared_ptr<const IStaticValueProvider>& staticValueProvider(
      void) const;

  /// Returns the map of ports to their delayed source.
  const std::shared_ptr<const PortToDelayedSourceMap>& portToDelayedSourceMap(
      void) const;

  /// Returns the set of backwards connections in the container.
  const std::shared_ptr<const BackwardsEdges>& backwardsEdges(void) const;

  /// Returns the component provider for instances inside this container.
  std::shared_ptr<const IExecComponentByPrototypeProvider>
  componentByPrototypeProvider(void) const;

  /// Needed to allow external component to update their dependencies.
  void setComponentByPrototypeProvider(
      std::shared_ptr<const IExecComponentByPrototypeProvider>
          componentByPrototypeProvider) const;

  /// Returns the container's virtual sublayer if one is found in the
  /// subpatches.
  const ExecComponentInstance* virtualSublayer(void) const;

  /// The identifier of the default sublayer placeholder that holds the layers.
  /// Note that we currently only have one placeholder, but could have multiple
  /// eventually.
  PatchID defaultSublayerPlaceholderID(void) const;

 protected:
  /// Weak pointer to the provider that can later be used to provide components
  /// for any instances within this container. Protected so
  /// ExecExternalComponent can update provider.
  mutable std::weak_ptr<const IExecComponentByPrototypeProvider>
      componentByPrototypeProvider_;
  /// A pointer to the container's virtual sublayer if one is found in the
  /// subpatches.
  const ExecComponentInstance* virtualSublayer_ = nullptr;

 private:
  /// Called to build subpatch instances during construction.
  void buildSubpatchInstances(
      const std::shared_ptr<const Patch>& patch,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);

  const PatchID identifier_ = IDInvalid;

  std::shared_ptr<const ExecPatch> execPatch_;

  /// Map of delayed ports that need to be handled manually.
  std::shared_ptr<const PortToDelayedSourceMap> portToDelayedSourceMap_;

  /// Set of backwards connections in the container.
  std::shared_ptr<const BackwardsEdges> backwardsEdges_;

  std::vector<std::shared_ptr<const ExecPatchInstance>> subpatches_;

  /// The static value provider for this container.
  const std::shared_ptr<const IStaticValueProvider> staticValueProvider_;

  /// The set of sublayer identifiers that are direct sublayers of this
  /// container.
  folly::F14FastSet<PatchID> rootSublayerIDs_;

  /// The set of sublayer placeholder. We only support one at the moment, but
  /// want to eventually support multiple.
  folly::F14FastSet<PatchID> sublayerPlaceholderIDs_;
};
} // namespace diamond::engine
