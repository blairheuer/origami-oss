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

#include "ComponentReference.h"

#include <diamond/utils/hash.h>
#include <diamond/uuid/uuid.h>

namespace diamond::engine {

ComponentReference::ComponentReference(
    MainUUID mainUUID,
    SourceUUID sourceUUID,
    VersionUUID versionUUID,
    std::string legacyPrototype)
    : mainUUID_(std::move(mainUUID)),
      sourceUUID_(std::move(sourceUUID)),
      versionUUID_(std::move(versionUUID)),
      legacyPrototype_(std::move(legacyPrototype)) {}

const ComponentReference::MainUUID& ComponentReference::mainUUID(void) const {
  return mainUUID_;
}

const ComponentReference::SourceUUID& ComponentReference::sourceUUID(
    void) const {
  return sourceUUID_;
}

const ComponentReference::VersionUUID& ComponentReference::versionUUID(
    void) const {
  return versionUUID_;
}

const std::string& ComponentReference::legacyPrototype(void) const {
  return legacyPrototype_;
}

#pragma mark - Classifications

bool ComponentReference::isEmpty(void) const {
  return mainUUID_.isEmpty() && sourceUUID_.isEmpty() &&
      versionUUID_.isEmpty() && legacyPrototype_.empty();
}

bool ComponentReference::isValidComponentMainReference(void) const {
  // We only must have a mainUUID to be valid.
  // SourceUUID and VersionUUID will be empty for document components.
  return !mainUUID_.isEmpty();
}

bool ComponentReference::isDocumentComponentMain(void) const {
  // Has a mainUUID and versionUUID but sourceUUID is empty because it is the
  // current document.
  return !mainUUID_.isEmpty() && sourceUUID_.isEmpty() &&
      !versionUUID_.isEmpty();
}

bool ComponentReference::isDocumentComponentInstance(void) const {
  // Has a mainUUID but sourceUUID and versionUUID are empty because it refers
  // to main in current document.
  return !mainUUID_.isEmpty() && sourceUUID_.isEmpty() &&
      versionUUID_.isEmpty();
}

bool ComponentReference::isInstanceForDocumentComponentMain(
    const ComponentReference& main) const {
  // This is an instance, that is a main, and the mainUUIDs match.
  return isDocumentComponentInstance() && main.isDocumentComponentMain() &&
      mainUUID_ == main.mainUUID_;
}

bool ComponentReference::isExternalComponent(void) const {
  // Has all UUIDs specified because it refers to a very specific component not
  // from this document.
  return !mainUUID_.isEmpty() && !sourceUUID_.isEmpty() &&
      !versionUUID_.isEmpty();
}

bool ComponentReference::isInstanceForExternalComponentMain(
    const ComponentReference& main) const {
  // This is an external component, that is an external component (implies not
  // nil), and they are equal (ignoring legacy prototype).
  return isExternalComponent() && main.isExternalComponent() &&
      mainUUID_ == main.mainUUID_ && sourceUUID_ == main.sourceUUID_ &&
      versionUUID_ == main.versionUUID_;
}

bool ComponentReference::isSameExternalComponentMain(
    const ComponentReference& main) const {
  // This is an external component, that is an external component (implies not
  // nil), and they are equal (ignoring version and legacy prototype).
  return isExternalComponent() && main.isExternalComponent() &&
      mainUUID_ == main.mainUUID_ && sourceUUID_ == main.sourceUUID_;
}

#pragma mark - Helpers

ComponentReference ComponentReference::empty(void) {
  return ComponentReference(
      MainUUID::empty(), SourceUUID::empty(), VersionUUID::empty(), "");
}

std::string ComponentReference::description(void) const {
  return std::string("ComponentReference<") +
      "MainUUID:" + static_cast<std::string>(mainUUID_) + ", " +
      "SourceUUID:" + static_cast<std::string>(sourceUUID_) + ", " +
      "VersionUUID:" + static_cast<std::string>(versionUUID_) + ", " +
      "LegacyPrototype:" + legacyPrototype_ + ">";
}

} // namespace diamond::engine

size_t std::hash<diamond::engine::ComponentReference>::operator()(
    const diamond::engine::ComponentReference& componentReference) const {
  size_t seed = 0;
  diamond::hash_combine(seed, componentReference.mainUUID());
  diamond::hash_combine(seed, componentReference.sourceUUID());
  diamond::hash_combine(seed, componentReference.versionUUID());
  diamond::hash_combine(seed, componentReference.legacyPrototype());
  return seed;
}

size_t std::hash<diamond::engine::ComponentReference::MainUUID>::operator()(
    const diamond::engine::ComponentReference::MainUUID& uuid) const {
  size_t seed = 0;
  diamond::hash_combine(seed, static_cast<const std::string&>(uuid));
  return seed;
}

size_t std::hash<diamond::engine::ComponentReference::SourceUUID>::operator()(
    const diamond::engine::ComponentReference::SourceUUID& uuid) const {
  size_t seed = 0;
  diamond::hash_combine(seed, static_cast<const std::string&>(uuid));
  return seed;
}

size_t std::hash<diamond::engine::ComponentReference::VersionUUID>::operator()(
    const diamond::engine::ComponentReference::VersionUUID& uuid) const {
  size_t seed = 0;
  diamond::hash_combine(seed, static_cast<const std::string&>(uuid));
  return seed;
}
