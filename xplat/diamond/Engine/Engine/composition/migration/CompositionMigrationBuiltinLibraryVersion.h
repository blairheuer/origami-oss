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
#include <memory>
#include <vector>

#include <diamond/foundation/array.h>
#include <diamond/foundation/builtins_generated.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/unstructured.h>
#include <folly/container/F14Map-fwd.h>

#define LOG_REPLACEMENTS 0

namespace diamond::engine {

class Composition;
class CompositionMigrationBuiltinLibraryVersionTest;
struct Patch;
struct Port;

/**
 Checks that all builtins match the version in the patch library and will
 replace them with the patch library version if they do not.
 */
class CompositionMigrationBuiltinLibraryVersion final {
 public:
  static bool migrate(const std::shared_ptr<Composition>& composition);

 private:
  friend class CompositionMigrationBuiltinLibraryVersionTest;

  /// Helper that determines whether to consider this patch for migration.
  /// Access in tests via CompositionMigrationBuiltinLibraryVersionTest.
  static bool _shouldLookForLibraryPatchForPatch(const Patch& patch);

  /// Helper to return the library patch to use for migrating the given patch.
  /// Access in tests via CompositionMigrationBuiltinLibraryVersionTest.
  static const Patch* _libraryPatchForPatch(
      const Patch& patch,
      const folly::F14FastMap<Builtin, std::vector<Patch>>&
          builtinToPatchesMap);

  /// Helper to migrate editor data on a patch to match the editor data on the
  /// library version of that patch. Note that the editor data on the patches
  /// are stored in Unstructured::Map and we leave it that way since there are a
  /// lot of keys that the engine has no idea about and we would lose if we
  /// converted to PatchEditorData.
  static void _migrateEditorDataToLibraryEditorData(
      Unstructured::Map& editorData,
      const Unstructured::Map& libraryEditorData);

  /// Helper to migrate old ports in the patch to new ports in the library. This
  /// takes in either inputs or outputs and will update the oldPorts array with
  /// the migrated ports, if any changes needed to happen. This follows logic to
  /// try to preserve existing ports in various edge cases.
  static void _migratePortsToLibraryPorts(
      Array<Port>& oldPorts,
      const Array<Port>& newPorts,
      const bool allowUntaggedPorts,
      const bool treatAllPortsAsUntagged);

  /// Helper to migrate a patch to match the library version of that patch.
  static void _migratePatchToLibraryPatch(
      Patch& patch,
      const Patch& libraryPatch);
};

#if LOG_REPLACEMENTS

struct _ReplacementKey {
  Builtin fromBuiltin;
  std::string fromPrototype;
  Type fromType;
  Subtype fromSubtype;
  Builtin toBuiltin;
  std::string toPrototype;
  Type toType;
  Subtype toSubtype;

  bool operator==(const _ReplacementKey& other) const {
    return fromBuiltin == other.fromBuiltin &&
        fromPrototype == other.fromPrototype && fromType == other.fromType &&
        fromSubtype == other.fromSubtype && toBuiltin == other.toBuiltin &&
        toPrototype == other.toPrototype && toType == other.toType &&
        toSubtype == other.toSubtype;
  }

  bool operator!=(const _ReplacementKey& other) const {
    return !(*this == other);
  }
};

#endif

} // namespace diamond::engine

#if LOG_REPLACEMENTS

namespace std {
template <>
struct hash<diamond::engine::_ReplacementKey> {
  size_t operator()(const diamond::engine::_ReplacementKey& key) const;
};
} // namespace std

#endif
