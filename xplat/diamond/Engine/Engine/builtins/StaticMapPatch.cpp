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

#include "StaticMapPatch.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/subtypes.h>
#include "../util/layer_port_creation.h"

namespace diamond::engine {
static Port _makeMapCenterPort() {
  return Port{
      .name = "Map Center",
      .tag = LayerPorts::MapCenter,
      .typeInfo =
          {
              Type::VEC2,
              SubtypeFloat::MapCenter,
              TypeInfo::MinimumValue(Value(FloatVec2{-90.0, -180.0})),
              TypeInfo::MaximumValue(Value(FloatVec2{90.0, 180.0})),
          },
      .defaultValue = (FloatVec2){36.4585911, -92.913428}, // Diamond City, AR
      .editorData = PortEditorData{
          .category = "Map",
      }};
}

static Port _makeMapSizePort() {
  return Port{
      .name = "Map Span",
      .tag = LayerPorts::MapSpan,
      .typeInfo =
          {
              Type::VEC2,
              SubtypeFloat::MapSpan,
              TypeInfo::MinimumValue(Value(FloatVec2{0, 0})),
          },
      .defaultValue =
          (FloatVec2){0.0647711474, 0.0868023957}, // Diamond City, AR
      .editorData = PortEditorData{
          .category = "Map",
      }};
}

static Port _makeMapShowPOI() {
  return Port{
      .name = "Show POI",
      .tag = LayerPorts::MapPOI,
      .typeInfo = {Type::BOOLEAN},
      .defaultValue = true,
      .editorData = PortEditorData{
          .category = "Map",
      }};
}

static const std::vector<String>& appearanceThemes() {
  static std::vector<String> names{
      "Default",
      "Light",
      "Dark",
  };
  return names;
}

static Port _makeMapAppearance() {
  return Port{
      .name = "Appearance",
      .tag = LayerPorts::MapAppearance,
      .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
      .defaultValue = static_cast<Integer>(AppearanceTheme::Default),
      .editorData =
          PortEditorData{
              .category = "Map",
              .enumOptions = appearanceThemes(),
          },
  };
}

std::vector<Patch> StaticMapPatch::prototypePatches() const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> inputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: LF
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM
            // Map
            _makeMapCenterPort(),
        _makeMapSizePort(),
        _makeMapShowPOI(),
        _makeMapAppearance(),
        CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: LF
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM
            // Map
            _makeMapCenterPort(),
        _makeMapSizePort(),
        _makeMapShowPOI(),
        _makeMapAppearance(),
        CATEGORY_FILTERS};
  }
  return {Patch{
      .builtin = Builtin::STATIC_MAP_LAYER,
      .name = "Map",
      .inputs = std::move(inputs),
      .outputs = {},
      .editorData = PatchEditorData{
          .libraryInfo = {
              .tags =
                  {

                      kEditorDataLibraryInfoTagHidden,
                      kEditorDataLibraryInfoTagMediaLayer,
                  },
              .category = kEditorDataLibraryInfoCategoryUtility,
          }}}};
}
} // namespace diamond::engine
