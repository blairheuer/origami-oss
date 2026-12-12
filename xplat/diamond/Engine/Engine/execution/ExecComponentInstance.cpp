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

#include "ExecComponentInstance.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/graph.h>
#include "IExecComponentByPrototypeProvider.h"
#include "IExecComponentByReferenceProvider.h"

namespace diamond::engine {
ExecComponentInstance::ExecComponentInstance(
    const ExecPatch& instance,
    std::string prototype,
    ComponentReference componentReference)
    : ExecPatchInstance(instance),
      prototype_(std::move(prototype)),
      componentReference_(std::move(componentReference)) {}

const ExecBuiltinInstance* ExecComponentInstance::asBuiltinInstance(
    void) const {
  return nullptr;
}

const ExecComponentInstance* ExecComponentInstance::asComponentInstance(
    void) const {
  return this;
}

std::shared_ptr<const ExecComponent> ExecComponentInstance::mainExecComponent(
    const IExecComponentByPrototypeProvider* const componentByPrototypeProvider,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider) const {
  // Try to grab latest component main from provider, if any.
  std::shared_ptr<const ExecComponent> mainExecComponent = nullptr;
  if (preferences::enableComponentReferenceReads2()) {
    if (compositionComponentByReferenceProvider != nullptr) {
      mainExecComponent =
          compositionComponentByReferenceProvider->componentForReference(
              componentReference_);
      if (mainExecComponent != nullptr) {
        // Copies into a weak pointer for storage
        mainExecComponent_ = mainExecComponent;
      } else {
        // These should be built in an order that mains should exist before
        // referenced.
        DEReportMustFix("Component main should already exist for instance.");
      }
    }
  } else {
    if (componentByPrototypeProvider != nullptr) {
      mainExecComponent =
          componentByPrototypeProvider->componentForPrototype(prototype_);
      if (mainExecComponent != nullptr) {
        // Copies into a weak pointer for storage
        mainExecComponent_ = mainExecComponent;
      } else {
        // These should be built in an order that mains should exist before
        // referenced.
        DEReportMustFix("Component main should already exist for instance.");
      }
    }
  }

  // Try to grab from the weak pointer.
  if (mainExecComponent == nullptr) {
    mainExecComponent = mainExecComponent_.lock();
  }

  return mainExecComponent;
}

const std::string& ExecComponentInstance::prototype(void) const {
  return prototype_;
}

const ComponentReference& ExecComponentInstance::componentReference(
    void) const {
  return componentReference_;
}
} // namespace diamond::engine
