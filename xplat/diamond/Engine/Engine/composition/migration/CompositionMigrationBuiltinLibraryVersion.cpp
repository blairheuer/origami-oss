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

#include "CompositionMigrationBuiltinLibraryVersion.h"

#include <mutex>

#include <Engine/core/builtins.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/type_info_helpers.h>
#include <diamond/utils/hash.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Map.h>
#include "CompositionMigrationUtils.h"

namespace diamond::engine {

/// Allows skipping checks on certain types of patches that we either
/// know do not need upgrading or do not know how to upgrade.
bool CompositionMigrationBuiltinLibraryVersion::
    _shouldLookForLibraryPatchForPatch(const Patch& patch) {
  // Avoid some builtins.
  switch (patch.builtin) {
    case Builtin::SPLITTER:
      // Splitters are used with various prototypes as a simple patch to add or
      // wire things up in a certain way, so these will not match on prototype,
      // but they also don't need upgrade, so we can just ignore them all.
      return false;
    case Builtin::COMBINER:
    case Builtin::COMBINER_BASIC:
      // These are all deprecated, but still have patches to represent them, but
      // we will never update them, so just ignore them.
      return false;
    case Builtin::VARIABLE_BROADCASTER:
    case Builtin::VARIABLE_RECEIVER:
    case Builtin::INVALID_VARIANTS:
    case Builtin::IGNORED_VARIANTS:
      // These are all deprecated and no longer have patches that represent
      // them, so we can just leave them as is and ignore them.
      return false;
    default:
      // No reason to skip this patch based on the builtin, so keep going in
      // case we have any more checks below.
      break;
  }

  // No reason to skip this patch.
  return true;
}

/// The information to use to lookup the right patch to upgrade to.
struct _PatchUpgradeInfo {
  Builtin builtin;
  std::string prototype;
  TypeInfo typeInfo;
};

static const _PatchUpgradeInfo _patchUpgradeInfoForPatch(const Patch& patch) {
  // By default, we use the information on the patch.
  _PatchUpgradeInfo result = {
      .builtin = patch.builtin,
      .prototype = patch.prototype,
      .typeInfo = typeInfoForPatch(patch),
  };

  // Adjust the builtin if necessary.
  if (result.builtin == Builtin::SPLITTER &&
      result.prototype == "builtin.comment") {
    // Some old copies of comment show up as splitters.
    result.builtin = Builtin::COMMENT;
  }

  // Adjust the prototype, if necessary,
  {
    static std::string builtinTouchesPrototype = "builtin.touches";
    if (result.builtin == Builtin::TOUCHES &&
        result.prototype == "builtin.trackpad") {
      // Some very old Touches patches have the Touches builtin but the Trackpad
      // prototype, so make sure to use the Touches prototype so that they are
      // upgraded correctly.
      result.prototype = builtinTouchesPrototype;
    } else {
      static std::once_flag t;
      static folly::F14FastMap<std::string, std::string> replacements;
      std::call_once(t, [&]() {
        replacements = {
            {"builtin.image", "builtin.layer.image"},
            {"builtin.layer.yoga", "builtin.layer.layer"},
            {"origami.stopwatch", "builtin.stopwatch"},
        };
      });
      if (auto it = replacements.find(result.prototype);
          it != replacements.end()) {
        result.prototype = it->second;
      }
    }
  }

  // Adjust the type info, if necessary.
  if ((result.typeInfo.type == Type::FLOAT ||
       result.typeInfo.type == Type::VEC2) &&
      ((result.builtin == Builtin::MAKE_VEC2 &&
        result.prototype == "builtin.point") ||
       (result.builtin == Builtin::GET_VEC2 &&
        result.prototype == "builtin.getPoint"))) {
    // If we have a Float Get/Make Point patch then upgrade to Dimension.
    result.typeInfo = {Type::DIMENSION_VEC2};
  }

  return result;
}

const Patch* CompositionMigrationBuiltinLibraryVersion::_libraryPatchForPatch(
    const Patch& patch,
    const folly::F14FastMap<Builtin, std::vector<Patch>>& builtinToPatchesMap) {
  const auto upgrade = _patchUpgradeInfoForPatch(patch);

  // Find the library patch(es) for this builtin from the registry.
  static std::vector<Patch> emptyLibraryPatches;
  const auto& libraryPatches = folly::get_ref_default(
      builtinToPatchesMap, upgrade.builtin, emptyLibraryPatches);
  if (libraryPatches.empty()) {
    DEReportWarning(
        "No library patches found for patch. (builtin=%lu, prototype=%s, type=%s, subtype=%s)",
        upgrade.builtin,
        upgrade.prototype.c_str(),
        EnumNameType(upgrade.typeInfo.type),
        typeInfoSubtypeName(upgrade.typeInfo, "None").c_str());
    return nullptr;
  }

  // If there is only one possibly library patch, assume it is a match. It is
  // possible that the ports have changed and thus the type variance has
  // changed and we won't be able to match based on type.
  if (libraryPatches.size() == 1) {
    return &libraryPatches.front();
  }

  // Find the library patch that matches the type/subtype of the patch.
  for (const auto& libraryPatch : libraryPatches) {
    if (libraryPatch.prototype == upgrade.prototype) {
      const auto libraryTypeInfo = typeInfoForPatch(libraryPatch);
      if (upgrade.typeInfo.type == libraryTypeInfo.type &&
          upgrade.typeInfo.subtype == libraryTypeInfo.subtype) {
        return &libraryPatch;
      }
    }
  }

  // Some cases we have multiple because we insert "fake" layers to trigger
  // things like file select. In these cases, we should still be able to find a
  // valid builtin to upgrade to.
  if (isLayerBuiltin(patch.builtin)) {
    // Ok, so this is a layer. We don't really have type variant layers so if we
    // got to this path it's likely a case of a "fake" layer and we can just
    // select the first library main.
    return &(libraryPatches.front());
  }

  DEReportWarning(
      "No library patch found for patch. (builtin=%lu, prototype=%s, type=%s, subtype=%s)",
      upgrade.builtin,
      upgrade.prototype.c_str(),
      EnumNameType(upgrade.typeInfo.type),
      typeInfoSubtypeName(upgrade.typeInfo, "None").c_str());
  return nullptr;
}

static void _migratePortCountInEditorDataToLibraryEditorData(
    Unstructured::Map& editorData,
    const Unstructured::Map& libraryEditorData,
    const std::string& key) {
  // This should only be called with the input or output count key.
  assert(
      key == kPatchEditorDataKeyInputCount ||
      key == kPatchEditorDataKeyOutputCount);

  const auto libraryIt = libraryEditorData.find(key);
  const PatchEditorDataVariablePortCount portCount =
      libraryIt != libraryEditorData.end()
      ? PatchEditorDataVariablePortCount::fromMap(libraryIt->second.asMap())
      : PatchEditorDataVariablePortCount{};

  if (!portCount.empty()) {
    editorData[key] = static_cast<Unstructured::Map>(portCount);
  } else {
    editorData.erase(key);
  }
}

// NOTE: This is meant to be similar to -[DEPatchModel upgradeEditorData:] but
// only handles builtins whereas that handles some editor data for components,
// too.
void CompositionMigrationBuiltinLibraryVersion::
    _migrateEditorDataToLibraryEditorData(
        Unstructured::Map& editorData,
        const Unstructured::Map& libraryEditorData) {
  // Handles keeping empty if both empty.
  if (editorData == libraryEditorData) {
    return;
  }

  // This is tricky because we cannot just go to/from PatchEditorData as that
  // does not know about the majority of things stored.

  // Update input and output counts.
  _migratePortCountInEditorDataToLibraryEditorData(
      editorData, libraryEditorData, kPatchEditorDataKeyInputCount);
  _migratePortCountInEditorDataToLibraryEditorData(
      editorData, libraryEditorData, kPatchEditorDataKeyOutputCount);

  // Always overwrite the library info with what was in the library.
  {
    const auto libraryIt =
        libraryEditorData.find(kPatchEditorDataKeyLibraryInfo);

    Unstructured::Map libraryInfo = libraryIt != libraryEditorData.end()
        ? libraryIt->second.asMap()
        : Unstructured::emptyMap();

    if (!libraryInfo.empty()) {
      editorData[kPatchEditorDataKeyLibraryInfo] = std::move(libraryInfo);
    } else {
      editorData.erase(kPatchEditorDataKeyLibraryInfo);
    }
  }

  // Update Javascript API Version
  {
    const auto libraryIt =
        libraryEditorData.find(kPatchEditorDataKeyJavascriptAPIVersion);

    const Integer javascriptAPIVersion = libraryIt != libraryEditorData.end()
        ? libraryIt->second.asInteger()
        : 0;

    if (javascriptAPIVersion > 0) {
      editorData[kPatchEditorDataKeyJavascriptAPIVersion] =
          javascriptAPIVersion;
    } else {
      editorData.erase(kPatchEditorDataKeyJavascriptAPIVersion);
    }
  }

  // Update Variable Scope
  {
    const auto libraryIt =
        libraryEditorData.find(kPatchEditorDataKeyVariableScope);

    const PatchEditorDataVariableScope variableScope =
        libraryIt != libraryEditorData.end()
        ? static_cast<PatchEditorDataVariableScope>(
              libraryIt->second.asInteger())
        : PatchEditorDataVariableScope::Local;

    if (variableScope != PatchEditorDataVariableScope::Local) {
      editorData[kPatchEditorDataKeyVariableScope] =
          static_cast<Integer>(variableScope);
    } else {
      editorData.erase(kPatchEditorDataKeyVariableScope);
    }
  }
}

// Helper to prepend port category to name for matching.
static std::string _portNameAndCategory(const Port& port) {
  return PortEditorData::fromMap(port.editorData).category + port.name;
}

// Function to find changed port identifiers after upgrade using tag and name
static folly::F14FastMap<PortID, PortID>
_findChangedPortIdentifiersAfterUpgradeUsingTagAndName(
    const Array<Port>& oldPorts,
    const Array<Port>& newPorts) {
  folly::F14FastMap<PortID, PortID> mapFromOldToNewIdentifiers;
  mapFromOldToNewIdentifiers.reserve(oldPorts.size());

  // Build up some lookups/vectors for the rest of the processing.
  folly::F14FastMap<PortID, std::vector<Port>> possiblePortsByTag;
  possiblePortsByTag.reserve(oldPorts.size());
  folly::F14FastMap<std::string, std::vector<Port>> possiblePortsByName;
  possiblePortsByName.reserve(oldPorts.size());
  for (const auto& port : oldPorts) {
    // Find tagged ports in old
    if (port.tag != IDInvalid) {
      possiblePortsByTag[port.tag].push_back(port);
    }

    // Find ports by category and name.
    possiblePortsByName[_portNameAndCategory(port)].push_back(port);
  }

  for (const auto& newPort : newPorts) {
    Port const* oldPort = nullptr;

    // See if we can find a match with the tag.
    if (newPort.tag != IDInvalid) {
      if (auto it = possiblePortsByTag.find(newPort.tag);
          it != possiblePortsByTag.end()) {
        if (it->second.size() == 1) {
          // If there is only one old port with that tag, assume it is the same.
          oldPort = &it->second.front();
        } else {
          // If there are multiple ports with that tag, then find the first that
          // matches the name.
          for (const auto& possiblePort : it->second) {
            if (possiblePort.name == newPort.name) {
              oldPort = &possiblePort;
              break;
            }
          }
        }
      }
    }

    // If we couldn't find the port by its tag, try the name.
    if (!oldPort && !possiblePortsByName.empty()) {
      const std::string key = _portNameAndCategory(newPort);
      if (auto it = possiblePortsByName.find(key);
          it != possiblePortsByName.end()) {
        if (it->second.size() == 1) {
          // If there is only one old port with that name, assume it is the
          // same.
          oldPort = &it->second.front();
        } else {
          // If there are multiple ports with that name, then find the first
          // that matches the tag.
          for (const auto& possiblePort : it->second) {
            if (possiblePort.tag == newPort.tag) {
              oldPort = &possiblePort;
              break;
            }
          }
        }
      }
    }

    if (oldPort) {
      mapFromOldToNewIdentifiers[oldPort->identifier] = newPort.identifier;
    }
  }
  return mapFromOldToNewIdentifiers;
}

// NOTE: This is meant to mirror +[DEPatchModel
// _upgradePortArray:withPorts:identifierMap:allowUntagged:treatAllPortsAsUntagged:].
void CompositionMigrationBuiltinLibraryVersion::_migratePortsToLibraryPorts(
    Array<Port>& oldPorts,
    const Array<Port>& newPorts,
    const bool allowUntaggedPorts,
    const bool treatAllPortsAsUntagged) {
  // Find changed port identifiers after upgrade using tag and name.
  const auto oldToNewPortIdentifiers =
      _findChangedPortIdentifiersAfterUpgradeUsingTagAndName(
          oldPorts, newPorts);

  // Build up some lookups/vectors for the rest of the processing.
  folly::F14FastMap<PortID, Port> newPortIdToOldPort;
  newPortIdToOldPort.reserve(newPorts.size());
  std::vector<Port> nonTaggedOldMutablePorts;
  nonTaggedOldMutablePorts.reserve(oldPorts.size());
  std::vector<Port> autoPropPorts;
  autoPropPorts.reserve(oldPorts.size());
  for (const auto& oldPort : oldPorts) {
    // Invert the lookup so it is from New -> Old
    if (auto it = oldToNewPortIdentifiers.find(oldPort.identifier);
        it != oldToNewPortIdentifiers.end()) {
      newPortIdToOldPort[it->second] = oldPort;
    }

    // If we have a patch with variable ports, currently require them to be at
    // the end. We can upgrade them by upgrading the fixed (tagged) ports then
    // appending these at the end.
    if (treatAllPortsAsUntagged || oldPort.tag == IDInvalid) {
      nonTaggedOldMutablePorts.push_back(oldPort);
    }

    // We want to keep any auto-prop ports and just add them back at the end.
    if (PortEditorData::fromMap(oldPort.editorData).virtualSublayerAutoProp) {
      autoPropPorts.push_back(oldPort);
    }
  }

  std::vector<Port> upgradedPorts;
  for (const auto& newPort : newPorts) {
    if (const auto oldPortIt = newPortIdToOldPort.find(newPort.identifier);
        oldPortIt != newPortIdToOldPort.end()) {
      // If we found this port we should remove it from the untagged old ports
      // and auto prop ports, otherwise we might add this port twice.
      if (auto it = std::find(
              nonTaggedOldMutablePorts.begin(),
              nonTaggedOldMutablePorts.end(),
              oldPortIt->second);
          it != nonTaggedOldMutablePorts.end()) {
        nonTaggedOldMutablePorts.erase(it);
      }
      if (auto it = std::find(
              autoPropPorts.begin(), autoPropPorts.end(), oldPortIt->second);
          it != autoPropPorts.end()) {
        autoPropPorts.erase(it);
      }

      // Store upgraded port keeping old identifier.
      Port upgradedPort = newPort;
      upgradedPort.identifier = oldPortIt->second.identifier;
      upgradedPorts.emplace_back(std::move(upgradedPort));
    } else if (allowUntaggedPorts && newPort.tag == IDInvalid) {
      // This new port is untagged. For patches with a variable number of
      // ports, the variable ports are untagged. In those cases, we always
      // take the old untagged ports and throw away the new untagged ports
      continue;
    } else {
      // Otherwise, this port is new with no old port equivalent, so just add.
      upgradedPorts.push_back(newPort);
    }
  }

  // Add all the untagged ports to the end if allowed.
  if (allowUntaggedPorts && !nonTaggedOldMutablePorts.empty()) {
    upgradedPorts.insert(
        upgradedPorts.end(),
        nonTaggedOldMutablePorts.begin(),
        nonTaggedOldMutablePorts.end());
  }

  // Add all the auto prop ports to the end.
  if (!autoPropPorts.empty()) {
    upgradedPorts.insert(
        upgradedPorts.end(), autoPropPorts.begin(), autoPropPorts.end());
  }

  // Overwrite the old ports with the upgraded ports if changed.
  if (oldPorts != upgradedPorts) {
    oldPorts = Array<Port>(std::move(upgradedPorts));
  }
}

void CompositionMigrationBuiltinLibraryVersion::_migratePatchToLibraryPatch(
    Patch& patch,
    const Patch& libraryPatch) {
  // Migrate editor data, which is stored as Unstructured::Map.
  _migrateEditorDataToLibraryEditorData(
      patch.editorData, libraryPatch.editorData);

  // We do not update ports on Javascript patches as these are defined by the
  // associated Javascript file.
  if (!isJavascriptBuiltin(patch.builtin)) {
    // Untagged ports are considered to be variable ports and are stuck on the
    // end. Some patches with variable ports (e.g. Option Switch) have tags on
    // some variable ports and must ignore these tags.
    const bool treatAllPortsAsUntagged =
        patch.prototype == "builtin.indexSwitch";
    const auto libraryPatchEditorData =
        PatchEditorData::fromMap(libraryPatch.editorData);

    _migratePortsToLibraryPorts(
        patch.inputs,
        libraryPatch.inputs,
        !libraryPatchEditorData.variableInputCount.empty(),
        treatAllPortsAsUntagged);
    _migratePortsToLibraryPorts(
        patch.outputs,
        libraryPatch.outputs,
        !libraryPatchEditorData.variableOutputCount.empty(),
        treatAllPortsAsUntagged);
  }
}

#if LOG_REPLACEMENTS

static void logReplacementKey(const Patch& patch, const Patch& libraryPatch) {
  static folly::F14FastSet<_ReplacementKey> replacements;

  const TypeInfo fromTypeInfo = typeInfoForPatch(patch);
  const TypeInfo toTypeInfo = typeInfoForPatch(libraryPatch);
  _ReplacementKey replacementKey = _ReplacementKey{
      .fromBuiltin = patch.builtin,
      .fromPrototype = patch.prototype,
      .fromType = fromTypeInfo.type,
      .fromSubtype = fromTypeInfo.subtype,
      .toBuiltin = libraryPatch.builtin,
      .toPrototype = libraryPatch.prototype,
      .toType = toTypeInfo.type,
      .toSubtype = toTypeInfo.subtype,
  };

  if (!replacements.contains(replacementKey)) {
    DEReportWarning(
        // NOTE: Uncomment the following two lines and comment out the third if
        // you want a more readable version. The other version is good for
        // pasting into a spreadsheet.
        //"Will upgrade patch. (FROM: builtin=%lu, prototype=%s, type=%s,
        // subtype=%s; TO: builtin=%lu, prototype=%s, type=%s, subtype=%s)",
        "Will upgrade patch: %lu\t%s\t%s\t%s\t%lu\t%s\t%s\t%s",
        replacementKey.fromBuiltin,
        replacementKey.fromPrototype.c_str(),
        EnumNameType(fromTypeInfo.type),
        typeInfoSubtypeName(fromTypeInfo, "None").c_str(),
        replacementKey.toBuiltin,
        replacementKey.toPrototype.c_str(),
        EnumNameType(toTypeInfo.type),
        typeInfoSubtypeName(toTypeInfo, "None").c_str());
    replacements.emplace(replacementKey);
  }
}

#endif

bool CompositionMigrationBuiltinLibraryVersion::migrate(
    const std::shared_ptr<Composition>& composition) {
  // If the preference is disabled, we will do this in Objective-C and should
  // skip here.
  if (!preferences::xplatMigrateBuiltins()) {
    return false;
  }

  const auto registry = getSharedBuiltinRegistry();
  if (!registry) {
    DEReportMustFix(
        "Unable to get shared builtin registry to check builtin migrations.");
    return false;
  }

  const auto builtinToPatchesMap = registry->prototypePatchesByBuiltin();
  return migrationVisitEveryPatch(
      composition, [&builtinToPatchesMap](Patch& patch) -> bool {
        if (patch.kind == PatchKind::BUILTIN_INSTANCE) {
          if (!_shouldLookForLibraryPatchForPatch(patch)) {
            return false;
          }

          const Patch* const libraryPatch =
              _libraryPatchForPatch(patch, builtinToPatchesMap);
          if (libraryPatch == nullptr) {
            return false;
          }

          if (patchesArePrototypicallyEqual(patch, *libraryPatch)) {
            return false;
          }

#if LOG_REPLACEMENTS
          logReplacementKey(patch, *libraryPatch);
#endif

          // Migrate the patch to match the library patch.
          _migratePatchToLibraryPatch(patch, *libraryPatch);
        }
        return false;
      });
}

} // namespace diamond::engine

#if LOG_REPLACEMENTS
size_t std::hash<diamond::engine::_ReplacementKey>::operator()(
    const diamond::engine::_ReplacementKey& key) const {
  size_t seed = 0;
  diamond::hash_combine(seed, key.fromBuiltin);
  diamond::hash_combine(seed, key.fromPrototype);
  diamond::hash_combine(seed, key.fromType);
  diamond::hash_combine(seed, key.fromSubtype);
  diamond::hash_combine(seed, key.toBuiltin);
  diamond::hash_combine(seed, key.toPrototype);
  diamond::hash_combine(seed, key.toType);
  diamond::hash_combine(seed, key.toSubtype);
  return seed;
}
#endif
