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

#include <map>
#include <utility>
#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/core/map.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/RawData_flatbuffers.h>
#include <diamond/foundation/RawData_generated.h>
#include <diamond/foundation/client_buttons.h>
#include <diamond/foundation/client_buttons_generated.h>
#include <diamond/foundation/client_state.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/face.h>
#include <diamond/foundation/face_generated.h>
#include <diamond/foundation/game_controller.h>
#include <diamond/foundation/game_controller_generated.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/map_generated.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/map_view_output_generated.h>
#include <diamond/foundation/optional_schema_helpers.h>
#include <diamond/foundation/optionals_generated.h>
#include <diamond/foundation/render_browser_generated.h>
#include <diamond/foundation/render_capture_generated.h>
#include <diamond/foundation/render_haptic_generated.h>
#include <diamond/foundation/render_layer_generated.h>
#include <diamond/foundation/render_motion_generated.h>
#include <diamond/foundation/render_sound_generated.h>
#include <diamond/foundation/render_text_input_generated.h>
#include <diamond/foundation/resource_generated.h>
#include <diamond/foundation/timed_asset_info.h>
#include <diamond/foundation/timed_asset_info_generated.h>
#include <diamond/foundation/touch.h>
#include <diamond/foundation/touch_generated.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/type_info_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/unstructured_generated.h>
#include <diamond/foundation/unstructured_schema_helpers.h>
#include <diamond/foundation/value.h>
#include <diamond/foundation/value_schema_helpers.h>
#include <diamond/foundation/wire_compositions_generated.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include <diamond/utils/dflags.h>

#define _MAX_ITER_ 7

using diamond::engine::Float;
using diamond::engine::ID;
using diamond::engine::Integer;
using diamond::engine::Unstructured;

using namespace diamond::engine;

@interface SchemaTests : XCTestCase

@end

@implementation SchemaTests

- (void)testUnstructuredFullConvert {
  Unstructured::Map map2 = {{"eins", Unstructured((Integer)1)}, {"zwei", "2"}};

  Unstructured::Map map1 = {{"uno", Unstructured((Integer)1)}, {"dos", map2}};

  Unstructured::Array numArray;
  for (int i = 0; i < _MAX_ITER_; i++) {
    numArray.emplace_back((Integer)i);
  }

  Unstructured::Map mapNum = {
      {"numbers", numArray},
  };

  Unstructured::Array nestedArray;
  nestedArray.emplace_back((ID)1);
  nestedArray.emplace_back("second");
  nestedArray.emplace_back((Float)3.14);
  nestedArray.emplace_back(mapNum);
  Unstructured::Map nestedMap = {
      {"one", map1}, {"two", Unstructured((Integer)2)}, {"three", nestedArray}};

  dflatbuffers::FlatBufferBuilder builder;
  auto root = pack(builder, nestedMap);
  builder.Finish(root);

  Unstructured newUnstructured =
      unpack(diamond::engine::GetUnstructuredF(builder.GetBufferPointer()));

  Unstructured::Map newMap = newUnstructured.asMap();
  XCTAssertEqual(
      diamond::engine::Unstructured::Type::MAP, newUnstructured.type());
  XCTAssertEqual(2, newMap.at("two").asInteger());
  XCTAssertEqual(
      1, newMap.at("one").asMap().at("dos").asMap().at("eins").asInteger());
  XCTAssertEqual(
      "2", newMap.at("one").asMap().at("dos").asMap().at("zwei").asString());
  Unstructured::Map subMap = newMap.at("one").asMap().at("dos").asMap();
  XCTAssertEqual(
      true, subMap.find("drei") == subMap.end()); // This key doesn't exist
  XCTAssertEqual(
      diamond::engine::Unstructured::Type::ARRAY, newMap.at("three").type());

  Unstructured::Array newArray = newMap["three"].asArray();
  XCTAssertEqual(4, newArray.size());
  XCTAssertEqual(diamond::engine::Unstructured::Type::ID, newArray[0].type());
  XCTAssertEqual(1, newArray[0].asId());
  XCTAssertEqual("second", newArray[1].asString());
  XCTAssertEqual(3.14, newArray[2].asFloat());
  XCTAssertEqual(diamond::engine::Unstructured::Type::MAP, newArray[3].type());

  Unstructured::Array newNumberArray =
      newArray[3].asMap().at("numbers").asArray();
  XCTAssertEqual(_MAX_ITER_, newNumberArray.size());
  for (int i = 0; i < _MAX_ITER_; i++) {
    XCTAssertEqual(i, newNumberArray[i].asInteger());
  }
}

- (void)testUnstructuredExpressConvert {
  Unstructured::Map map2 = {{"eins", Unstructured((Integer)1)}, {"zwei", "2"}};

  Unstructured::Map map1 = {{"uno", Unstructured((Integer)1)}, {"dos", map2}};

  Unstructured::Array numArray;
  for (int i = 0; i < _MAX_ITER_; i++) {
    numArray.emplace_back((Integer)i);
  }

  Unstructured::Map mapNum = {
      {"numbers", numArray},
  };

  Unstructured::Array nestedArray;
  nestedArray.emplace_back((ID)1);
  nestedArray.emplace_back("second");
  nestedArray.emplace_back((Float)3.14);
  nestedArray.emplace_back(mapNum);

  Unstructured::Map nestedMap = {
      {"one", map1}, {"two", Unstructured((Integer)2)}, {"three", nestedArray}};

  dflatbuffers::FlatBufferBuilder builder;
  auto root = pack(builder, nestedMap);
  builder.Finish(root);

  const auto roUnstructured =
      unpack(diamond::engine::GetUnstructuredF(builder.GetBufferPointer()));

  auto newMap = roUnstructured.asMap();
  XCTAssertEqual(
      diamond::engine::Unstructured::Type::MAP, roUnstructured.type());
  XCTAssertEqual(2, newMap["two"].asInteger());
  auto newMapOne = newMap["one"].asMap();
  auto newMapOneDos = newMapOne["dos"].asMap();
  XCTAssertEqual(1, newMapOneDos["eins"].asInteger());
  XCTAssertEqual("2", newMapOneDos["zwei"].asString());
  XCTAssertEqual(0, newMapOneDos["drei"].asInteger()); // This key doesn't exist
                                                       // 0 should be the value
  XCTAssertEqual(
      diamond::engine::Unstructured::Type::ARRAY, newMap["three"].type());

  auto newArray = newMap["three"].asArray();
  XCTAssertEqual(4, newArray.size());
  XCTAssertEqual(diamond::engine::Unstructured::Type::ID, newArray[0].type());
  XCTAssertEqual(1, newArray[0].asId());
  XCTAssertEqual("second", newArray[1].asString());
  XCTAssertEqual(3.14, newArray[2].asFloat());
  XCTAssertEqual(diamond::engine::Unstructured::Type::MAP, newArray[3].type());

  auto newArray3Map = newArray[3].asMap();
  auto newNumberArray = newArray3Map["numbers"].asArray();
  XCTAssertEqual(_MAX_ITER_, newNumberArray.size());
  for (int i = 0; i < _MAX_ITER_; i++) {
    XCTAssertEqual(i, newNumberArray[i].asInteger());
  }
}

- (void)testValueSerialization {
  using diamond::engine::GetValueF;
  using diamond::engine::Type;
  using diamond::engine::Value;

  // Loop over all values using a switch statement to make sure that all new
  // types are handled.
  int typeTestCount = 0;
  for (uint8_t rawType = (uint8_t)Type::MIN; rawType <= (uint8_t)Type::MAX;
       rawType++) {
    const Type type = (Type)rawType;
    switch (type) {
      case Type::FLOAT: {
        using diamond::engine::Float;

        const Value value = Value(Float(3.14));
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(3.14, (Float)unpackedValue);
        break;
      }

      case Type::VEC2: {
        using diamond::engine::FloatVec2;

        const Value value = Value((FloatVec2){-1.0, 0.5});
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(-1.0, ((FloatVec2)unpackedValue).x);
        XCTAssertEqual(0.5, ((FloatVec2)unpackedValue).y);
        break;
      }

      case Type::VEC3: {
        using diamond::engine::FloatVec3;

        const Value value = Value((FloatVec3){-1.0, 0.5, 1.0});
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(-1.0, ((FloatVec3)unpackedValue).x);
        XCTAssertEqual(0.5, ((FloatVec3)unpackedValue).y);
        XCTAssertEqual(1.0, ((FloatVec3)unpackedValue).z);
        break;
      }

      case Type::VEC4: {
        using diamond::engine::FloatVec4;

        const Value value = Value((FloatVec4){-1.0, 0.5, 1.0, 1.5});
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(-1.0, ((FloatVec4)unpackedValue).x);
        XCTAssertEqual(0.5, ((FloatVec4)unpackedValue).y);
        XCTAssertEqual(1.0, ((FloatVec4)unpackedValue).z);
        XCTAssertEqual(1.5, ((FloatVec4)unpackedValue).w);
        break;
      }

      case Type::INTEGER: {
        using diamond::engine::Integer;

        const Value value = diamond::engine::Value(Integer(101));
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(diamond::engine::pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(101, (Integer)unpackedValue);
        break;
      }

      case Type::BOOLEAN: {
        using diamond::engine::Bool;

        const Value value = diamond::engine::Value(Bool(true));
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(true, (Bool)unpackedValue);
        break;
      }

      case Type::IMAGE: {
        const Value value = Value::Image(201);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(201, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::VIDEO: {
        const Value value = Value::Video(202);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(202, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::SOUND: {
        const Value value = Value::Sound(203);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(203, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::DATAFILE: {
        const Value value = Value::DataFile(204);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(204, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::SCRIPT: {
        const Value value = Value::Script(205);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(205, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::KEYFRAMES: {
        const Value value = Value::Keyframes(206);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(206, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::PHOTO_LIBRARY_ASSET: {
        const Value value = Value::PhotoLibraryAsset(208);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(208, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::SPARK_EFFECT: {
        const Value value = Value::SparkEffect(209);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(209, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::LOTTIE_ANIMATION: {
        const Value value = Value::LottieAnimation(210);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(210, (diamond::engine::ID)unpackedValue);
        break;
      }

      case Type::STRING: {
        using diamond::engine::String;

        const Value value = Value((String) "hello world!");
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual("hello world!", (String)unpackedValue);
        break;
      }

      case Type::UNSTRUCTURED: {
        using diamond::engine::Unstructured;

        Unstructured::Map map2 = {
            {"eins", Unstructured((Integer)1)}, {"zwei", "2"}};
        Unstructured::Map map1 = {
            {"uno", Unstructured((Float)1.0)},
            {"dos", Unstructured((Unstructured::Map)map2)}};
        const Value value = Value(Unstructured((Unstructured::Map)map1));
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const auto uu = unpackedValue.asUnstructuredRefOrCopy();
        const auto newMap = uu.unstructured.asMap();
        XCTAssertEqual(1.0, newMap.at("uno").asFloat());
        XCTAssertEqual(1, newMap.at("dos").asMap().at("eins").asInteger());
        XCTAssertEqual("2", newMap.at("dos").asMap().at("zwei").asString());
        break;
      }

      case Type::PATH: {
        using diamond::engine::Float;
        using diamond::engine::FloatVec2;
        using diamond::engine::Path;
        using diamond::engine::PathElement;
        using diamond::engine::PathInstruction;

        Path path;
        for (int i = 0; i < _MAX_ITER_; i++) {
          PathElement pe{
              .instruction =
                  (i % 2) ? PathInstruction::LineTo : PathInstruction::MoveTo,
          };
          for (int j = 0; j < _MAX_ITER_; j++) {
            pe.points.push_back((FloatVec2){Float(j), Float(j)});
          }
          path.elements.push_back(pe);
        }

        const Value value = diamond::engine::Value(path);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const Path unpackedPath = unpackedValue;
        XCTAssertEqual(_MAX_ITER_, unpackedPath.elements.size());
        for (int i = 0; i < _MAX_ITER_; i++) {
          PathElement newPathElement = unpackedPath.elements.at(i);
          XCTAssertEqual(
              (i % 2) ? PathInstruction::LineTo : PathInstruction::MoveTo,
              newPathElement.instruction);
          XCTAssertEqual(_MAX_ITER_, newPathElement.points.size());
          for (int j = 0; j < _MAX_ITER_; j++) {
            const FloatVec2 newPoint = newPathElement.points.at(j);
            XCTAssertEqual(Float(j), ((FloatVec2)newPoint).x);
            XCTAssertEqual(Float(j), ((FloatVec2)newPoint).y);
          }
        }
        break;
      }

      case Type::DIMENSION: {
        using diamond::engine::Dimension;
        using diamond::engine::DimensionType;

        const Dimension dimension = DimensionMake(12.);
        const Value value = Value(dimension);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const Dimension unpackedDimension = (Dimension)unpackedValue;
        XCTAssertEqual(DimensionType::FIXED, unpackedDimension.type);
        XCTAssertEqual(12., unpackedDimension.value);
        break;
      }

      case Type::DIMENSION_VEC2: {
        using diamond::engine::Dimension;
        using diamond::engine::DimensionType;
        using diamond::engine::DimensionVec2;

        const DimensionVec2 dimensionVec2 =
            DimensionVec2(DimensionMake(12.), DimensionMakeAuto());
        const Value value = Value(dimensionVec2);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const DimensionVec2 unpackedDimensionVec2 =
            (DimensionVec2)unpackedValue;
        XCTAssertEqual(DimensionType::FIXED, unpackedDimensionVec2.x.type);
        XCTAssertEqual(12., unpackedDimensionVec2.x.value);
        XCTAssertEqual(DimensionType::AUTO, unpackedDimensionVec2.y.type);
        break;
      }

      case Type::SPACING: {
        using diamond::engine::Spacing;
        using diamond::engine::SpacingType;

        const Spacing spacing = SpacingMake(123.);
        const Value value = Value(spacing);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const Spacing unpackedSpacing = (Spacing)unpackedValue;
        XCTAssertEqual(SpacingType::FIXED, unpackedSpacing.type);
        XCTAssertEqual(123., unpackedSpacing.value);
        break;
      }

      case Type::SPACING_VEC2: {
        using diamond::engine::Spacing;
        using diamond::engine::SpacingType;
        using diamond::engine::SpacingVec2;

        const SpacingVec2 spacingVec2 =
            SpacingVec2(SpacingMake(123.), Spacing(SpacingType::BETWEEN, 456.));
        const Value value = Value(spacingVec2);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const SpacingVec2 unpackedSpacingVec2 = (SpacingVec2)unpackedValue;
        XCTAssertEqual(SpacingType::FIXED, unpackedSpacingVec2.x.type);
        XCTAssertEqual(123., unpackedSpacingVec2.x.value);
        XCTAssertEqual(SpacingType::BETWEEN, unpackedSpacingVec2.y.type);
        XCTAssertEqual(456., unpackedSpacingVec2.y.value);
        break;
      }

      case Type::TEXT_ATTRIBUTES: {
        using diamond::engine::TextAttribute;
        using diamond::engine::TextAttributes;

        TextAttributes t1{
            .length = 11,
        };

        TextAttribute x0 = {
            .range = diamond::Range(0, 11),
            .fontName = "1",
        };

        TextAttribute x1 = {
            .range = diamond::Range(5, 5),
            .fontSize = 1.0,
        };

        TextAttribute x2 = {
            .range = diamond::Range(8, 2),
            .foregroundColor = GradientColor({1., 1., 1., 1.}),
        };

        t1.pushAttribute(x0);
        t1.pushAttribute(x1);
        t1.pushAttribute(x2);

        const Value value = Value(t1);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const TextAttributes newAttributes = unpackedValue;
        XCTAssertEqual(t1.attributes.size(), newAttributes.attributes.size());
        XCTAssertEqual(t1, newAttributes);
        break;
      }

      case Type::PATCH_INDEX_PATH: {
        using diamond::engine::PatchIndexPath;

        const PatchIndexPath patchIndexPath = PatchIndexPath(123456789, 1);
        const Value value = Value(patchIndexPath);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const PatchIndexPath unpackedPatchIndexPath =
            (PatchIndexPath)unpackedValue;
        XCTAssertEqual(1, unpackedPatchIndexPath.depth());
        XCTAssertEqual(123456789, unpackedPatchIndexPath.lastPatchID());
        XCTAssertEqual(1, unpackedPatchIndexPath.lastLoopIndex());
        break;
      }
      case Type::LAYER_EFFECTS: {
        using diamond::engine::LayerEffect;
        using diamond::engine::LayerEffects;

        LayerEffects layerEffects1 = {};

        LayerEffect l1 = {
            .filterName = "CIColorControls",
            .filterInputKey = "inputSaturation",
        };
        LayerEffect l2 = {
            .filterName = "CIColorControls",
            .filterInputKey = "inputContrast",
        };
        LayerEffect l3 = {
            .filterName = "CIGaussianBlur",
            .filterInputKey = "inputRadius",
            .additionalParameters =
                {
                    {"inputHardEdges", Unstructured(true)},
                },
        };
        LayerEffect l5 = {
            .filterName = "DiamondAlphaThreshold",
            .currentValue = 0.5,
            .additionalParameters =
                {
                    {
                        "inputColor",
                        Unstructured(
                            FloatVec4{.x = 1.0, .y = 0.5, .z = 0.0, .w = 1.0}),
                    },
                },
        };

        layerEffects1.pushLayerEffect(l1);
        layerEffects1.pushLayerEffect(l2);
        layerEffects1.pushLayerEffect(l3);
        layerEffects1.pushLayerEffect(l5);

        LayerEffects layerEffects2 = {};

        LayerEffect l4 = {
            .filterName = "CIHueAdjust",
            .filterInputKey = "inputAngle",
        };

        layerEffects2.pushLayerEffect(l4);
        layerEffects2.mergeLayerEffects(layerEffects1);

        const Value value = Value(layerEffects2);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const LayerEffects newLayerEffects = unpackedValue;
        XCTAssertEqual(
            layerEffects2.effects.size(), newLayerEffects.effects.size());
        XCTAssertEqual(layerEffects2, newLayerEffects);
        XCTAssertEqual((size_t)5, newLayerEffects.effects.size());
        XCTAssertTrue(
            newLayerEffects.effects.at(4).filterName ==
            "DiamondAlphaThreshold");
        XCTAssertTrue(newLayerEffects.effects.at(4).filterInputKey.empty());

        break;
      }
      case Type::RAW_DATA: {
        using diamond::engine::RawData;

        const std::string cppTestData = "Hello, World!";

        const RawData rawData(
            folly::IOBuf::copyBuffer(cppTestData.data(), cppTestData.size()));
        const Value value = Value(rawData);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const RawData unpackedRawData = (RawData)unpackedValue;
        XCTAssertEqual(
            std::string(
                (const char*)unpackedRawData.getData(), cppTestData.size()),
            cppTestData);
        break;
      }
      case Type::MODEL_3D: {
        const Value value = Value::Model3D(211);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        XCTAssertEqual(211, (diamond::engine::ID)unpackedValue);
        break;
      }
      case Type::COLOR: {
        using diamond::engine::GradientColor;

        const GradientColor gradientColor(
            {.x = 0.5, .y = 0.25, .z = 0.75, .w = 1.0});
        const Value value = Value(gradientColor);
        XCTAssertEqual(type, value.type());

        dflatbuffers::FlatBufferBuilder builder;
        builder.Finish(pack(builder, value));

        const Value unpackedValue =
            unpack(GetValueF(builder.GetBufferPointer()));
        XCTAssertEqual(type, unpackedValue.type());
        const GradientColor unpackedColor = (GradientColor)unpackedValue;
        XCTAssertEqual(0.5, unpackedColor.getFirstColor().x);
        XCTAssertEqual(0.25, unpackedColor.getFirstColor().y);
        XCTAssertEqual(0.75, unpackedColor.getFirstColor().z);
        XCTAssertEqual(1.0, unpackedColor.getFirstColor().w);

        // Test multi-stop gradient round-trip
        const GradientColor radialGradient(
            {
                GradientStop{0.0, {1.0, 0.0, 0.0, 1.0}},
                GradientStop{1.0, {0.0, 0.0, 1.0, 1.0}},
            },
            GradientColorType::RADIAL,
            {0.2, 0.3},
            {0.8, 0.9},
            0.5);
        const Value radialValue = Value(radialGradient);
        dflatbuffers::FlatBufferBuilder radialBuilder;
        radialBuilder.Finish(pack(radialBuilder, radialValue));
        const Value unpackedRadialValue =
            unpack(GetValueF(radialBuilder.GetBufferPointer()));
        const GradientColor unpackedRadial = (GradientColor)unpackedRadialValue;
        XCTAssertEqual(radialGradient.type, unpackedRadial.type);
        XCTAssertEqual(
            radialGradient.gradientStops.size(),
            unpackedRadial.gradientStops.size());
        XCTAssertEqual(
            radialGradient.gradientStops[0].position,
            unpackedRadial.gradientStops[0].position);
        XCTAssertEqual(
            radialGradient.gradientStops[0].color.x,
            unpackedRadial.gradientStops[0].color.x);
        XCTAssertEqual(
            radialGradient.gradientStops[1].position,
            unpackedRadial.gradientStops[1].position);
        XCTAssertEqual(
            radialGradient.gradientStops[1].color.z,
            unpackedRadial.gradientStops[1].color.z);
        XCTAssertEqual(
            radialGradient.getStartPosition().x,
            unpackedRadial.getStartPosition().x);
        XCTAssertEqual(
            radialGradient.getStartPosition().y,
            unpackedRadial.getStartPosition().y);
        XCTAssertEqual(
            radialGradient.getEndPosition().x,
            unpackedRadial.getEndPosition().x);
        XCTAssertEqual(
            radialGradient.getEndPosition().y,
            unpackedRadial.getEndPosition().y);
        XCTAssertEqual(radialGradient.ratio, unpackedRadial.ratio);
        break;
      }
    }

    typeTestCount++;
  }

  // Just for sanity!
  XCTAssertGreaterThan(
      typeTestCount, 0, @"Did not test any types, something must be wrong!");
}

- (void)testValueSourcePortIDSerialization {
  // Only test where source ports are enabled.
  if (!diamond::flags::trackValueSourcePorts()) {
    return;
  }

  using diamond::engine::Float;
  using diamond::engine::GetValueF;
  using diamond::engine::PortID;
  using diamond::engine::Value;

  // No sourcePortID specified should be 0
  {
    const Value value = Value(Float(0.1));

    dflatbuffers::FlatBufferBuilder builder;
    builder.Finish(pack(builder, value));

    const Value unpackedValue = unpack(GetValueF(builder.GetBufferPointer()));
    XCTAssertEqual(0, unpackedValue.sourcePortID());
  }

  // Specified sourcePortID should be persisted
  {
    const PortID customSourcePortID = 12345;
    Value value = Value(Float(0.1));
    value.setSourcePortIDIfNotSet(customSourcePortID);

    dflatbuffers::FlatBufferBuilder builder;
    builder.Finish(pack(builder, value));

    const Value unpackedValue = unpack(GetValueF(builder.GetBufferPointer()));
    XCTAssertEqual(customSourcePortID, unpackedValue.sourcePortID());
  }
}

- (void)testTypeInfoSelialization {
  diamond::engine::TypeInfo typeInfo{
      diamond::engine::Type::INTEGER,
      diamond::engine::SubtypeInteger::LoopIndex,
      diamond::engine::TypeInfo::MinimumValue(0),
      diamond::engine::TypeInfo::MaximumValue(10),
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(diamond::engine::pack(builder, typeInfo));
  diamond::engine::TypeInfo newTypeInfo = diamond::engine::unpack(
      diamond::engine::GetTypeInfoF(builder.GetBufferPointer()));
  XCTAssertEqual(diamond::engine::Type::INTEGER, newTypeInfo.type);
  XCTAssertEqual(
      to_underlying(diamond::engine::SubtypeInteger::LoopIndex),
      newTypeInfo.subtype);
  XCTAssertTrue(newTypeInfo.minimumValue.has_value());
  XCTAssertTrue(newTypeInfo.maximumValue.has_value());
  XCTAssertFalse(newTypeInfo.autoSentinelValue.has_value());
  XCTAssertEqual(0, (diamond::engine::Integer) * (newTypeInfo.minimumValue));
  XCTAssertEqual(10, (diamond::engine::Integer) * (newTypeInfo.maximumValue));
}

- (void)testConnectionSerialization {
  Connection sourceConnection{
      .fromPatch = 111,
      .fromPort = 555,
      .toPatch = 222,
      .toPort = 666,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, sourceConnection));
  Connection destinationConnection = unpack(
      dflatbuffers::GetRoot<diamond::engine::ConnectionF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(sourceConnection.fromPatch, destinationConnection.fromPatch);
  XCTAssertEqual(sourceConnection.fromPort, destinationConnection.fromPort);
  XCTAssertEqual(sourceConnection.toPatch, destinationConnection.toPatch);
  XCTAssertEqual(sourceConnection.toPort, destinationConnection.toPort);
}

- (void)testPortSerialization {
  Port sourcePort{
      .identifier = 111,
      .name = "name",
      .typeInfo =
          {
              Type::BOOLEAN,
          },
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, sourcePort));
  Port destinationPort = unpack(
      dflatbuffers::GetRoot<diamond::engine::PortF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(sourcePort.identifier, destinationPort.identifier);
  XCTAssertEqual(sourcePort.name, destinationPort.name);
}

- (void)testPatchSerialization {
  Port port111{
      .identifier = 111,
      .name = "input",
      .typeInfo =
          {
              Type::BOOLEAN,
          },
  };

  Port port222{
      .identifier = 222,
      .name = "output",
      .typeInfo =
          {
              Type::FLOAT,
          },
  };

  Patch patch{
      .name = "harry",
      .identifier = 1,
      .inputs =
          {
              port111,
          },
      .outputs =
          {
              port222,
          },
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, patch));
  Patch deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::PatchF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(patch.name, deserialized.name);
  XCTAssertEqual(patch.identifier, deserialized.identifier);
  XCTAssertEqual(port111.identifier, deserialized.inputs[0].identifier);
  XCTAssertEqual(port111.name, deserialized.inputs[0].name);
  XCTAssertEqual(port222.identifier, deserialized.outputs[0].identifier);
  XCTAssertEqual(port222.name, deserialized.outputs[0].name);
}

- (void)testSerializationSize {
  size_t sz = 1024;
  ResourceFile rf{
      .data = std::vector<uint8_t>(sz, uint8_t(1)),
  };

  assert(rf.data[sz - 1] == 1);
  assert(rf.data[0] == 1);

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, rf));
  ResourceFile deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::ResourceFileF>(
          builder.GetBufferPointer()));

  XCTAssertTrue(deserialized.data.size() == sz);
}

- (void)testTouchSerialization {
  diamond::map<ID, Touch> ancestorTouches;
  for (int i = 1; i < _MAX_ITER_; i++) {
    ancestorTouches.emplace(
        i,
        Touch{
            .layerLocation = FloatVec2{.x = Float(i), .y = Float(i)},
        });
  }

  Touch touch{
      .identifier = 111,
      .location = FloatVec2{.x = 0.0, .y = 0.0},
      .force = 3.1,
      .layerPath = diamond::engine::PatchIndexPath(101, 1),
      .layerLocation = FloatVec2{.x = -100.0, .y = 100.0},
      .ancestorTouches = ancestorTouches,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, touch));
  Touch deserialized = unpack(GetTouchF(builder.GetBufferPointer()));

  XCTAssertEqual(touch.identifier, deserialized.identifier);
  XCTAssertEqual(touch.force, deserialized.force);
  XCTAssertEqual(touch.layerPath, deserialized.layerPath);

  XCTAssertEqual(touch.location.x, deserialized.location.x);
  XCTAssertEqual(touch.location.y, deserialized.location.y);
  XCTAssertEqual(touch.layerLocation.x, deserialized.layerLocation.x);
  XCTAssertEqual(touch.layerLocation.y, deserialized.layerLocation.y);

  for (int i = 1; i < _MAX_ITER_; i++) {
    FloatVec2 f = touch.ancestorTouches[i].layerLocation;
    XCTAssertEqual(Float(i), f.x);
    XCTAssertEqual(Float(i), f.y);
  }
}

- (void)testFaceSerialization {
  Face face{
      .identifier = 101,
      .imageSize = FloatVec2{.x = 640.0, .y = 480.0},
      .facePosition = FloatVec2{.x = 40.0, .y = 80.0},
      .faceSize = FloatVec2{.x = 60.0, .y = 40.0},
      .faceAngle = 0.5,
      .leftEyePosition = FloatVec2{.x = 50.0, .y = 30.0},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, face));
  Face deserialized = unpack(GetFaceF(builder.GetBufferPointer()));

  XCTAssertEqual(face.identifier, deserialized.identifier);
  XCTAssertEqual(face.imageSize.x, deserialized.imageSize.x);
  XCTAssertEqual(face.imageSize.y, deserialized.imageSize.y);
  XCTAssertEqual(face.facePosition.x, deserialized.facePosition.x);
  XCTAssertEqual(face.facePosition.y, deserialized.facePosition.y);
  XCTAssertEqual(face.faceSize.x, deserialized.faceSize.x);
  XCTAssertEqual(face.faceSize.y, deserialized.faceSize.y);
  XCTAssertTrue(deserialized.faceAngle.has_value());
  XCTAssertEqual(*(face.faceAngle), *(deserialized.faceAngle));

  XCTAssertTrue(deserialized.leftEyePosition.has_value());
  XCTAssertEqual(face.leftEyePosition->x, deserialized.leftEyePosition->x);
  XCTAssertEqual(face.leftEyePosition->y, deserialized.leftEyePosition->y);

  XCTAssertFalse(deserialized.rightEyePosition.has_value());
  XCTAssertFalse(deserialized.mouthPosition.has_value());
}

- (void)testOptionalsSerialization {
  // We're going to test with Face again, because it has OptionalFloat and
  // std_optional optionals
  Face faceOptional{
      .identifier = 101,
      .imageSize = FloatVec2{.x = 640.0, .y = 480.0},
      .facePosition = FloatVec2{.x = 40.0, .y = 80.0},
      .faceSize = FloatVec2{.x = 60.0, .y = 40.0},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, faceOptional));
  Face deserialized = unpack(GetFaceF(builder.GetBufferPointer()));

  XCTAssertFalse(deserialized.faceAngle.has_value());
  XCTAssertFalse(deserialized.leftEyePosition.has_value());

  XCTAssertFalse(deserialized.rightEyePosition.has_value());
  XCTAssertFalse(deserialized.mouthPosition.has_value());
}

- (void)testGameControllerSerialization {
  GameController gc{
      .connected = true,
      .buttonA = true,
      .dPad = FloatVec2{.x = 40.0, .y = 80.0},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, gc));
  GameController deserialized =
      unpack(GetGameControllerF(builder.GetBufferPointer()));

  XCTAssertTrue(deserialized.connected);
  XCTAssertTrue(deserialized.buttonA);
  XCTAssertFalse(deserialized.buttonB);
  XCTAssertEqual(gc.dPad.x, deserialized.dPad.x);
  XCTAssertEqual(gc.dPad.y, deserialized.dPad.y);
}

- (void)testTimedAssetInfoSerialization {
  TimedAssetInfo tai{
      .duration = 23.4,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, tai));
  TimedAssetInfo deserialized =
      unpack(GetTimedAssetInfoF(builder.GetBufferPointer()));

  XCTAssertTrue(deserialized.duration.has_value());
  XCTAssertFalse(deserialized.currentTime.has_value());
  XCTAssertFalse(deserialized.naturalSize.has_value());
  XCTAssertEqual(*(tai.duration), *(deserialized.duration));
}

- (void)testMapViewOutputSerialization {
  MapViewOutput output{
      .loading = true,
      .regionChangeSequence = 42,
      .visibleCenter = {37.0, -122.0},
      .visibleSpan = {0.5, 0.25},
      .locatingUser = true,
      .userLocationAvailable = true,
      .userLocation = {37.1, -122.1},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, output));
  const MapViewOutput deserialized =
      unpack(GetMapViewOutputF(builder.GetBufferPointer()));

  XCTAssertEqual(output, deserialized);
}

- (void)testClientStatePrefersPrimaryMapViewOutputsAndDoesNotPersistThem {
  const PatchIndexPath path(123, 0);
  ClientState primary;
  primary.isPrimary = true;
  primary.mapViewOutputs[path].visibleCenter = {1.0, 2.0};

  ClientState secondary;
  secondary.mapViewOutputs[path].visibleCenter = {3.0, 4.0};

  ClientState combined = secondary;
  combined.addOtherClientState(primary);
  XCTAssertEqual(combined.mapViewOutputs, primary.mapViewOutputs);

  combined = primary;
  combined.addOtherClientState(secondary);
  XCTAssertEqual(combined.mapViewOutputs, primary.mapViewOutputs);

  ClientState emptyPrimary;
  emptyPrimary.isPrimary = true;
  combined = secondary;
  combined.addOtherClientState(emptyPrimary);
  XCTAssertEqual(combined.mapViewOutputs, secondary.mapViewOutputs);

  XCTAssertTrue(primary.newKeepingPersistentData()->mapViewOutputs.empty());
}

- (void)testClientButtonsSerialization {
  ClientButtons clientButtons{
      .browserBackButton = true,
      .browserForwardButton = false,
      .hardwareBackButton = false,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, clientButtons));
  ClientButtons deserialized =
      unpack(GetClientButtonsF(builder.GetBufferPointer()));

  XCTAssertTrue(deserialized.browserBackButton);
  XCTAssertFalse(deserialized.browserForwardButton);
  XCTAssertFalse(deserialized.hardwareBackButton);
}

- (void)testRenderLayerSerialization {
  RenderLayer layer = RenderLayer();
  layer.type = RenderLayerType::GRADIENT;
  layer.layerPath = PatchIndexPath(123, 0);
  layer.wantsHover = true;
  layer.isOcclusionCulled = true;
  layer.position = FloatVec3{.x = 60.0, .y = 40.0, .z = 0.0};
  layer.scale = {0.5, 0.5, 0.5};
  layer.backgroundColor =
      GradientColor({.x = 1.0, .y = 0.0, .z = 0.0, .w = 1.0});

  ShadowSettings shadow{
      .opacity = 0.8,
      .radius = 1.3,
      .offset = FloatVec2{.x = 3.0, .y = 4.0},
      .color = GradientColor({.x = 0.1, .y = 0.1, .z = 0.1, .w = 1.0}),
  };
  layer.shadow = shadow;

  GradientSettings gradient{
      .gradient = GradientColor(
          {
              GradientStop{
                  0.4, FloatVec4{.x = 0.1, .y = 0.4, .z = 0.1, .w = 1.0}},
              GradientStop{
                  0.6, FloatVec4{.x = 0.1, .y = 0.1, .z = 0.7, .w = 1.0}},
          },
          GradientColorType::RADIAL,
          {0.4, 0.0},
          {0.6, 0.9},
          0.75),
  };
  layer.gradient = gradient;

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, layer));
  RenderLayer deserialized =
      unpack(GetRenderLayerF(builder.GetBufferPointer()));

  XCTAssertEqual(layer.type, deserialized.type);
  XCTAssertEqual(layer.layerPath, deserialized.layerPath);
  XCTAssertEqual(layer.scale, deserialized.scale);
  XCTAssertEqual(layer.opacity, deserialized.opacity);

  XCTAssertTrue(deserialized.wantsHover);
  XCTAssertFalse(deserialized.hitTest);
  XCTAssertFalse(deserialized.isPartOfLayoutSystem);
  XCTAssertTrue(deserialized.isOcclusionCulled);

  XCTAssertEqual(layer.position.x, deserialized.position.x);
  XCTAssertEqual(layer.position.y, deserialized.position.y);
  XCTAssertEqual(layer.position.z, deserialized.position.z);

  XCTAssertEqual(layer.pivot.x, deserialized.pivot.x);
  XCTAssertEqual(layer.pivot.y, deserialized.pivot.y);
  XCTAssertEqual(layer.pivot.z, deserialized.pivot.z);

  XCTAssertEqual(layer.size.x, deserialized.size.x);
  XCTAssertEqual(layer.size.y, deserialized.size.y);

  XCTAssertTrue(deserialized.shadow.has_value());
  XCTAssertTrue(deserialized.gradient.has_value());

  XCTAssertFalse(deserialized.particles.has_value());
  XCTAssertFalse(deserialized.stroke.has_value());
  XCTAssertFalse(deserialized.video.has_value());
  XCTAssertFalse(deserialized.path.has_value());
  XCTAssertFalse(deserialized.blur.has_value());
  XCTAssertFalse(deserialized.text.has_value());

  XCTAssertEqual(layer.shadow->opacity, deserialized.shadow->opacity);
  XCTAssertEqual(layer.shadow->radius, deserialized.shadow->radius);
  XCTAssertEqual(layer.shadow->offset.x, deserialized.shadow->offset.x);
  XCTAssertEqual(layer.shadow->offset.y, deserialized.shadow->offset.y);
  XCTAssertEqual(
      layer.shadow->color.getFirstColor().x,
      deserialized.shadow->color.getFirstColor().x);
  XCTAssertEqual(
      layer.shadow->color.getFirstColor().z,
      deserialized.shadow->color.getFirstColor().z);

  XCTAssertEqual(
      layer.gradient->gradient.type, deserialized.gradient->gradient.type);

  // Gradient start and end positions
  XCTAssertEqual(
      layer.gradient->gradient.getStartPosition().x,
      deserialized.gradient->gradient.getStartPosition().x);
  XCTAssertEqual(
      layer.gradient->gradient.getStartPosition().y,
      deserialized.gradient->gradient.getStartPosition().y);
  XCTAssertEqual(
      layer.gradient->gradient.getEndPosition().x,
      deserialized.gradient->gradient.getEndPosition().x);
  XCTAssertEqual(
      layer.gradient->gradient.getEndPosition().y,
      deserialized.gradient->gradient.getEndPosition().y);

  // Gradient ratio
  XCTAssertEqual(
      layer.gradient->gradient.ratio, deserialized.gradient->gradient.ratio);

  // Gradient stop positions
  XCTAssertEqual(
      layer.gradient->gradient.gradientStops[0].position,
      deserialized.gradient->gradient.gradientStops[0].position);
  XCTAssertEqual(
      layer.gradient->gradient.gradientStops[1].position,
      deserialized.gradient->gradient.gradientStops[1].position);

  // Gradient stop colors
  XCTAssertEqual(
      layer.gradient->gradient.gradientStops[0].color.y,
      deserialized.gradient->gradient.gradientStops[0].color.y);
  XCTAssertEqual(
      layer.gradient->gradient.gradientStops[1].color.y,
      deserialized.gradient->gradient.gradientStops[1].color.y);
}

- (void)testRenderLayerHierarchySerialization {
  RenderLayerHierarchy rlh1{};
  rlh1.layerPath = PatchIndexPath(101, 0);

  RenderLayerHierarchy rlh2{};
  rlh2.layerPath = PatchIndexPath(102, 0);
  rlh2.sublayers.push_back(rlh1);

  RenderLayerHierarchy rlh3{};
  rlh3.layerPath = PatchIndexPath(103, 0);
  rlh3.sublayers.push_back(rlh2);

  RenderLayerHierarchy rlh4{};
  rlh4.layerPath = PatchIndexPath(104, 0);
  rlh4.maskedLayers.push_back(rlh3);

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, rlh4));
  RenderLayerHierarchy deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::RenderLayerHierarchyF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(rlh4.layerPath, deserialized.layerPath);
  XCTAssertEqual(
      rlh4.maskedLayers[0].layerPath, deserialized.maskedLayers[0].layerPath);
  XCTAssertEqual(
      rlh2.layerPath, deserialized.maskedLayers[0].sublayers[0].layerPath);
  XCTAssertEqual(
      rlh1.layerPath,
      deserialized.maskedLayers[0].sublayers[0].sublayers[0].layerPath);
}

- (void)testRenderStateSerialization {
  RenderState state{};

  RenderLayer r1 = RenderLayer();
  r1.layerPath = PatchIndexPath(101, 0);
  state.addLayer(r1);

  RenderLayer r2 = RenderLayer();
  r2.layerPath = PatchIndexPath(101, 1);
  state.addLayer(r2);

  RenderLayerHierarchy rlh{};
  rlh.layerPath = r1.layerPath;
  state.setRootHierarchy(rlh);

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, state));
  RenderState deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::RenderStateF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(rlh.layerPath, deserialized.rootHierarchy().layerPath);
}

- (void)testRenderTextSerialization {
  RendererTextInputStatus rtis{
      .editingTextLayerPath = PatchIndexPath(124, 1),
      .currentText = "hello",
      .keyboard = KeyboardType::WebSearch,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, rtis));
  RendererTextInputStatus rtis2 = unpack(
      dflatbuffers::GetRoot<diamond::engine::RendererTextInputStatusF>(
          builder.GetBufferPointer()));

  RendererTextInput rti{
      .layerPath = PatchIndexPath(432, 1),
      .lastChangedFrame = 345,
      .text = "bye",
      .enterPressed = true,
  };

  dflatbuffers::FlatBufferBuilder builder2;
  builder2.Finish(pack(builder2, rti));
  RendererTextInput rti2 = unpack(
      dflatbuffers::GetRoot<diamond::engine::RendererTextInputF>(
          builder2.GetBufferPointer()));

  XCTAssertEqual(rtis.editingTextLayerPath, rtis2.editingTextLayerPath);
  XCTAssertEqual(rtis.currentText, rtis2.currentText);
  XCTAssertEqual(rtis.keyboard, rtis2.keyboard);

  XCTAssertEqual(rti.layerPath, rti2.layerPath);
  XCTAssertEqual(rti.lastChangedFrame, rti2.lastChangedFrame);
  XCTAssertEqual(rti.text, rti2.text);
  XCTAssertEqual(rti.enterPressed, rti2.enterPressed);
}

- (void)testPlayingSoundsSerialization {
  SoundSettings ss{
      .playerPath = PatchIndexPath(1000, 1),
      .sound = 3,
      .play = true,
      .reset = false,
      .loop = true,
      .volume = 0.9,
      .rate = 1.0,
      .pan = 0.7,
  };

  PlayingSounds play{
      .settings = {ss},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, play));
  PlayingSounds deserialized =
      unpack(GetPlayingSoundsF(builder.GetBufferPointer()));

  XCTAssertEqual(ss.playerPath, deserialized.settings[0].playerPath);
  XCTAssertEqual(ss.sound, deserialized.settings[0].sound);
  XCTAssertEqual(ss.play, deserialized.settings[0].play);
  XCTAssertEqual(ss.reset, deserialized.settings[0].reset);
  XCTAssertEqual(ss.loop, deserialized.settings[0].loop);
  XCTAssertEqual(ss.volume, deserialized.settings[0].volume);
  XCTAssertEqual(ss.rate, deserialized.settings[0].rate);
  XCTAssertEqual(ss.pan, deserialized.settings[0].pan);
}

- (void)testHapticSerialization {
  HapticSettings hs{
      .playerPath = PatchIndexPath(1000, 1),
      .lastPlayFrameNumber = 3324234234,
      .type = HapticType::iOS_ImpactHeavy,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, hs));
  HapticSettings deserialized =
      unpack(GetHapticSettingsF(builder.GetBufferPointer()));
  XCTAssertEqual(hs.playerPath, deserialized.playerPath);
  XCTAssertEqual(hs.lastPlayFrameNumber, deserialized.lastPlayFrameNumber);
  XCTAssertEqual(hs.type, deserialized.type);
}

- (void)testResourceFileSerialization {
  ResourceFile f{
      .type = ResourceFileType::MAIN,
      .cacheFileName = "cache",
      .sourceFilePath = "source",
      .dataOffset = 0,
      .dataSize = _MAX_ITER_,
  };
  for (uint8_t i = 0; i < _MAX_ITER_; i++) {
    f.data.push_back(i);
  }

  ResourceFile b{
      .type = ResourceFileType::BOOKMARK,
      .cacheFileName = "cache",
      .sourceFilePath = "bookmark",
      .dataOffset = 0,
      .dataSize = _MAX_ITER_,
  };
  for (uint8_t i = 0; i < _MAX_ITER_; i++) {
    b.data.push_back(i);
  }

  SoundResourceData sound{
      .container = MediaContainer::WAV,
      .duration = 0.7,
      .file = f,
      .bookmark = b,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, sound));
  SoundResourceData deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::SoundResourceDataF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(sound.container, deserialized.container);
  XCTAssertEqual(sound.duration, deserialized.duration);

  XCTAssertEqual(f.type, deserialized.file.type);
  XCTAssertEqual(f.cacheFileName, deserialized.file.cacheFileName);
  XCTAssertEqual(f.sourceFilePath, deserialized.file.sourceFilePath);
  XCTAssertEqual(f.dataOffset, deserialized.file.dataOffset);
  XCTAssertEqual(f.dataSize, deserialized.file.dataSize);
  for (uint8_t i = 0; i < _MAX_ITER_; i++) {
    XCTAssertEqual(i, deserialized.file.data.at(i));
  }

  XCTAssertEqual(b.type, deserialized.bookmark.type);
  XCTAssertEqual(b.cacheFileName, deserialized.bookmark.cacheFileName);
  XCTAssertEqual(b.sourceFilePath, deserialized.bookmark.sourceFilePath);
  XCTAssertEqual(b.dataOffset, deserialized.bookmark.dataOffset);
  XCTAssertEqual(b.dataSize, deserialized.bookmark.dataSize);
  for (uint8_t i = 0; i < _MAX_ITER_; i++) {
    XCTAssertEqual(i, deserialized.bookmark.data.at(i));
  }
}

- (void)testResourceFileReferenceSerialization {
  ResourceInfo ref{
      .opaque = 92487434,
      .resourceType = Type::IMAGE,
      .imageFormat = ImageFormat::PNG,
      .width = 1920,
      .height = 1080,
      .scale = 1.0,
      .name = "image",
      .fileName = "image.png",
      .bookmarkName = "bookmark.png",
      .previewName = "preview.png",
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, ref));
  ResourceInfo deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::ResourceInfoF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(ref.opaque, deserialized.opaque);
  XCTAssertEqual(ref.resourceType, deserialized.resourceType);
  XCTAssertEqual(ref.imageFormat, deserialized.imageFormat);
  XCTAssertEqual(ref.width, deserialized.width);
  XCTAssertEqual(ref.height, deserialized.height);
  XCTAssertEqual(ref.scale, deserialized.scale);
  XCTAssertEqual(ref.name, deserialized.name);
  XCTAssertEqual(ref.fileName, deserialized.fileName);
  XCTAssertEqual(ref.bookmarkName, deserialized.bookmarkName);
  XCTAssertEqual(ref.previewName, deserialized.previewName);
}

- (void)testMediaCapturesSerialization {
  PatchIndexPath recorderPath = PatchIndexPath(1234567890, 1);

  CaptureSettings cs{
      .recorderPath = recorderPath,
      .recorderType = RecorderType::CAMERA,
      .enabled = true,
      .cameraType = CameraType::FrontFacing,
      .recordSoundRequestNum = 2,
      .recordVideoRequestNum = 1,
      .captureImageRequestNum = 100,
  };

  MediaCaptures media{
      .settings = {cs},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, media));
  MediaCaptures deserialized =
      unpack(GetMediaCapturesF(builder.GetBufferPointer()));

  XCTAssertEqual(cs.recorderPath, deserialized.settings[0].recorderPath);
  XCTAssertEqual(cs.recorderType, deserialized.settings[0].recorderType);
  XCTAssertEqual(cs.enabled, deserialized.settings[0].enabled);
  XCTAssertEqual(cs.cameraType, deserialized.settings[0].cameraType);
  XCTAssertEqual(
      cs.recordSoundRequestNum, deserialized.settings[0].recordSoundRequestNum);
  XCTAssertEqual(
      cs.recordVideoRequestNum, deserialized.settings[0].recordVideoRequestNum);
  XCTAssertEqual(
      cs.captureImageRequestNum,
      deserialized.settings[0].captureImageRequestNum);
}

- (void)testRenderBrowserSerialization {
  RendererBrowserInfo bi{
      .showBrowserChrome = true,
      .enableBackButton = false,
      .addressBarText = "search...",
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, bi));
  RendererBrowserInfo deserialized =
      unpack(GetRendererBrowserInfoF(builder.GetBufferPointer()));

  XCTAssertEqual(bi.showBrowserChrome, deserialized.showBrowserChrome);
  XCTAssertEqual(bi.enableBackButton, deserialized.enableBackButton);
  XCTAssertEqual(bi.enableForwardButton, deserialized.enableForwardButton);
  XCTAssertEqual(bi.addressBarText, deserialized.addressBarText);
}

- (void)testRenderMotionSerialization {
  RendererMotionInfo mi{
      .hasAccelerationData = true,
      .hasRotationData = true,
      .acceleration = FloatVec3{.x = 60.0, .y = 40.0, .z = 0.0},
      .rotationRate = FloatVec3{.x = -1.0, .y = 0.0, .z = 0.3},
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, mi));
  RendererMotionInfo deserialized =
      unpack(GetRendererMotionInfoF(builder.GetBufferPointer()));

  XCTAssertEqual(mi.hasAccelerationData, deserialized.hasAccelerationData);
  XCTAssertEqual(mi.hasRotationData, deserialized.hasRotationData);

  XCTAssertEqual(mi.acceleration.x, deserialized.acceleration.x);
  XCTAssertEqual(mi.acceleration.y, deserialized.acceleration.y);
  XCTAssertEqual(mi.acceleration.z, deserialized.acceleration.z);

  XCTAssertEqual(mi.rotationRate.x, deserialized.rotationRate.x);
  XCTAssertEqual(mi.rotationRate.y, deserialized.rotationRate.y);
  XCTAssertEqual(mi.rotationRate.z, deserialized.rotationRate.z);
}

- (void)testDeviceOrientationSerialization {
  DeviceOrientationState state{
      .deviceOrientation = DeviceOrientation::DeviceLandscapeRight,
      .interfaceOrientation = InterfaceOrientationInvalid,
      .defaultInterfaceOrientation = InterfaceOrientation::InterfacePortrait,
      .supportedInterfaceOrientations =
          InterfaceOrientationMask::InterfacePortraitMask,
      .supportedDeviceOrientations = DeviceOrientationMask::DevicePortraitMask,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, state));
  DeviceOrientationState deserialized =
      unpack(GetDeviceOrientationStateF(builder.GetBufferPointer()));

  XCTAssertEqual(state.deviceOrientation, deserialized.deviceOrientation);
  XCTAssertEqual(state.interfaceOrientation, deserialized.interfaceOrientation);
  XCTAssertEqual(
      state.defaultInterfaceOrientation,
      deserialized.defaultInterfaceOrientation);
  XCTAssertEqual(
      state.supportedInterfaceOrientations,
      deserialized.supportedInterfaceOrientations);
  XCTAssertEqual(
      state.supportedDeviceOrientations,
      deserialized.supportedDeviceOrientations);
}

- (void)testWireRendererSerialization {
  Touch touch{
      .identifier = 111,
      .location = FloatVec2{.x = 0.0, .y = 0.0},
      .force = 3.1,
      .layerPath = diamond::engine::PatchIndexPath(101, 1),
      .layerLocation = FloatVec2{.x = -100.0, .y = 100.0},
  };

  WireRendererUpdateInputRequest req{
      .isPrimary = true,
      .mousePosition = touch,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, req));
  WireRendererUpdateInputRequest deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::WireRendererUpdateInputRequestF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(req.isPrimary, deserialized.isPrimary);
  XCTAssertTrue(deserialized.mousePosition.has_value());
  XCTAssertEqual(req.mousePosition->force, deserialized.mousePosition->force);
}

- (void)testWireCompositionsSerialization {
  WireReceiveCompositionResourceRequest req{
      .compositionName = "composition",
      .resourceName = "resource",
      .resourceSize = 123,
  };

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, req));
  WireReceiveCompositionResourceRequest deserialized = unpack(
      dflatbuffers::GetRoot<
          diamond::engine::WireReceiveCompositionResourceRequestF>(
          builder.GetBufferPointer()));

  XCTAssertEqual(req.compositionName, deserialized.compositionName);
  XCTAssertEqual(req.resourceName, deserialized.resourceName);
  XCTAssertEqual(req.resourceSize, deserialized.resourceSize);
}

- (void)testStringDataVectorSerialization {
  folly::F14FastMap<std::string, std::vector<uint8_t>> mapData;
  for (uint8_t i = 0; i < _MAX_ITER_; i++) {
    std::vector<uint8_t> data;
    for (uint8_t j = 0; j < _MAX_ITER_; j++) {
      data.push_back((uint8_t)(j + i));
    }
    mapData.emplace(std::to_string(i), data);
  }

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, mapData));
  folly::F14FastMap<std::string, std::vector<uint8_t>> deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::SerializedF>(
          builder.GetBufferPointer()));

  for (uint8_t i = 0; i < _MAX_ITER_; i++) {
    std::vector<uint8_t> data;
    std::string strIndex = std::to_string(i);
    XCTAssertEqual(_MAX_ITER_, deserialized[strIndex].size());
    for (uint8_t j = 0; j < _MAX_ITER_; j++) {
      XCTAssertEqual(j + i, (uint8_t)deserialized[strIndex][j]);
    }
  }
}

- (void)testMapIDValueSerialization {
  DValueMap mapData;
  for (int i = 1; i <= _MAX_ITER_; i++) {
    mapData.emplace(i * 1000, Value(i));
  }

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, mapData));
  DValueMap deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::MapIDValue>(
          builder.GetBufferPointer()));

  for (int i = 1; i <= _MAX_ITER_; i++) {
    XCTAssertEqual(
        diamond::engine::Type::INTEGER, deserialized[i * 1000].type());
    XCTAssertEqual(i, (diamond::engine::Integer)deserialized[i * 1000]);
  }
}

- (void)testMapIDLoopSerialization {
  DLoopMap mapData;
  for (int i = 0; i < _MAX_ITER_; i++) {
    Loop data;
    for (int j = 0; j < _MAX_ITER_; j++) {
      data.push_back(Value(j + i));
    }
    mapData.emplace(i * 1000, data);
  }

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, mapData));
  DLoopMap deserialized = unpack(
      dflatbuffers::GetRoot<diamond::engine::MapIDLoop>(
          builder.GetBufferPointer()));

  for (int i = 0; i < _MAX_ITER_; i++) {
    Loop data;
    int index = i * 1000;
    XCTAssertEqual(_MAX_ITER_, deserialized[index].size());
    for (int j = 0; j < _MAX_ITER_; j++) {
      XCTAssertEqual(
          diamond::engine::Type::INTEGER, deserialized[index][j].type());
      XCTAssertEqual(j + i, (diamond::engine::Integer)deserialized[index][j]);
    }
  }
}

@end
