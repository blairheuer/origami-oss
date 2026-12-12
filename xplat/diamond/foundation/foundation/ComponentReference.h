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

#include <dflatbuffers/flatbuffers.h>
#include <diamond/foundation/UUID.h>

#include <string>

namespace diamond::engine {

// Forward declarations for Flatbuffers friend functions.
struct ComponentReferenceF;
struct ComponentReferenceMainUUIDF;
struct ComponentReferenceSourceUUIDF;
struct ComponentReferenceVersionUUIDF;

/// Uniquely references a component main or instance.
class ComponentReference final {
 public:
  // Forward declaration of nested classes defined at further down inside class.
  class MainUUID;
  class SourceUUID;
  class VersionUUID;

  ComponentReference() = default;
  ComponentReference(
      MainUUID mainUUID,
      SourceUUID sourceUUID,
      VersionUUID versionUUID,
      std::string legacyPrototype);
  ~ComponentReference() = default;

  /// Returns the mainUUID which is the unique identifier generated when this
  /// component was created.
  const MainUUID& mainUUID(void) const;

  /// Returns the sourceUUID which is the document from which this component
  /// originated.
  const SourceUUID& sourceUUID(void) const;

  /// Returns the versionUUID which is generated every time a component is
  /// mutated.
  const VersionUUID& versionUUID(void) const;

  /// Returns the legacy prototype, if any, that used to refer to this
  /// component.
  const std::string& legacyPrototype(void) const;

#pragma mark - Classifications

  /// Returns whether the component reference is empty.
  bool isEmpty(void) const;

  /// Returns whether this is valid for a component main references.
  bool isValidComponentMainReference(void) const;

  /// Returns whether the component reference refers to document component main.
  bool isDocumentComponentMain(void) const;

  /// Returns whether the component reference refers to document component
  /// instance.
  bool isDocumentComponentInstance(void) const;

  /// Returns whether this is a document component instance for the given
  /// document component main.
  bool isInstanceForDocumentComponentMain(const ComponentReference& main) const;

  /// Returns whether the component reference refers to an external component
  /// main or instance (as these are the same).
  bool isExternalComponent(void) const;

  /// Returns whether this is an external component instance for the given
  /// external component main. Note that this basically checks that they are
  /// equal, but we don't need to encode that everywhere.
  bool isInstanceForExternalComponentMain(const ComponentReference& main) const;

  /// Returns whether this is the same external component main as the given
  /// external component main. Note that this checks if they are the same,
  /// just ignoring the version.
  bool isSameExternalComponentMain(const ComponentReference& main) const;

#pragma mark - Helpers

  /// Returns an empty component reference.
  static ComponentReference empty(void);

  /// Returns a description of the component reference.
  std::string description(void) const;

  auto operator<=>(const ComponentReference&) const = default;

#pragma mark - Flatbuffers

  // Allow Flatbuffers pack/unpack access to private members.
  friend ComponentReference unpack(const ComponentReferenceF* object);
  friend dflatbuffers::Offset<ComponentReferenceF> pack(
      dflatbuffers::FlatBufferBuilder& _fbb,
      const ComponentReference& object);

#pragma mark - UUID Classes

  // Subclass specifically for the mainUUID.
  class MainUUID final : public UUIDBase<MainUUID> {
   public:
    explicit MainUUID(std::string uuid) : UUIDBase<MainUUID>(std::move(uuid)) {}
    MainUUID() = default;
    ~MainUUID() = default;

    // Allow Flatbuffers pack/unpack access to private members.
    // Has to be specified on derived class explicitly.
    friend MainUUID unpack(const ComponentReferenceMainUUIDF* object);
    friend dflatbuffers::Offset<ComponentReferenceMainUUIDF> pack(
        dflatbuffers::FlatBufferBuilder& _fbb,
        const MainUUID& object);
  };

  // Subclass specifically for the sourceUUID.
  class SourceUUID final : public UUIDBase<SourceUUID> {
   public:
    explicit SourceUUID(std::string uuid)
        : UUIDBase<SourceUUID>(std::move(uuid)) {}
    SourceUUID() = default;
    ~SourceUUID() = default;

    // Allow Flatbuffers pack/unpack access to private members.
    // Has to be specified on derived class explicitly.
    friend SourceUUID unpack(const ComponentReferenceSourceUUIDF* object);
    friend dflatbuffers::Offset<ComponentReferenceSourceUUIDF> pack(
        dflatbuffers::FlatBufferBuilder& _fbb,
        const SourceUUID& object);
  };

  // Subclass specifically for the versionUUID.
  class VersionUUID final : public UUIDBase<VersionUUID> {
   public:
    explicit VersionUUID(std::string uuid)
        : UUIDBase<VersionUUID>(std::move(uuid)) {}
    VersionUUID() = default;
    ~VersionUUID() = default;

    // Allow Flatbuffers pack/unpack access to private members.
    // Has to be specified on derived class explicitly.
    friend VersionUUID unpack(const ComponentReferenceVersionUUIDF* object);
    friend dflatbuffers::Offset<ComponentReferenceVersionUUIDF> pack(
        dflatbuffers::FlatBufferBuilder& _fbb,
        const VersionUUID& object);
  };

#pragma mark -

 private:
  MainUUID mainUUID_;
  SourceUUID sourceUUID_;
  VersionUUID versionUUID_;
  std::string legacyPrototype_;
};

} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::ComponentReference> {
  size_t operator()(
      const diamond::engine::ComponentReference& componentReference) const;
};

template <>
struct hash<diamond::engine::ComponentReference::MainUUID> {
  size_t operator()(
      const diamond::engine::ComponentReference::MainUUID& uuid) const;
};

template <>
struct hash<diamond::engine::ComponentReference::SourceUUID> {
  size_t operator()(
      const diamond::engine::ComponentReference::SourceUUID& uuid) const;
};

template <>
struct hash<diamond::engine::ComponentReference::VersionUUID> {
  size_t operator()(
      const diamond::engine::ComponentReference::VersionUUID& uuid) const;
};
} // namespace std
