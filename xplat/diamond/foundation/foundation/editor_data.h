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

#include <vector>

#include <diamond/foundation/unstructured.h>

namespace diamond::engine {

// This is an arbitrary value. (currently 100) but should be large enough for
// most cases. And a larger number would probably start causing usability issues
// on navigating the contextual menu of number of inputs/outputs.
extern const Integer kVariablePortCountMaxDefault;

#pragma mark - PatchEditorDataVariableScope

enum class PatchEditorDataVariableScope : Integer {
  Local = 0,
  Global = 1,
};

#pragma mark - PatchEditorDataVariablePortCount

struct PatchEditorDataVariablePortCount final {
  Integer min = 0;
  Integer max = 0;

  bool operator==(const PatchEditorDataVariablePortCount& other) const;
  bool operator!=(const PatchEditorDataVariablePortCount& other) const;

  bool empty(void) const;

  /// Builds a PatchEditorDataVariablePortCount from a map representation.
  static PatchEditorDataVariablePortCount fromMap(const Unstructured::Map& map);
  /// Returns a map representation of a PatchEditorDataVariablePortCount.
  operator Unstructured::Map() const;
};

#pragma mark - PatchEditorDataLibraryInfo

extern const std::string kEditorDataLibraryInfoTagHidden;
extern const std::string kEditorDataLibraryInfoTagDeprecated;
extern const std::string kEditorDataLibraryInfoTagInternalDev;
extern const std::string kEditorDataLibraryInfoTagShapeLayer;
extern const std::string kEditorDataLibraryInfoTagMediaLayer;

extern const std::string kEditorDataLibraryInfoTagImportant;
extern const std::string kEditorDataLibraryInfoTagUnimportant;

extern const std::string kEditorDataLibraryInfoAliasMath;
extern const std::string kEditorDataLibraryInfoAliasLogic;
extern const std::string kEditorDataLibraryInfoAliasConditional;

extern const std::string kEditorDataLibraryInfoCategory3D;
extern const std::string kEditorDataLibraryInfoCategoryAnimation;
extern const std::string kEditorDataLibraryInfoCategoryBasics;
extern const std::string kEditorDataLibraryInfoCategoryColor;
extern const std::string kEditorDataLibraryInfoCategoryData;
extern const std::string kEditorDataLibraryInfoCategoryDevice;
extern const std::string kEditorDataLibraryInfoCategoryInteraction;
extern const std::string kEditorDataLibraryInfoCategoryLogic;
extern const std::string kEditorDataLibraryInfoCategoryLoops;
extern const std::string kEditorDataLibraryInfoCategoryMath;
extern const std::string kEditorDataLibraryInfoCategoryMedia;
extern const std::string kEditorDataLibraryInfoCategoryOther;
extern const std::string kEditorDataLibraryInfoCategoryLayerEffects;
extern const std::string kEditorDataLibraryInfoCategoryPoints;
extern const std::string kEditorDataLibraryInfoCategoryShapes;
extern const std::string kEditorDataLibraryInfoCategoryStates;
extern const std::string kEditorDataLibraryInfoCategoryText;
extern const std::string kEditorDataLibraryInfoCategoryTime;
extern const std::string kEditorDataLibraryInfoCategoryUtility;

extern const std::string kEditorDataLibraryInfoPlatformAndroid;
extern const std::string kEditorDataLibraryInfoPlatformIOS;
extern const std::string kEditorDataLibraryInfoPlatformWatchOS;
extern const std::string kEditorDataLibraryInfoPlatformAndroidWear;
extern const std::string kEditorDataLibraryInfoPlatformTVOS;
extern const std::string kEditorDataLibraryInfoPlatformAndroidTV;
extern const std::string kEditorDataLibraryInfoPlatformOSX;
extern const std::string kEditorDataLibraryInfoPlatformWindows;
extern const std::string kEditorDataLibraryInfoPlatformChrome;

extern const std::string kEditorDataLibraryInfoDeviceTypeMobile;
extern const std::string kEditorDataLibraryInfoDeviceTypeWatch;
extern const std::string kEditorDataLibraryInfoDeviceTypeTV;
extern const std::string kEditorDataLibraryInfoDeviceTypeDesktop;

struct PatchEditorDataLibraryInfo final {
  std::vector<std::string> aliases = {};
  std::vector<std::string> hotkeys = {};
  std::vector<std::string> relatedLayers = {};
  std::vector<std::string> relatedPatches = {};
  std::vector<std::string> tags = {};

  std::string category;
  std::string platform;
  std::string deviceType;

  bool availableInComponentsOnly = false;
  bool isDefaultVariant = false;

  bool operator==(const PatchEditorDataLibraryInfo& other) const;
  bool operator!=(const PatchEditorDataLibraryInfo& other) const;

  /// Builds a PatchEditorDataLibraryInfo from a map representation.
  static PatchEditorDataLibraryInfo fromMap(const Unstructured::Map& map);
  /// Returns a map representation of a PatchEditorDataLibraryInfo.
  operator Unstructured::Map() const;
};

#pragma mark - PatchEditorData

extern const std::string kPatchEditorDataKeyLibraryInfo;
extern const std::string kPatchEditorDataKeyInputCount;
extern const std::string kPatchEditorDataKeyOutputCount;
extern const std::string kPatchEditorDataKeyFixedInputCount;
extern const std::string kPatchEditorDataKeyJavascriptAPIVersion;
extern const std::string kPatchEditorDataKeyVariableScope;

struct PatchEditorData final {
  PatchEditorDataLibraryInfo libraryInfo = {};
  PatchEditorDataVariablePortCount variableInputCount = {};
  PatchEditorDataVariablePortCount variableOutputCount = {};
  Integer fixedInputCount = 0;
  Integer javascriptAPIVersion = 0;
  enum PatchEditorDataVariableScope variableScope =
      PatchEditorDataVariableScope::Local;

  /// Builds a PatchEditorData from a map representation.
  static PatchEditorData fromMap(const Unstructured::Map& map);
  /// Returns a map representation of a PatchEditorData.
  operator Unstructured::Map() const;
};

#pragma mark - PortEditorData

struct PortEditorData final {
  std::string about;
  bool hidden = false;
  bool hiddenValue = false;
  bool isVariant = false;
  std::string category;
  PortID passthroughForPortTag = 0;
  bool hasReference = false;
  bool hiddenName = false;
  PortID referencePortTag = 0;
  // Flag input ports that are acting like a global wireless receiver.  These
  // are used in the case where global wireless receivers and their associated
  // broadcasters are not in the same container so we need to get the value for
  // the receiver from outside the container.
  bool globalVariableProxy = false;
  // Flag noting that this port is an auto-prop created to handle virtual output
  // ports. Note that this could be on an input or output port as inputs are
  // also created when creating an output without a corresponding input.
  bool virtualSublayerAutoProp = false;
  // Flag to force this port to not copy the value across deleted connections.
  // This is used by
  // -[DEValue valueToCopyAcrossRemovedConnectionToPort:inPatchGraph:] to
  // special case certain ports to avoid persisting values. For example, this is
  // used to avoid copying settings JSONs from Scroll Settings to the Settings
  // port on the Scroll patch.
  bool doNotCopyValueAcrossDeletedConnection = false;

  std::vector<std::string> enumOptions;

  bool operator==(const PortEditorData& other) const;
  bool operator!=(const PortEditorData& other) const;

  /// Builds a PortEditorData from a map representation.
  static PortEditorData fromMap(const Unstructured::Map& map);
  /// Returns a map representation of a PortEditorData.
  operator Unstructured::Map() const;
};
} // namespace diamond::engine
