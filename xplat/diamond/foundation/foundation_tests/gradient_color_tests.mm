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

#import <diamond/foundation/gradient_color_utils.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/unstructured.h>

using namespace diamond::engine;

static const double kGradientColorTestTolerance = 0.0001;

@interface GradientColorTests : XCTestCase

@end

@implementation GradientColorTests

#pragma mark - parseGradientStop Tests

- (void)testParseGradientStop_ValidColorAndProgress {
  const Unstructured::Map stopMap = {
      {"color", Unstructured("#FF0000")},
      {"progress", Unstructured((Float)0.5)},
  };

  const GradientStop result = parseGradientStop(stopMap);

  XCTAssertEqualWithAccuracy(result.position, 0.5, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.x, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.w, 1.0, kGradientColorTestTolerance);
}

- (void)testParseGradientStop_MissingColor {
  const Unstructured::Map stopMap = {
      {"progress", Unstructured((Float)0.75)},
  };

  const GradientStop result = parseGradientStop(stopMap);

  XCTAssertEqualWithAccuracy(
      result.position, 0.75, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.w, 1.0, kGradientColorTestTolerance);
}

- (void)testParseGradientStop_MissingProgress {
  const Unstructured::Map stopMap = {
      {"color", Unstructured("#00FF00")},
  };

  const GradientStop result = parseGradientStop(stopMap);

  XCTAssertEqualWithAccuracy(result.position, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.y, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.w, 1.0, kGradientColorTestTolerance);
}

- (void)testParseGradientStop_IntegerProgress {
  const Unstructured::Map stopMap = {
      {"color", Unstructured("#0000FF")},
      {"progress", Unstructured((Integer)1)},
  };

  const GradientStop result = parseGradientStop(stopMap);

  XCTAssertEqualWithAccuracy(result.position, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.z, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.w, 1.0, kGradientColorTestTolerance);
}

- (void)testParseGradientStop_EmptyMap {
  const Unstructured::Map stopMap = {};

  const GradientStop result = parseGradientStop(stopMap);

  XCTAssertEqualWithAccuracy(result.position, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.color.w, 1.0, kGradientColorTestTolerance);
}

- (void)testParseGradientStop_ColorWithAlpha {
  const Unstructured::Map stopMap = {
      {"color", Unstructured("#80FF000080")},
      {"progress", Unstructured((Float)0.25)},
  };

  const GradientStop result = parseGradientStop(stopMap);

  XCTAssertEqualWithAccuracy(
      result.position, 0.25, kGradientColorTestTolerance);
}

#pragma mark - parsePointFromUnstructured Tests

- (void)testParsePointFromUnstructured_ValidXAndY {
  const Unstructured::Map pointMap = {
      {"x", Unstructured((Float)10.5)},
      {"y", Unstructured((Float)20.5)},
  };
  const diamond::engine::Point defaultValue = {0.0, 0.0};

  const diamond::engine::Point result =
      parsePointFromUnstructured(pointMap, defaultValue);

  XCTAssertEqualWithAccuracy(result.x, 10.5, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 20.5, kGradientColorTestTolerance);
}

- (void)testParsePointFromUnstructured_OnlyXProvided {
  const Unstructured::Map pointMap = {
      {"x", Unstructured((Float)15.0)},
  };
  const diamond::engine::Point defaultValue = {5.0, 5.0};

  const diamond::engine::Point result =
      parsePointFromUnstructured(pointMap, defaultValue);

  XCTAssertEqualWithAccuracy(result.x, 15.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 5.0, kGradientColorTestTolerance);
}

- (void)testParsePointFromUnstructured_OnlyYProvided {
  const Unstructured::Map pointMap = {
      {"y", Unstructured((Float)25.0)},
  };
  const diamond::engine::Point defaultValue = {10.0, 10.0};

  const diamond::engine::Point result =
      parsePointFromUnstructured(pointMap, defaultValue);

  XCTAssertEqualWithAccuracy(result.x, 10.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 25.0, kGradientColorTestTolerance);
}

- (void)testParsePointFromUnstructured_IntegerValues {
  const Unstructured::Map pointMap = {
      {"x", Unstructured((Integer)100)},
      {"y", Unstructured((Integer)200)},
  };
  const diamond::engine::Point defaultValue = {0.0, 0.0};

  const diamond::engine::Point result =
      parsePointFromUnstructured(pointMap, defaultValue);

  XCTAssertEqualWithAccuracy(result.x, 100.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 200.0, kGradientColorTestTolerance);
}

- (void)testParsePointFromUnstructured_EmptyMapReturnsDefault {
  const Unstructured::Map pointMap = {};
  const diamond::engine::Point defaultValue = {50.0, 75.0};

  const diamond::engine::Point result =
      parsePointFromUnstructured(pointMap, defaultValue);

  XCTAssertEqualWithAccuracy(result.x, 50.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 75.0, kGradientColorTestTolerance);
}

- (void)testParsePointFromUnstructured_NegativeValues {
  const Unstructured::Map pointMap = {
      {"x", Unstructured((Float)-5.5)},
      {"y", Unstructured((Float)-10.5)},
  };
  const diamond::engine::Point defaultValue = {0.0, 0.0};

  const diamond::engine::Point result =
      parsePointFromUnstructured(pointMap, defaultValue);

  XCTAssertEqualWithAccuracy(result.x, -5.5, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, -10.5, kGradientColorTestTolerance);
}

#pragma mark - parseGradientColorType Tests

- (void)testParseGradientColorType_Linear {
  const GradientColorType result = parseGradientColorType("linear");

  XCTAssertEqual(result, GradientColorType::LINEAR);
}

- (void)testParseGradientColorType_Radial {
  const GradientColorType result = parseGradientColorType("radial");

  XCTAssertEqual(result, GradientColorType::RADIAL);
}

- (void)testParseGradientColorType_UnknownReturnsDefault {
  const GradientColorType result = parseGradientColorType("unknown");

  XCTAssertEqual(result, GradientColorType::NONE);
}

- (void)testParseGradientColorType_EmptyStringReturnsDefault {
  const GradientColorType result = parseGradientColorType("");

  XCTAssertEqual(result, GradientColorType::NONE);
}

- (void)testParseGradientColorType_CustomDefaultValue {
  const GradientColorType result =
      parseGradientColorType("invalid", GradientColorType::LINEAR);

  XCTAssertEqual(result, GradientColorType::LINEAR);
}

- (void)testParseGradientColorType_CaseSensitive {
  const GradientColorType linearUpper = parseGradientColorType("LINEAR");
  const GradientColorType radialUpper = parseGradientColorType("RADIAL");

  XCTAssertEqual(linearUpper, GradientColorType::NONE);
  XCTAssertEqual(radialUpper, GradientColorType::NONE);
}

#pragma mark - GradientColor::fromUnstructured Tests

- (void)testFromUnstructured_NonMapReturnsEmpty {
  const Unstructured u("not a map");

  const GradientColor result = GradientColor::fromUnstructured(u);

  XCTAssertTrue(result.isEmpty());
}

- (void)testFromUnstructured_EmptyMapReturnsEmpty {
  const Unstructured u(Unstructured::Map{});

  const GradientColor result = GradientColor::fromUnstructured(u);

  XCTAssertTrue(result.isEmpty());
}

- (void)testFromUnstructured_FullGradientWithRatio {
  const Unstructured u(
      Unstructured::Map{
          {"type", Unstructured("radial")},
          {"stops",
           Unstructured(
               Unstructured::Array{
                   Unstructured(
                       Unstructured::Map{
                           {"color", Unstructured("#FF0000")},
                           {"progress", Unstructured((Float)0.0)},
                       }),
                   Unstructured(
                       Unstructured::Map{
                           {"color", Unstructured("#0000FF")},
                           {"progress", Unstructured((Float)1.0)},
                       }),
               })},
          {"startPoint",
           Unstructured(
               Unstructured::Map{
                   {"x", Unstructured((Float)0.2)},
                   {"y", Unstructured((Float)0.3)},
               })},
          {"endPoint",
           Unstructured(
               Unstructured::Map{
                   {"x", Unstructured((Float)0.8)},
                   {"y", Unstructured((Float)0.9)},
               })},
          {"ratio", Unstructured((Float)0.5)},
      });

  const GradientColor result = GradientColor::fromUnstructured(u);

  XCTAssertEqual(result.type, GradientColorType::RADIAL);
  XCTAssertEqual(result.gradientStops.size(), (size_t)2);
  XCTAssertEqualWithAccuracy(
      result.gradientStops[0].position, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.gradientStops[0].color.x, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.gradientStops[1].position, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.gradientStops[1].color.z, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getStartPosition().x, 0.2, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getStartPosition().y, 0.3, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getEndPosition().x, 0.8, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getEndPosition().y, 0.9, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.ratio, 0.5, kGradientColorTestTolerance);
}

- (void)testFromUnstructured_WithoutRatioDefaultsToOne {
  const Unstructured u(
      Unstructured::Map{
          {"type", Unstructured("linear")},
          {"stops",
           Unstructured(
               Unstructured::Array{
                   Unstructured(
                       Unstructured::Map{
                           {"color", Unstructured("#FF0000")},
                           {"progress", Unstructured((Float)0.0)},
                       }),
                   Unstructured(
                       Unstructured::Map{
                           {"color", Unstructured("#00FF00")},
                           {"progress", Unstructured((Float)1.0)},
                       }),
               })},
      });

  const GradientColor result = GradientColor::fromUnstructured(u);

  XCTAssertEqual(result.type, GradientColorType::LINEAR);
  XCTAssertEqualWithAccuracy(result.ratio, 1.0, kGradientColorTestTolerance);
}

- (void)testFromUnstructured_IntegerRatio {
  const Unstructured u(
      Unstructured::Map{
          {"type", Unstructured("radial")},
          {"stops",
           Unstructured(
               Unstructured::Array{
                   Unstructured(
                       Unstructured::Map{
                           {"color", Unstructured("#FF0000")},
                           {"progress", Unstructured((Float)0.0)},
                       }),
               })},
          {"ratio", Unstructured((Integer)2)},
      });

  const GradientColor result = GradientColor::fromUnstructured(u);

  XCTAssertEqualWithAccuracy(result.ratio, 2.0, kGradientColorTestTolerance);
}

- (void)testFromUnstructured_DefaultStartAndEndPoints {
  const Unstructured u(
      Unstructured::Map{
          {"type", Unstructured("linear")},
          {"stops",
           Unstructured(
               Unstructured::Array{
                   Unstructured(
                       Unstructured::Map{
                           {"color", Unstructured("#FF0000")},
                           {"progress", Unstructured((Float)0.0)},
                       }),
               })},
      });

  const GradientColor result = GradientColor::fromUnstructured(u);

  XCTAssertEqualWithAccuracy(
      result.getStartPosition().x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getStartPosition().y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getEndPosition().x, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(
      result.getEndPosition().y, 1.0, kGradientColorTestTolerance);
}

#pragma mark - interpolateColorAtPosition Tests

- (void)testInterpolateColorAtPosition_MidpointBetweenTwoStops {
  const std::vector<GradientStop> stops = {
      {0.0, {1, 0, 0, 1}},
      {1.0, {0, 0, 1, 1}},
  };

  const Color result = interpolateColorAtPosition(stops, 0.5);

  XCTAssertEqualWithAccuracy(result.x, 0.5, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.z, 0.5, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.w, 1.0, kGradientColorTestTolerance);
}

- (void)testInterpolateColorAtPosition_AtExistingStop {
  const std::vector<GradientStop> stops = {
      {0.0, {1, 0, 0, 1}},
      {0.5, {0, 1, 0, 1}},
      {1.0, {0, 0, 1, 1}},
  };

  const Color result = interpolateColorAtPosition(stops, 0.5);

  XCTAssertEqualWithAccuracy(result.x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.w, 1.0, kGradientColorTestTolerance);
}

- (void)testInterpolateColorAtPosition_BeforeFirstStop {
  const std::vector<GradientStop> stops = {
      {0.5, {1, 0, 0, 1}},
      {1.0, {0, 0, 1, 1}},
  };

  const Color result = interpolateColorAtPosition(stops, 0.0);

  XCTAssertEqualWithAccuracy(result.x, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.w, 1.0, kGradientColorTestTolerance);
}

- (void)testInterpolateColorAtPosition_AfterLastStop {
  const std::vector<GradientStop> stops = {
      {0.0, {1, 0, 0, 1}},
      {0.5, {0, 1, 0, 1}},
  };

  const Color result = interpolateColorAtPosition(stops, 1.0);

  XCTAssertEqualWithAccuracy(result.x, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.z, 0.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.w, 1.0, kGradientColorTestTolerance);
}

- (void)testInterpolateColorAtPosition_EmptyStopsReturnsDefault {
  const std::vector<GradientStop> stops = {};

  const Color result = interpolateColorAtPosition(stops, 0.5);

  XCTAssertEqualWithAccuracy(result.x, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.z, 1.0, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.w, 1.0, kGradientColorTestTolerance);
}

- (void)testInterpolateColorAtPosition_SingleStopReturnsThatColor {
  const std::vector<GradientStop> stops = {
      {0.5, {0.2, 0.4, 0.6, 0.8}},
  };

  const Color result = interpolateColorAtPosition(stops, 0.0);

  XCTAssertEqualWithAccuracy(result.x, 0.2, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.y, 0.4, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.z, 0.6, kGradientColorTestTolerance);
  XCTAssertEqualWithAccuracy(result.w, 0.8, kGradientColorTestTolerance);
}

@end
