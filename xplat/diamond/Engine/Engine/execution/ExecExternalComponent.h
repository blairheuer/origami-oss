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

#include <folly/container/F14Map.h>
#include "ExecComponent.h"
#include "IExecComponentByPrototypeProvider.h"

namespace diamond::engine {
class BuiltinRegistry;
class ExecExternalComponent;
class IStaticValueProvider;
struct ExternalComponent;
struct Patch;

using ExecDependentComponentMap = folly::
    F14FastMap<std::string, std::shared_ptr<const ExecExternalComponent>>;

/// Computed execution main of an external component.
class ExecExternalComponent final : public ExecComponent,
                                    public IExecComponentByPrototypeProvider {
 public:
  ExecExternalComponent(
      const std::shared_ptr<const ExternalComponent>& component,
      std::shared_ptr<const IStaticValueProvider> staticValueProvider,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);
  ~ExecExternalComponent() = default;
  /// Returns a map of the external component dependencies.
  const ExecDependentComponentMap& dependencies(void) const;

  /// Sets the component main provider, but should only be called with itself.
  void setComponentByPrototypeProvider(
      std::shared_ptr<const IExecComponentByPrototypeProvider>
          componentByPrototypeProvider) const;

#pragma mark - IExecComponentByPrototypeProvider

  std::shared_ptr<const ExecComponent> componentForPrototype(
      const std::string& prototype) const override;

#pragma mark -

 private:
  ExecDependentComponentMap execDependentComponents_;
};
} // namespace diamond::engine
