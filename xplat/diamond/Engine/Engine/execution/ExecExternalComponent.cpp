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

#include "ExecExternalComponent.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/graph_generated.h>
#include <folly/MapUtil.h>
#include "../core/IStaticValueProvider.h"
#include "ExecStaticValueProvider.h"

namespace diamond::engine {
ExecExternalComponent::ExecExternalComponent(
    const std::shared_ptr<const ExternalComponent>& component,
    std::shared_ptr<const IStaticValueProvider> staticValueProvider,
    const std::shared_ptr<const BuiltinRegistry>& builtinRegistry)
    : ExecComponent(
          std::make_shared<const Patch>(component->container.patch),
          std::move(staticValueProvider),
          nullptr,
          builtinRegistry) {
  // If we are using component reference reads, then we do not want to handle
  // dependencies here as we will handle them in ExecComposition in the global
  // map.
  if (!preferences::enableComponentReferenceReads2()) {
    // Dependent Components
    const auto& dependencies = component->directDependencies;
    execDependentComponents_.reserve(dependencies.size());
    for (const auto& dependencyPair : dependencies) {
      const auto dependentComponent =
          std::make_shared<const ExternalComponent>(dependencyPair.second);
      const auto dependentValueProvider =
          std::make_shared<ExecStaticValueProvider>(
              dependencyPair.second.container.values);

      auto execExternalComponent =
          std::make_shared<const ExecExternalComponent>(
              dependentComponent, dependentValueProvider, builtinRegistry);
      execExternalComponent->setComponentByPrototypeProvider(
          execExternalComponent);
      execDependentComponents_[dependencyPair.first] =
          std::move(execExternalComponent);
    }
  }
}

const ExecDependentComponentMap& ExecExternalComponent::dependencies(
    void) const {
  return execDependentComponents_;
}

void ExecExternalComponent::setComponentByPrototypeProvider(
    std::shared_ptr<const IExecComponentByPrototypeProvider>
        componentByPrototypeProvider) const {
  assert(
      componentByPrototypeProvider.get() ==
      this); // Should only set itself as the provider

  componentByPrototypeProvider_ = std::move(componentByPrototypeProvider);
}

#pragma mark - IExecComponentByPrototypeProvider

std::shared_ptr<const ExecComponent>
ExecExternalComponent::componentForPrototype(
    const std::string& prototype) const {
  return folly::get_default(execDependentComponents_, prototype);
}
} // namespace diamond::engine
