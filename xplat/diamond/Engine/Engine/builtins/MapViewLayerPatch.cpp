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

#include "MapViewLayerPatch.h"

#include <optional>

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/subtypes.h>
#include <folly/container/F14Set.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
namespace {
Port makeMapCenterPort() {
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
      .defaultValue = FloatVec2{36.4585911, -92.913428},
      .editorData = PortEditorData{.category = "Map"},
  };
}

Port makeMapSpanPort() {
  return Port{
      .name = "Map Span",
      .tag = LayerPorts::MapSpan,
      .typeInfo =
          {
              Type::VEC2,
              SubtypeFloat::MapSpan,
              TypeInfo::MinimumValue(Value(FloatVec2{0, 0})),
          },
      .defaultValue = FloatVec2{0.0647711474, 0.0868023957},
      .editorData = PortEditorData{.category = "Map"},
  };
}

Port makeAnnotationsPort() {
  return Port{
      .name = "Annotations",
      .tag = LayerPorts::MapAnnotations,
      .typeInfo = {Type::UNSTRUCTURED},
      .defaultValue = Value(Unstructured::emptyArray()),
      .editorData =
          PortEditorData{
              .hiddenValue = false,
              .category = "Map",
          },
  };
}

Port makeMapConfigurationPort() {
  return Port{
      .name = "Map Style",
      .tag = LayerPorts::MapConfiguration,
      .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
      .defaultValue = static_cast<Integer>(MapViewConfiguration::Standard),
      .editorData =
          PortEditorData{
              .category = "Map",
              .enumOptions = {"Standard", "Hybrid", "Satellite"},
          },
  };
}

Port makeBooleanPort(
    String name,
    LayerPorts::LayerPortTag tag,
    bool defaultValue,
    String category) {
  return Port{
      .name = std::move(name),
      .tag = tag,
      .typeInfo = {Type::BOOLEAN},
      .defaultValue = defaultValue,
      .editorData = PortEditorData{.category = std::move(category)},
  };
}

Port makeUserLocationPort() {
  return Port{
      .name = "User Location",
      .tag = LayerPorts::MapUserLocationMode,
      .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
      .defaultValue = static_cast<Integer>(MapViewUserLocationMode::Off),
      .editorData =
          PortEditorData{
              .category = "Map",
              .enumOptions = {"Off", "Show", "Follow", "Follow with Heading"},
          },
  };
}

Port makeAppearancePort() {
  return Port{
      .name = "Appearance",
      .tag = LayerPorts::MapAppearance,
      .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
      .defaultValue = static_cast<Integer>(AppearanceTheme::Default),
      .editorData =
          PortEditorData{
              .category = "Map",
              .enumOptions = {"Default", "Light", "Dark"},
          },
  };
}

Port makeOutputPort(
    String name,
    MapViewLayerPatch::Ports tag,
    TypeInfo typeInfo,
    Value defaultValue) {
  return Port{
      .name = std::move(name),
      .tag = tag,
      .typeInfo = std::move(typeInfo),
      .defaultValue = std::move(defaultValue),
  };
}

struct MapViewLayerPatchState final : PatchState {
  std::optional<uint64_t> regionChangeSequence;
};
} // namespace

const folly::F14FastSet<PatchObservedEvent>& MapViewLayerPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientMapViewOutputs,
  };
  return observedEvents;
}

std::unique_ptr<PatchState> MapViewLayerPatch::initialState() const {
  return std::make_unique<MapViewLayerPatchState>();
}

void MapViewLayerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount loopCount = ctx.loopCount();
  const Loop& enableLoop = ctx.readLoop(LayerPorts::Enable);
  Loop regionChangedLoop = ctx.copyOutputLoop(Ports::RegionChanged, loopCount);
  bool anyRegionChanged = false;

  Loop loadingLoop;
  Loop visibleCenterLoop;
  Loop visibleSpanLoop;
  Loop locatingUserLoop;
  Loop userLocationAvailableLoop;
  Loop userLocationLoop;
  loadingLoop.reserve(loopCount);
  visibleCenterLoop.reserve(loopCount);
  visibleSpanLoop.reserve(loopCount);
  locatingUserLoop.reserve(loopCount);
  userLocationAvailableLoop.reserve(loopCount);
  userLocationLoop.reserve(loopCount);

  for (LoopIndex loopIndex = 0; loopIndex < loopCount; ++loopIndex) {
    auto* const state =
        static_cast<MapViewLayerPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    MapViewOutput output;
    bool regionChanged = false;

    if (valueAtLoopIndex(enableLoop, loopIndex)) {
      if (const auto mapViewOutput =
              ctx.mapViewOutput(ctx.patchIndexPathAtLoopIndex(loopIndex))) {
        output = *mapViewOutput;
        regionChanged = state->regionChangeSequence.has_value() &&
            output.regionChangeSequence > *state->regionChangeSequence;
        anyRegionChanged |= regionChanged;
        state->regionChangeSequence = output.regionChangeSequence;
      } else {
        state->regionChangeSequence.reset();
      }
    } else {
      state->regionChangeSequence.reset();
    }

    Value regionChangedValue = regionChanged;
    if (regionChanged && static_cast<bool>(regionChangedLoop.at(loopIndex))) {
      regionChangedValue.setForcedDirtyOnFrameNumber(ctx.frameNumber());
    }
    regionChangedLoop[loopIndex] = std::move(regionChangedValue);
    loadingLoop.emplace_back(output.loading);
    visibleCenterLoop.emplace_back(output.visibleCenter);
    visibleSpanLoop.emplace_back(output.visibleSpan);
    locatingUserLoop.emplace_back(output.locatingUser);
    userLocationAvailableLoop.emplace_back(output.userLocationAvailable);
    userLocationLoop.emplace_back(output.userLocation);
  }

  ctx.writeLoop(Ports::Loading, std::move(loadingLoop));
  ctx.writeLoop(Ports::RegionChanged, std::move(regionChangedLoop));
  ctx.writeLoop(Ports::VisibleMapCenter, std::move(visibleCenterLoop));
  ctx.writeLoop(Ports::VisibleMapSpan, std::move(visibleSpanLoop));
  ctx.writeLoop(Ports::LocatingUser, std::move(locatingUserLoop));
  ctx.writeLoop(
      Ports::UserLocationAvailable, std::move(userLocationAvailableLoop));
  ctx.writeLoop(Ports::UserLocation, std::move(userLocationLoop));

  if (anyRegionChanged) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

std::vector<Patch> MapViewLayerPatch::prototypePatches() const {
  Array<Port> inputs;
  if (preferences::enableZIndexPort()) {
    inputs = {
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM makeMapCenterPort(),
        makeMapSpanPort(),
        makeAnnotationsPort(),
        makeMapConfigurationPort(),
        makeBooleanPort("Show POI", LayerPorts::MapPOI, true, "Map"),
        makeBooleanPort(
            "Show Scale", LayerPorts::MapShowScale, false, "Controls"),
        makeBooleanPort(
            "Show Compass", LayerPorts::MapShowCompass, true, "Controls"),
        makeUserLocationPort(),
        makeAppearancePort(),
        CATEGORY_FILTERS};
  } else {
    inputs = {
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM makeMapCenterPort(),
        makeMapSpanPort(),
        makeAnnotationsPort(),
        makeMapConfigurationPort(),
        makeBooleanPort("Show POI", LayerPorts::MapPOI, true, "Map"),
        makeBooleanPort(
            "Show Scale", LayerPorts::MapShowScale, false, "Controls"),
        makeBooleanPort(
            "Show Compass", LayerPorts::MapShowCompass, true, "Controls"),
        makeUserLocationPort(),
        makeAppearancePort(),
        CATEGORY_FILTERS};
  }

  return {Patch{
      .builtin = Builtin::MAP_VIEW_LAYER,
      .name = "Map View",
      .inputs = std::move(inputs),
      .outputs =
          {
              makeOutputPort("Loading", Ports::Loading, {Type::BOOLEAN}, false),
              makeOutputPort(
                  "Region Changed",
                  Ports::RegionChanged,
                  {Type::BOOLEAN, SubtypeBool::Pulse},
                  false),
              makeOutputPort(
                  "Visible Map Center",
                  Ports::VisibleMapCenter,
                  {Type::VEC2, SubtypeFloat::MapCenter},
                  FloatVec2Zero),
              makeOutputPort(
                  "Visible Map Span",
                  Ports::VisibleMapSpan,
                  {Type::VEC2, SubtypeFloat::MapSpan},
                  FloatVec2Zero),
              makeOutputPort(
                  "Locating User", Ports::LocatingUser, {Type::BOOLEAN}, false),
              makeOutputPort(
                  "User Location Available",
                  Ports::UserLocationAvailable,
                  {Type::BOOLEAN},
                  false),
              makeOutputPort(
                  "User Location",
                  Ports::UserLocation,
                  {Type::VEC2, SubtypeFloat::MapCenter},
                  FloatVec2Zero),
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagMediaLayer},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  }};
}
} // namespace diamond::engine
