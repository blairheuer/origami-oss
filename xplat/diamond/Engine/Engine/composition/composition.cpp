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

#include "composition.h"

#include <iostream>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/graph.h>
#include <diamond/utils/dflags.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
void enumerateExternalComponentAndAllDependencies(
    const ExternalComponent& externalComponent,
    std::function<void(const ExternalComponent& externalComponent)> each) {
  each(externalComponent);
  for (const auto& dep : externalComponent.directDependencies) {
    enumerateExternalComponentAndAllDependencies(dep.second, each);
  }
}

void enumerateExternalComponentAndAllDependencies(
    ExternalComponent& externalComponent,
    std::function<void(ExternalComponent& externalComponent)> each) {
  each(externalComponent);
  for (auto& dep : externalComponent.directDependencies) {
    enumerateExternalComponentAndAllDependencies(dep.second, each);
  }
}

Composition::Composition() {
  // Initialize root with an empty graph.
  setRootPatch(std::make_shared<const Patch>());
}

ID Composition::id() const {
  return id_;
}

const std::string& Composition::fileId() const {
  return fileId_;
}

void Composition::setFileId(std::string fileId) {
  fileId_ = std::move(fileId);
}

void Composition::setRootPatch(const Patch& patch) {
  if (*rootPatch_ == patch) {
    return;
  }

  setRootPatch(std::make_shared<const Patch>(patch));
}

void Composition::setRootPatch(Patch&& patch) {
  if (*rootPatch_ == patch) {
    return;
  }

  setRootPatch(std::make_shared<const Patch>(std::move(patch)));
}

void Composition::setRootPatch(std::shared_ptr<const Patch> patch) {
  if (rootPatch_ == patch) {
    return;
  }

  rootPatch_ = std::move(patch);
}

const std::shared_ptr<const Patch>& Composition::rootPatch() const {
  return rootPatch_;
}

void Composition::setComponentSourceUUID(
    ComponentReference::SourceUUID componentSourceUUID) {
  componentSourceUUID_ = std::move(componentSourceUUID);
}

const ComponentReference::SourceUUID& Composition::componentSourceUUID(
    void) const {
  return componentSourceUUID_;
}

const diamond::map<std::string, DesignSystem>& Composition::styleLibrary()
    const {
  return stylesLibrary_;
}

void Composition::setStyleLibrary(
    diamond::map<std::string, DesignSystem> library) {
  stylesLibrary_ = std::move(library);
}

void Composition::setVariableValueItems(
    std::vector<VariableValueItem> valueItems) {
  variableValueItems_ = std::move(valueItems);
}

const std::vector<VariableValueItem>& Composition::getVariableValueItems()
    const {
  return variableValueItems_;
}

void Composition::removeDesignSystem(const std::string& key) {
  stylesLibrary_.erase(key);
}

void Composition::setCreatedAppVersion(std::string appVersion) {
  metadata_.createdWith = std::move(appVersion);
}

void Composition::setLatestAppVersion(std::string appVersion) {
  metadata_.lastUpdatedWith = std::move(appVersion);
}

void Composition::setMetadata(MetadataFile metadata) {
  metadata_ = std::move(metadata);
}

const MetadataFile& Composition::getMetadata() const {
  return metadata_;
}

#pragma mark - Document Components

const diamond::map<std::string, ComponentAndValues>&
Composition::documentComponents(void) const {
  return documentComponents_;
}

void Composition::addOrUpdateDocumentComponent(
    std::string prototype,
    ComponentAndValues component,
    const bool shouldAddValues) {
  if (shouldAddValues) {
    addValues(component.values);
  }

  // Update main local components.
  documentComponents_[std::move(prototype)] = std::move(component);
}

void Composition::setDocumentComponents(
    diamond::map<std::string, ComponentAndValues> documentComponents) {
  for (auto& [prototype, component] : documentComponents) {
    addOrUpdateDocumentComponent(std::move(prototype), std::move(component));
  }
}

void Composition::deleteDocumentComponent(const std::string& prototype) {
  documentComponents_.erase(prototype);
}

#pragma mark - External Components

const diamond::map<std::string, ExternalComponent>&
Composition::externalComponents(void) const {
  return externalComponents_;
}

void Composition::addOrUpdateExternalComponent(
    std::string prototype,
    ExternalComponent externalComponent) {
  enumerateExternalComponentAndAllDependencies(
      externalComponent,
      [&](const ExternalComponent& externalComponent) -> void {
        addValues(externalComponent.container.values);
      });

  // Update main external components.
  externalComponents_[std::move(prototype)] = std::move(externalComponent);
}

void Composition::setExternalComponents(
    diamond::map<std::string, ExternalComponent> externalComponents) {
  for (auto& [prototype, externalComponent] : externalComponents) {
    addOrUpdateExternalComponent(
        std::move(prototype), std::move(externalComponent));
  }
}

void Composition::deleteExternalComponent(const std::string& prototype) {
  externalComponents_.erase(prototype);
}

#pragma mark -

void Composition::addOrUpdateDesignSystem(
    std::string key,
    DesignSystem designSystem) {
  stylesLibrary_[std::move(key)] = std::move(designSystem);
}

folly::F14FastSet<PortID> Composition::setValues(DValueMap newValues) {
  // Set the values, replacing any existing values.
  folly::F14FastSet<PortID> changedPortIDs;
  values_ = std::move(newValues);
  loops_ = convertValueMapToLoopMap(values_);
  for (const auto& pair : values_) {
    changedPortIDs.insert(pair.first);
  }
  return changedPortIDs;
}

folly::F14FastSet<PortID> Composition::addValues(const DValueMap& newValues) {
  // Add to existing values
  folly::F14FastSet<PortID> changedPortIDs;
  for (const auto& pair : newValues) {
    const PortID portID = pair.first;
    const Value& value = pair.second;

    values_[portID] = value;
    loops_[portID] = convertValueToLoop(value, portID);

    changedPortIDs.insert(portID);
  }
  return changedPortIDs;
}

folly::F14FastSet<PortID> Composition::replaceValue(
    const Value& oldValue,
    const Value& newValue) {
  folly::F14FastSet<PortID> changedPortIDs;
  for (auto& pair : values_) {
    if (pair.second == oldValue) {
      pair.second = newValue;
      if (diamond::flags::trackValueSourcePorts()) {
        pair.second.setSourcePortID(pair.first);
      }
      changedPortIDs.insert(pair.first);
    }
  }
  // Note: Static loops can only have one value currently, so we just need to
  // check that value for the oldValue and replace the whole loop with the
  // newValue if matched.
  for (auto& pair : loops_) {
    if (pair.second.at(0) == oldValue) {
      pair.second = convertValueToLoop(newValue, pair.first);
    }
  }
  return changedPortIDs;
}

folly::F14FastSet<PortID> Composition::clearValue(const PortID portID) {
  const size_t eraseCount = values_.erase(portID);
  loops_.erase(portID);

  folly::F14FastSet<PortID> changedPortIDs;
  if (eraseCount) {
    changedPortIDs.insert(portID);
  }
  return changedPortIDs;
}

void Composition::clearValues(void) {
  values_.clear();
  loops_.clear();
}

const DValueMap& Composition::values(void) const {
  return values_;
}

const DLoopMap& Composition::loops(void) const {
  return loops_;
}

const Loop& Composition::readStaticLoopOrDefault(
    const PortID portID,
    const Loop& defaultLoop) const {
  return folly::get_ref_default(loops_, portID, defaultLoop);
}

std::optional<Loop> Composition::readOptionalStaticValue(
    const PortID portID) const {
  return folly::get_optional<std::optional>(loops_, portID);
}
} // namespace diamond::engine
