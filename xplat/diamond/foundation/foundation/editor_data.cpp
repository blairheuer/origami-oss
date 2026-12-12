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

#include "editor_data.h"

namespace diamond::engine {

const Integer kVariablePortCountMaxDefault = 100;

#pragma mark - Helpers

/// Helper that maps from std::vector<std::string> to Unstructured::Array (which
/// is std::vector<Unstructured>)
static inline Unstructured::Array _toUnstructuredArray(
    const std::vector<std::string>& vec) {
  Unstructured::Array arr;
  arr.reserve(vec.size());
  for (const auto& item : vec) {
    arr.emplace_back(item);
  }
  return arr;
}

/// Helper that maps from Unstructured::Array (which is
/// std::vector<Unstructured>) to std::vector<std::string>
static inline std::vector<std::string> _fromUnstructuredArray(
    const Unstructured::Array& arr) {
  std::vector<std::string> vec;
  vec.reserve(arr.size());
  for (const auto& item : arr) {
    vec.emplace_back(item.asString());
  }
  return vec;
}

#pragma mark - PatchEditorDataVariablePortCount

static const std::string kPatchEditorDataVariablePortCountKeyMin = "min";
static const std::string kPatchEditorDataVariablePortCountKeyMax = "max";

bool PatchEditorDataVariablePortCount::operator==(
    const PatchEditorDataVariablePortCount& other) const {
  return min == other.min && max == other.max;
}

bool PatchEditorDataVariablePortCount::operator!=(
    const PatchEditorDataVariablePortCount& other) const {
  return !(*this == other);
}

bool PatchEditorDataVariablePortCount::empty(void) const {
  return min == 0 && max == 0;
}

PatchEditorDataVariablePortCount PatchEditorDataVariablePortCount::fromMap(
    const Unstructured::Map& map) {
  Integer min = 0;
  if (const auto it = map.find(kPatchEditorDataVariablePortCountKeyMin);
      it != map.end()) {
    min = it->second.asInteger();
  }
  Integer max = 0;
  if (const auto it = map.find(kPatchEditorDataVariablePortCountKeyMax);
      it != map.end()) {
    max = it->second.asInteger();
  }
  return {
      .min = min,
      .max = max,
  };
}

PatchEditorDataVariablePortCount::operator Unstructured::Map() const {
  Unstructured::Map m;
  if (!empty()) {
    m[kPatchEditorDataVariablePortCountKeyMin] = min;
    m[kPatchEditorDataVariablePortCountKeyMax] = max;
  }
  return m;
}

#pragma mark - PatchEditorDataLibraryInfo

const std::string kEditorDataLibraryInfoTagHidden = "hidden";
const std::string kEditorDataLibraryInfoTagDeprecated = "deprecated";
const std::string kEditorDataLibraryInfoTagInternalDev = "internal_dev";

const std::string kEditorDataLibraryInfoTagShapeLayer = "shapeLayer";
const std::string kEditorDataLibraryInfoTagMediaLayer = "mediaLayer";

const std::string kEditorDataLibraryInfoTagImportant = "important";
const std::string kEditorDataLibraryInfoTagUnimportant = "unimportant";

const std::string kEditorDataLibraryInfoAliasMath = "Math";
const std::string kEditorDataLibraryInfoAliasLogic = "Logic";
const std::string kEditorDataLibraryInfoAliasConditional = "Conditional";

const std::string kEditorDataLibraryInfoCategory3D = "3D";
const std::string kEditorDataLibraryInfoCategoryAnimation = "Animation";
const std::string kEditorDataLibraryInfoCategoryBasics = "Basics";
const std::string kEditorDataLibraryInfoCategoryColor = "Color";
const std::string kEditorDataLibraryInfoCategoryData = "Data";
const std::string kEditorDataLibraryInfoCategoryDevice = "Device";
const std::string kEditorDataLibraryInfoCategoryInteraction = "Interaction";
const std::string kEditorDataLibraryInfoCategoryLogic = "Logic";
const std::string kEditorDataLibraryInfoCategoryLoops = "Loops";
const std::string kEditorDataLibraryInfoCategoryMath = "Math";
const std::string kEditorDataLibraryInfoCategoryMedia = "Media";
const std::string kEditorDataLibraryInfoCategoryOther = "Other";
const std::string kEditorDataLibraryInfoCategoryLayerEffects = "Layer Effects";
const std::string kEditorDataLibraryInfoCategoryPoints = "Points";
const std::string kEditorDataLibraryInfoCategoryShapes = "Shapes";
const std::string kEditorDataLibraryInfoCategoryStates = "States";
const std::string kEditorDataLibraryInfoCategoryText = "Text";
const std::string kEditorDataLibraryInfoCategoryTime = "Time";
const std::string kEditorDataLibraryInfoCategoryUtility = "Utility";

const std::string kEditorDataLibraryInfoPlatformAndroid = "Android";
const std::string kEditorDataLibraryInfoPlatformIOS = "iOS";
const std::string kEditorDataLibraryInfoPlatformWatchOS = "watchOS";
const std::string kEditorDataLibraryInfoPlatformAndroidWear = "AndroidWear";
const std::string kEditorDataLibraryInfoPlatformTVOS = "tvOS";
const std::string kEditorDataLibraryInfoPlatformAndroidTV = "AndroidTV";
const std::string kEditorDataLibraryInfoPlatformOSX = "OSX";
const std::string kEditorDataLibraryInfoPlatformWindows = "Windows";
const std::string kEditorDataLibraryInfoPlatformChrome = "Chrome";

const std::string kEditorDataLibraryInfoDeviceTypeMobile = "Mobile";
const std::string kEditorDataLibraryInfoDeviceTypeWatch = "Watch";
const std::string kEditorDataLibraryInfoDeviceTypeTV = "TV";
const std::string kEditorDataLibraryInfoDeviceTypeDesktop = "Desktop";

static const std::string kPatchEditorDataLibraryInfoKeyAliases = "aliases";
static const std::string kPatchEditorDataLibraryInfoKeyHotkeys = "hotkeys";
static const std::string kPatchEditorDataLibraryInfoKeyRelatedLayers =
    "relatedLayers";
static const std::string kPatchEditorDataLibraryInfoKeyRelatedPatches =
    "relatedPatches";
static const std::string kPatchEditorDataLibraryInfoKeyTags = "tags";
static const std::string kPatchEditorDataLibraryInfoKeyCategory = "category";
static const std::string kPatchEditorDataLibraryInfoKeyPlatform = "platform";
static const std::string kPatchEditorDataLibraryInfoKeyDeviceType =
    "deviceType";
static const std::string
    kPatchEditorDataLibraryInfoKeyAvailableInComponentsOnly =
        "availableInComponentsOnly";
static const std::string kPatchEditorDataLibraryInfoKeyIsDefaultVariant =
    "isDefaultVariant";

bool PatchEditorDataLibraryInfo::operator==(
    const PatchEditorDataLibraryInfo& other) const {
  return aliases == other.aliases && hotkeys == other.hotkeys &&
      relatedLayers == other.relatedLayers &&
      relatedPatches == other.relatedPatches && tags == other.tags &&
      category == other.category && platform == other.platform &&
      deviceType == other.deviceType &&
      availableInComponentsOnly == other.availableInComponentsOnly &&
      isDefaultVariant == other.isDefaultVariant;
}

bool PatchEditorDataLibraryInfo::operator!=(
    const PatchEditorDataLibraryInfo& other) const {
  return !(*this == other);
}

PatchEditorDataLibraryInfo PatchEditorDataLibraryInfo::fromMap(
    const Unstructured::Map& map) {
  std::vector<std::string> aliases;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyAliases);
      it != map.end()) {
    aliases = _fromUnstructuredArray(it->second.asArray());
  }
  std::vector<std::string> hotkeys;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyHotkeys);
      it != map.end()) {
    hotkeys = _fromUnstructuredArray(it->second.asArray());
  }
  std::vector<std::string> relatedLayers;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyRelatedLayers);
      it != map.end()) {
    relatedLayers = _fromUnstructuredArray(it->second.asArray());
  }
  std::vector<std::string> relatedPatches;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyRelatedPatches);
      it != map.end()) {
    relatedPatches = _fromUnstructuredArray(it->second.asArray());
  }
  std::vector<std::string> tags;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyTags);
      it != map.end()) {
    tags = _fromUnstructuredArray(it->second.asArray());
  }
  std::string category;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyCategory);
      it != map.end()) {
    category = it->second.asString();
  }
  std::string platform;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyPlatform);
      it != map.end()) {
    platform = it->second.asString();
  }
  std::string deviceType;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyDeviceType);
      it != map.end()) {
    deviceType = it->second.asString();
  }
  bool availableInComponentsOnly = false;
  if (const auto it =
          map.find(kPatchEditorDataLibraryInfoKeyAvailableInComponentsOnly);
      it != map.end()) {
    availableInComponentsOnly = it->second.asBool();
  }
  bool isDefaultVariant = false;
  if (const auto it = map.find(kPatchEditorDataLibraryInfoKeyIsDefaultVariant);
      it != map.end()) {
    isDefaultVariant = it->second.asBool();
  }
  return {
      .aliases = std::move(aliases),
      .hotkeys = std::move(hotkeys),
      .relatedLayers = std::move(relatedLayers),
      .relatedPatches = std::move(relatedPatches),
      .tags = std::move(tags),
      .category = std::move(category),
      .platform = std::move(platform),
      .deviceType = std::move(deviceType),
      .availableInComponentsOnly = availableInComponentsOnly,
      .isDefaultVariant = isDefaultVariant,
  };
}

PatchEditorDataLibraryInfo::operator Unstructured::Map() const {
  Unstructured::Map m;

  if (!aliases.empty()) {
    m[kPatchEditorDataLibraryInfoKeyAliases] = _toUnstructuredArray(aliases);
  }
  if (!hotkeys.empty()) {
    m[kPatchEditorDataLibraryInfoKeyHotkeys] = _toUnstructuredArray(hotkeys);
  }
  if (!relatedLayers.empty()) {
    m[kPatchEditorDataLibraryInfoKeyRelatedLayers] =
        _toUnstructuredArray(relatedLayers);
  }
  if (!relatedPatches.empty()) {
    m[kPatchEditorDataLibraryInfoKeyRelatedPatches] =
        _toUnstructuredArray(relatedPatches);
  }
  if (!tags.empty()) {
    m[kPatchEditorDataLibraryInfoKeyTags] = _toUnstructuredArray(tags);
  }
  if (!category.empty()) {
    m[kPatchEditorDataLibraryInfoKeyCategory] = category;
  }
  if (!platform.empty()) {
    m[kPatchEditorDataLibraryInfoKeyPlatform] = platform;
  }
  if (!deviceType.empty()) {
    m[kPatchEditorDataLibraryInfoKeyDeviceType] = deviceType;
  }
  if (availableInComponentsOnly) {
    m[kPatchEditorDataLibraryInfoKeyAvailableInComponentsOnly] =
        Unstructured(true);
  }
  if (isDefaultVariant) {
    m[kPatchEditorDataLibraryInfoKeyIsDefaultVariant] = Unstructured(true);
  }

  return m;
}

#pragma mark - PatchEditorData

const std::string kPatchEditorDataKeyLibraryInfo = "libraryInfo";
const std::string kPatchEditorDataKeyInputCount = "inputCount";
const std::string kPatchEditorDataKeyOutputCount = "outputCount";
const std::string kPatchEditorDataKeyFixedInputCount = "fixedInputCount";
const std::string kPatchEditorDataKeyJavascriptAPIVersion =
    "javascriptAPIVersion";
const std::string kPatchEditorDataKeyVariableScope = "variableScope";

PatchEditorData PatchEditorData::fromMap(const Unstructured::Map& map) {
  PatchEditorDataLibraryInfo libraryInfo;
  if (const auto it = map.find(kPatchEditorDataKeyLibraryInfo);
      it != map.end()) {
    libraryInfo = PatchEditorDataLibraryInfo::fromMap(it->second.asMap());
  }

  PatchEditorDataVariablePortCount variableInputCount;
  if (const auto it = map.find(kPatchEditorDataKeyInputCount);
      it != map.end()) {
    variableInputCount =
        PatchEditorDataVariablePortCount::fromMap(it->second.asMap());
  }

  PatchEditorDataVariablePortCount variableOutputCount;
  if (const auto it = map.find(kPatchEditorDataKeyOutputCount);
      it != map.end()) {
    variableOutputCount =
        PatchEditorDataVariablePortCount::fromMap(it->second.asMap());
  }

  Integer fixedInputCount = 0;
  if (const auto it = map.find(kPatchEditorDataKeyFixedInputCount);
      it != map.end()) {
    fixedInputCount = it->second.asInteger();
  }

  Integer javascriptAPIVersion = 0;
  if (const auto it = map.find(kPatchEditorDataKeyJavascriptAPIVersion);
      it != map.end()) {
    javascriptAPIVersion = it->second.asInteger();
  }

  enum PatchEditorDataVariableScope variableScope =
      PatchEditorDataVariableScope::Local;
  if (const auto it = map.find(kPatchEditorDataKeyVariableScope);
      it != map.end()) {
    variableScope =
        static_cast<PatchEditorDataVariableScope>(it->second.asInteger());
  }

  return {
      .libraryInfo = std::move(libraryInfo),
      .variableInputCount = variableInputCount,
      .variableOutputCount = variableOutputCount,
      .fixedInputCount = fixedInputCount,
      .javascriptAPIVersion = javascriptAPIVersion,
      .variableScope = variableScope,
  };
}

PatchEditorData::operator Unstructured::Map() const {
  Unstructured::Map m;
  if (Unstructured::Map libraryInfoMap = libraryInfo; !libraryInfoMap.empty()) {
    m[kPatchEditorDataKeyLibraryInfo] = std::move(libraryInfoMap);
  }
  if (!variableInputCount.empty()) {
    m[kPatchEditorDataKeyInputCount] = Unstructured(variableInputCount);
  }
  if (!variableOutputCount.empty()) {
    m[kPatchEditorDataKeyOutputCount] = Unstructured(variableOutputCount);
  }
  if (fixedInputCount > 0) {
    m[kPatchEditorDataKeyFixedInputCount] = fixedInputCount;
  }
  if (javascriptAPIVersion > 0) {
    m[kPatchEditorDataKeyJavascriptAPIVersion] = javascriptAPIVersion;
  }
  // Local scope is the default, so only add if not Local.
  if (variableScope != PatchEditorDataVariableScope::Local) {
    m[kPatchEditorDataKeyVariableScope] = static_cast<Integer>(variableScope);
  }
  return m;
}

#pragma mark - PortEditorData

static const std::string kPortEditorDataKeyAbout = "about";
static const std::string kPortEditorDataKeyHidden = "hidden";
static const std::string kPortEditorDataKeyHiddenValue = "hiddenValue";
static const std::string kPortEditorDataKeyIsVariant = "isVariant";
static const std::string kPortEditorDataKeyPassthroughForPortTag =
    "passthroughForPortTag";
static const std::string kPortEditorDataKeyHasReference = "hasReference";
static const std::string kPortEditorDataKeyReferencePortTag =
    "referencePortTag";
static const std::string kPortEditorDataKeyCategory = "category";
static const std::string kPortEditorDataKeyEnumOptions = "enumOptions";
static const std::string kPortEditorDataKeyHiddenName = "hiddenName";
static const std::string kPortEditorDataKeyGlobalVariableProxy =
    "globalVariableProxy";
static const std::string kPortEditorDataKeyVirtualSublayerAutoProp =
    "virtualSublayerAutoProp";
static const std::string
    kPortEditorDataKeyDoNotCopyValueAcrossDeletedConnection =
        "doNotCopyValueAcrossDeletedConnection";

bool PortEditorData::operator==(const PortEditorData& other) const {
  return about == other.about && hidden == other.hidden &&
      hiddenValue == other.hiddenValue && isVariant == other.isVariant &&
      category == other.category &&
      passthroughForPortTag == other.passthroughForPortTag &&
      hasReference == other.hasReference && hiddenName == other.hiddenName &&
      referencePortTag == other.referencePortTag &&
      globalVariableProxy == other.globalVariableProxy &&
      virtualSublayerAutoProp == other.virtualSublayerAutoProp &&
      doNotCopyValueAcrossDeletedConnection ==
      other.doNotCopyValueAcrossDeletedConnection &&
      enumOptions == other.enumOptions;
}

bool PortEditorData::operator!=(const PortEditorData& other) const {
  return !(*this == other);
}

PortEditorData PortEditorData::fromMap(const Unstructured::Map& map) {
  std::string about;
  if (const auto it = map.find(kPortEditorDataKeyAbout); it != map.end()) {
    about = it->second.asString();
  }
  bool hidden = false;
  if (const auto it = map.find(kPortEditorDataKeyHidden); it != map.end()) {
    hidden = it->second.asBool();
  }
  bool hiddenValue = false;
  if (const auto it = map.find(kPortEditorDataKeyHiddenValue);
      it != map.end()) {
    hiddenValue = it->second.asBool();
  }
  bool isVariant = false;
  if (const auto it = map.find(kPortEditorDataKeyIsVariant); it != map.end()) {
    isVariant = it->second.asBool();
  }
  PortID passthroughForPortTag = 0;
  if (const auto it = map.find(kPortEditorDataKeyPassthroughForPortTag);
      it != map.end()) {
    passthroughForPortTag = it->second.asInteger();
  }
  bool hasReference = false;
  if (const auto it = map.find(kPortEditorDataKeyHasReference);
      it != map.end()) {
    hasReference = it->second.asBool();
  }
  PortID referencePortTag = 0;
  if (const auto it = map.find(kPortEditorDataKeyReferencePortTag);
      it != map.end()) {
    referencePortTag = it->second.asInteger();
  }
  std::string category;
  if (const auto it = map.find(kPortEditorDataKeyCategory); it != map.end()) {
    category = it->second.asString();
  }
  std::vector<std::string> enumOptions;
  if (const auto it = map.find(kPortEditorDataKeyEnumOptions);
      it != map.end()) {
    enumOptions = _fromUnstructuredArray(it->second.asArray());
  }
  bool hiddenName = false;
  if (const auto it = map.find(kPortEditorDataKeyHiddenName); it != map.end()) {
    hiddenName = it->second.asBool();
  }
  bool globalVariableProxy = false;
  if (const auto it = map.find(kPortEditorDataKeyGlobalVariableProxy);
      it != map.end()) {
    globalVariableProxy = it->second.asBool();
  }
  bool virtualSublayerAutoProp = false;
  if (const auto it = map.find(kPortEditorDataKeyVirtualSublayerAutoProp);
      it != map.end()) {
    virtualSublayerAutoProp = it->second.asBool();
  }
  bool doNotCopyValueAcrossDeletedConnection = false;
  if (const auto it =
          map.find(kPortEditorDataKeyDoNotCopyValueAcrossDeletedConnection);
      it != map.end()) {
    doNotCopyValueAcrossDeletedConnection = it->second.asBool();
  }

  return {
      .about = std::move(about),
      .hidden = hidden,
      .hiddenValue = hiddenValue,
      .isVariant = isVariant,
      .category = std::move(category),
      .passthroughForPortTag = passthroughForPortTag,
      .hasReference = hasReference,
      .hiddenName = hiddenName,
      .referencePortTag = referencePortTag,
      .globalVariableProxy = globalVariableProxy,
      .virtualSublayerAutoProp = virtualSublayerAutoProp,
      .doNotCopyValueAcrossDeletedConnection =
          doNotCopyValueAcrossDeletedConnection,
      .enumOptions = std::move(enumOptions),
  };
}

PortEditorData::operator Unstructured::Map() const {
  Unstructured::Map m;

  if (about.length()) {
    m[kPortEditorDataKeyAbout] = Unstructured(about);
  }
  if (hidden) {
    m[kPortEditorDataKeyHidden] = Unstructured(true);
  }
  if (hiddenValue) {
    m[kPortEditorDataKeyHiddenValue] = Unstructured(true);
  }
  if (isVariant) {
    m[kPortEditorDataKeyIsVariant] = Unstructured(true);
  }
  if (passthroughForPortTag) {
    m[kPortEditorDataKeyPassthroughForPortTag] =
        static_cast<Integer>(passthroughForPortTag);
  }
  if (hasReference) {
    m[kPortEditorDataKeyHasReference] = Unstructured(true);
  }
  if (referencePortTag) {
    m[kPortEditorDataKeyReferencePortTag] =
        static_cast<Integer>(referencePortTag);
  }
  if (category.length()) {
    m[kPortEditorDataKeyCategory] = Unstructured(category);
  }
  if (!enumOptions.empty()) {
    m[kPortEditorDataKeyEnumOptions] = _toUnstructuredArray(enumOptions);
  }
  if (hiddenName) {
    m[kPortEditorDataKeyHiddenName] = Unstructured(true);
  }
  if (globalVariableProxy) {
    m[kPortEditorDataKeyGlobalVariableProxy] = Unstructured(true);
  }
  if (virtualSublayerAutoProp) {
    m[kPortEditorDataKeyVirtualSublayerAutoProp] = Unstructured(true);
  }
  if (doNotCopyValueAcrossDeletedConnection) {
    m[kPortEditorDataKeyDoNotCopyValueAcrossDeletedConnection] =
        Unstructured(true);
  }

  return m;
}
} // namespace diamond::engine
