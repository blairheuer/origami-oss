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

#include <functional>
#include <map>
#include <memory>
#include <vector>

// NOTE: This needs to be included before data_kit but because the name the
// linter might put it below, that's why the extra space separator.
#include <diamond/foundation/wire_editor_generated.h>

#include <diamond/core/map.h>
#include <diamond/foundation/ComponentReference.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/datakit_generated.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Set.h>
#include "../evaluator/evaluation_plan.h"

namespace diamond::engine {
class Composition;

using CompositionPtr = std::shared_ptr<Composition>;

void enumerateExternalComponentAndAllDependencies(
    const ExternalComponent& externalComponent,
    std::function<void(const ExternalComponent& externalComponent)> each);
void enumerateExternalComponentAndAllDependencies(
    ExternalComponent& externalComponent,
    std::function<void(ExternalComponent& externalComponent)> each);

class Composition final {
 public:
  Composition();

  ID id() const;

  const std::string& fileId() const;
  void setFileId(std::string fileId);

  void setRootPatch(const Patch& rootPatch);
  void setRootPatch(Patch&& rootPatch);
  void setRootPatch(std::shared_ptr<const Patch> patch);
  const std::shared_ptr<const Patch>& rootPatch() const;

  void setComponentSourceUUID(
      ComponentReference::SourceUUID componentSourceUUID);
  const ComponentReference::SourceUUID& componentSourceUUID(void) const;

  void setStyleLibrary(diamond::map<std::string, DesignSystem> library);
  const diamond::map<std::string, DesignSystem>& styleLibrary() const;

  void setVariableValueItems(std::vector<VariableValueItem> valueItems);
  const std::vector<VariableValueItem>& getVariableValueItems() const;

  void removeDesignSystem(const std::string& key);
  void addOrUpdateDesignSystem(std::string key, DesignSystem designSystem);

  void setCreatedAppVersion(std::string appVersion);
  void setLatestAppVersion(std::string appVersion);
  void setMetadata(MetadataFile metadata);
  const MetadataFile& getMetadata() const;

  // Document components
  const diamond::map<std::string, ComponentAndValues>& documentComponents(
      void) const;
  void addOrUpdateDocumentComponent(
      std::string prototype,
      ComponentAndValues component,
      const bool shouldAddValues = true);
  void setDocumentComponents(
      diamond::map<std::string, ComponentAndValues> documentComponents);
  void deleteDocumentComponent(const std::string& prototype);

  // External components
  const diamond::map<std::string, ExternalComponent>& externalComponents()
      const;
  void addOrUpdateExternalComponent(
      std::string prototype,
      ExternalComponent component);
  void setExternalComponents(
      diamond::map<std::string, ExternalComponent> externalComponents);
  void deleteExternalComponent(const std::string& prototype);

  /// Sets or adds the values. Returns the set of changed ports.
  folly::F14FastSet<PortID> setValues(DValueMap values);

  /// Adds the values. Returns the set of changed ports.
  folly::F14FastSet<PortID> addValues(const DValueMap& values);

  /// Replaces instances of oldValue with newValue. Returns the set of changed
  /// ports.
  folly::F14FastSet<PortID> replaceValue(
      const Value& oldValue,
      const Value& newValue);

  /// Clears the port. Returns a set with the changed port, if cleared.
  folly::F14FastSet<PortID> clearValue(const PortID portID);

  void clearValues(void);

  const DLoopMap& loops(void) const;
  const DValueMap& values(void) const;

  /// Returns the static loop stored in the composition or the default loop if
  /// none set.
  const Loop& readStaticLoopOrDefault(
      const PortID portID,
      const Loop& defaultLoop) const;

  /// Returns the static value stored in the composition or std::nullopt if none
  /// set.
  std::optional<Loop> readOptionalStaticValue(const PortID portID) const;

 private:
  ID id_;
  MetadataFile metadata_;
  std::string fileId_;
  ComponentReference::SourceUUID componentSourceUUID_;
  diamond::map<std::string, ComponentAndValues> documentComponents_;
  diamond::map<std::string, ExternalComponent> externalComponents_;

  std::shared_ptr<const Patch> rootPatch_;

  DValueMap values_ = {};
  diamond::map<std::string, DesignSystem> stylesLibrary_;
  std::vector<VariableValueItem> variableValueItems_;

  /// Copy of values_ but as loops.
  DLoopMap loops_ = {};
};
} // namespace diamond::engine
