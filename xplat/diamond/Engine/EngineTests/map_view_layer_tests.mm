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

#import <XCTest/XCTest.h>

#include <diamond/foundation/builtin_to_prototype.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/render_layer_generated.h>
#include "../Engine/builtins/MapViewLayerPatch.h"
#include "../Engine/renderer/render_layer_configurator_helpers.h"
#include "BuiltinTest.h"

using diamond::engine::AppearanceTheme;
using diamond::engine::Builtin;
using diamond::engine::builtinToPrototype;
using diamond::engine::FloatVec2;
using diamond::engine::FloatVec2Zero;
using diamond::engine::FloatVec3;
using diamond::engine::GetRenderLayerF;
using diamond::engine::Integer;
using diamond::engine::MapViewConfiguration;
using diamond::engine::MapViewConfiguratorHelper;
using diamond::engine::MapViewLayerPatch;
using diamond::engine::MapViewOutput;
using diamond::engine::MapViewSettings;
using diamond::engine::MapViewUserLocationMode;
using diamond::engine::pack;
using diamond::engine::Patch;
using diamond::engine::Port;
using diamond::engine::RenderLayer;
using diamond::engine::RenderLayerType;
using diamond::engine::String;
using diamond::engine::Type;
using diamond::engine::unpack;
using diamond::engine::Unstructured;
using diamond::engine::Value;

namespace LayerPorts = diamond::engine::LayerPorts;

namespace {
const Port* portWithTag(const Patch& patch, LayerPorts::LayerPortTag tag) {
  const auto it = std::find_if(
      patch.inputs.begin(), patch.inputs.end(), [tag](const Port& port) {
        return port.tag == tag;
      });
  return it == patch.inputs.end() ? nullptr : &*it;
}

const Port* outputPortWithTag(
    const Patch& patch,
    MapViewLayerPatch::Ports tag) {
  const auto it = std::find_if(
      patch.outputs.begin(), patch.outputs.end(), [tag](const Port& port) {
        return port.tag == tag;
      });
  return it == patch.outputs.end() ? nullptr : &*it;
}
} // namespace

@interface MapViewLayerTests : BuiltinTest
@end

@implementation MapViewLayerTests

- (Builtin)builtin {
  return Builtin::MAP_VIEW_LAYER;
}

- (std::unique_ptr<diamond::engine::PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MapViewLayerPatch>();
}

- (void)testEvaluatorConfiguresMapViewLayer {
  [self evaluate];

  [self setInputValue:Value(FloatVec2{40.0, -74.0})
           forPortTag:LayerPorts::MapCenter];
  [self evaluate];

  const Port* const mapCenter =
      portWithTag([self getPatch], LayerPorts::MapCenter);
  XCTAssertNotEqual(mapCenter, nullptr);
  if (mapCenter) {
    const Value mapCenterValue =
        [self getInputValueForPortID:mapCenter->identifier];
    XCTAssertEqual(FloatVec2(mapCenterValue), (FloatVec2{40.0, -74.0}));
  }
}

- (void)testEvaluatorEmitsLiveMapViewOutputsAndRegionPulses {
  const diamond::engine::PatchIndexPath path([self getPatch].identifier, 0);
  MapViewOutput output{
      .loading = true,
      .regionChangeSequence = 10,
      .visibleCenter = {37.0, -122.0},
      .visibleSpan = {0.5, 0.25},
      .locatingUser = true,
      .userLocationAvailable = true,
      .userLocation = {37.1, -122.1},
  };
  diamond::engine::MapViewOutputMap mapViewOutputs{{path, output}};
  [self setMapViewOutputs:mapViewOutputs];

  [self evaluate];

  XCTAssertTrue(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::Loading]));
  XCTAssertFalse(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::RegionChanged]));
  const FloatVec2 visibleCenter(
      [self getOutputValueForPortTag:MapViewLayerPatch::VisibleMapCenter]);
  const FloatVec2 visibleSpan(
      [self getOutputValueForPortTag:MapViewLayerPatch::VisibleMapSpan]);
  const FloatVec2 userLocation(
      [self getOutputValueForPortTag:MapViewLayerPatch::UserLocation]);
  XCTAssertEqual(visibleCenter, output.visibleCenter);
  XCTAssertEqual(visibleSpan, output.visibleSpan);
  XCTAssertTrue(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::LocatingUser]));
  XCTAssertTrue(
      bool([self
          getOutputValueForPortTag:MapViewLayerPatch::UserLocationAvailable]));
  XCTAssertEqual(userLocation, output.userLocation);

  [self setMapViewOutputs:{}];
  [self evaluate];
  const FloatVec2 retainedVisibleCenter(
      [self getOutputValueForPortTag:MapViewLayerPatch::VisibleMapCenter]);
  XCTAssertEqual(retainedVisibleCenter, output.visibleCenter);

  ++output.regionChangeSequence;
  mapViewOutputs[path] = output;
  [self setMapViewOutputs:mapViewOutputs];
  [self evaluate];
  XCTAssertTrue(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::RegionChanged]));

  ++output.regionChangeSequence;
  mapViewOutputs[path] = output;
  [self setMapViewOutputs:mapViewOutputs];
  [self evaluate];
  XCTAssertTrue(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::RegionChanged]));

  [self evaluate];
  XCTAssertFalse(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::RegionChanged]));
}

- (void)testDisabledMapViewEmitsDefaultsAndResetsRegionObservation {
  const diamond::engine::PatchIndexPath path([self getPatch].identifier, 0);
  MapViewOutput output{
      .loading = true,
      .regionChangeSequence = 10,
      .visibleCenter = {37.0, -122.0},
  };
  diamond::engine::MapViewOutputMap mapViewOutputs{{path, output}};
  [self setMapViewOutputs:mapViewOutputs];
  [self evaluate];

  [self setInputValue:false forPortTag:LayerPorts::Enable];
  [self evaluate];
  XCTAssertFalse(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::Loading]));
  const FloatVec2 visibleCenter(
      [self getOutputValueForPortTag:MapViewLayerPatch::VisibleMapCenter]);
  XCTAssertEqual(visibleCenter, FloatVec2Zero);

  ++output.regionChangeSequence;
  mapViewOutputs[path] = output;
  [self setMapViewOutputs:mapViewOutputs];
  [self setInputValue:true forPortTag:LayerPorts::Enable];
  [self evaluate];
  XCTAssertFalse(
      bool([self getOutputValueForPortTag:MapViewLayerPatch::RegionChanged]));
}

- (void)testPrototypeDefinesMapViewContract {
  MapViewLayerPatch prototype;
  const Patch& patch = prototype.patches().front();

  XCTAssertEqual(patch.builtin, Builtin::MAP_VIEW_LAYER);
  XCTAssertEqual(patch.name, "Map View");
  XCTAssertEqual(builtinToPrototype(patch.builtin), "builtin.layer.mapView");

  const std::vector<std::tuple<LayerPorts::LayerPortTag, String, Type>>
      expectedPorts = {
          {LayerPorts::MapCenter, "Map Center", Type::VEC2},
          {LayerPorts::MapSpan, "Map Span", Type::VEC2},
          {LayerPorts::MapAnnotations, "Annotations", Type::UNSTRUCTURED},
          {LayerPorts::MapConfiguration, "Map Style", Type::INTEGER},
          {LayerPorts::MapPOI, "Show POI", Type::BOOLEAN},
          {LayerPorts::MapShowScale, "Show Scale", Type::BOOLEAN},
          {LayerPorts::MapShowCompass, "Show Compass", Type::BOOLEAN},
          {LayerPorts::MapUserLocationMode, "User Location", Type::INTEGER},
          {LayerPorts::MapAppearance, "Appearance", Type::INTEGER},
  };

  for (const auto& [tag, name, type] : expectedPorts) {
    const Port* const port = portWithTag(patch, tag);
    XCTAssertNotEqual(port, nullptr);
    if (port) {
      XCTAssertEqual(port->name, name);
      XCTAssertEqual(port->typeInfo.type, type);
    }
  }

  XCTAssertEqual(
      portWithTag(patch, LayerPorts::MapAnnotations)
          ->defaultValue.asUnstructuredRefOrCopy()
          .unstructured,
      Unstructured::emptyArray());
  XCTAssertEqual(
      Integer(portWithTag(patch, LayerPorts::MapConfiguration)->defaultValue),
      static_cast<Integer>(MapViewConfiguration::Standard));
  XCTAssertTrue(bool(portWithTag(patch, LayerPorts::MapPOI)->defaultValue));
  XCTAssertFalse(
      bool(portWithTag(patch, LayerPorts::MapShowScale)->defaultValue));
  XCTAssertTrue(
      bool(portWithTag(patch, LayerPorts::MapShowCompass)->defaultValue));
  XCTAssertEqual(
      Integer(
          portWithTag(patch, LayerPorts::MapUserLocationMode)->defaultValue),
      static_cast<Integer>(MapViewUserLocationMode::Off));
  XCTAssertEqual(
      diamond::engine::PortEditorData::fromMap(
          portWithTag(patch, LayerPorts::MapUserLocationMode)->editorData)
          .category,
      "Map");
  XCTAssertEqual(
      diamond::engine::PortEditorData::fromMap(
          portWithTag(patch, LayerPorts::MapAppearance)->editorData)
          .category,
      "Map");

  const std::vector<std::tuple<MapViewLayerPatch::Ports, String, Type>>
      expectedOutputs = {
          {MapViewLayerPatch::Loading, "Loading", Type::BOOLEAN},
          {MapViewLayerPatch::RegionChanged, "Region Changed", Type::BOOLEAN},
          {MapViewLayerPatch::VisibleMapCenter,
           "Visible Map Center",
           Type::VEC2},
          {MapViewLayerPatch::VisibleMapSpan, "Visible Map Span", Type::VEC2},
          {MapViewLayerPatch::LocatingUser, "Locating User", Type::BOOLEAN},
          {MapViewLayerPatch::UserLocationAvailable,
           "User Location Available",
           Type::BOOLEAN},
          {MapViewLayerPatch::UserLocation, "User Location", Type::VEC2},
  };

  for (const auto& [tag, name, type] : expectedOutputs) {
    const Port* const port = outputPortWithTag(patch, tag);
    XCTAssertNotEqual(port, nullptr);
    if (port) {
      XCTAssertEqual(port->name, name);
      XCTAssertEqual(port->typeInfo.type, type);
    }
  }

  const diamond::engine::Subtype pulseSubtype =
      static_cast<diamond::engine::Subtype>(
          diamond::engine::SubtypeBool::Pulse);
  XCTAssertEqual(
      outputPortWithTag(patch, MapViewLayerPatch::RegionChanged)
          ->typeInfo.subtype,
      pulseSubtype);
}

- (void)testConfiguratorPropagatesMapViewSettings {
  MapViewConfiguratorHelper helper;
  bool layoutNeedsFinalization = false;
  auto update = [&](LayerPorts::LayerPortTag tag, const Value& value) {
    helper.updateValue(
        tag,
        {},
        value,
        Builtin::MAP_VIEW_LAYER,
        false,
        4,
        layoutNeedsFinalization);
  };

  const Unstructured annotations = Unstructured::Array{
      Unstructured::Map{{"id", "pin"}, {"latitude", 1.0}, {"longitude", 2.0}},
  };
  update(LayerPorts::MapCenter, FloatVec2{37.0, -122.0});
  update(LayerPorts::MapSpan, FloatVec2{0.5, 0.25});
  update(LayerPorts::MapAnnotations, annotations);
  update(
      LayerPorts::MapConfiguration,
      static_cast<Integer>(MapViewConfiguration::Hybrid));
  update(LayerPorts::MapPOI, false);
  update(LayerPorts::MapShowScale, true);
  update(LayerPorts::MapShowCompass, false);
  update(
      LayerPorts::MapUserLocationMode,
      static_cast<Integer>(MapViewUserLocationMode::Follow));
  update(
      LayerPorts::MapAppearance, static_cast<Integer>(AppearanceTheme::Dark));

  RenderLayer renderLayer;
  helper.finalizeConfiguration(renderLayer, 12);

  XCTAssertTrue(renderLayer.mapView.has_value());
  const MapViewSettings& settings = renderLayer.mapView.value();
  XCTAssertEqual(settings.center, (FloatVec2{37.0, -122.0}));
  XCTAssertEqual(settings.span, (FloatVec2{0.5, 0.25}));
  XCTAssertEqual(settings.annotations, annotations);
  XCTAssertEqual(settings.configuration, MapViewConfiguration::Hybrid);
  XCTAssertFalse(settings.showPointsOfInterest);
  XCTAssertTrue(settings.showScale);
  XCTAssertFalse(settings.showCompass);
  XCTAssertEqual(settings.userLocationMode, MapViewUserLocationMode::Follow);
  XCTAssertEqual(settings.appearance, AppearanceTheme::Dark);
  XCTAssertEqual(renderLayer.lastDirtiedEngineFrame, 12);

  update(LayerPorts::Position, FloatVec3{10.0, 20.0, 0.0});
  helper.finalizeConfiguration(renderLayer, 13);
  XCTAssertEqual(renderLayer.lastDirtiedEngineFrame, 12);
}

- (void)testMapViewSettingsParticipateInEqualityAndSerialization {
  MapViewSettings settings;
  settings.center = {1.0, 2.0};
  settings.span = {3.0, 4.0};
  settings.annotations = Unstructured::Array{
      Unstructured::Map{
          {"id", "serialized"}, {"latitude", 5.0}, {"longitude", 6.0}},
  };
  settings.configuration = MapViewConfiguration::Satellite;
  settings.showPointsOfInterest = false;
  settings.showScale = true;
  settings.showCompass = false;
  settings.userLocationMode = MapViewUserLocationMode::FollowWithHeading;
  settings.appearance = AppearanceTheme::Light;

  RenderLayer layer;
  layer.type = RenderLayerType::MAP_VIEW;
  layer.mapView = settings;

  RenderLayer equalLayer = layer;
  XCTAssertEqual(layer, equalLayer);
  equalLayer.mapView->showScale = false;
  XCTAssertNotEqual(layer, equalLayer);

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, layer));
  const RenderLayer deserialized =
      unpack(GetRenderLayerF(builder.GetBufferPointer()));
  XCTAssertEqual(layer, deserialized);
}

- (void)testMapViewCanOccludeAtFullOpacity {
  RenderLayer layer;
  layer.type = RenderLayerType::MAP_VIEW;
  XCTAssertTrue(layer.canOccludeLayersBehind());

  layer.opacity = 0.5;
  XCTAssertFalse(layer.canOccludeLayersBehind());
}

@end
