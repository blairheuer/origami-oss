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

#import <Common/DDocumentColors+JSON.h>
#import <Common/DEGradientColor+JSON.h>
#import <Common/DEGradientStop+JSON.h>

@interface DDocumentColorsJSONTests : XCTestCase
@end

@implementation DDocumentColorsJSONTests

#pragma mark - fromDictionaryRepresentation: Tests

- (void)testFromDictionary_WithCompleteDictionary_ParsesAllFields
{
  NSDictionary *stopDict = @{@"progress" : @(0.5), @"color" : @"#FF0000FF"};
  NSDictionary *solidColorDict = @{
    @"type" : @"linear",
    @"stops" : @[ stopDict ],
    @"startPoint" : @ {@"x" : @(0.1), @"y" : @(0.2)},
    @"endPoint" : @ {@"x" : @(0.8), @"y" : @(0.9)},
    @"ratio" : @(2.0),
  };
  NSDictionary *gradientColorDict = @{
    @"type" : @"radial",
    @"stops" : @[ stopDict ],
    @"startPoint" : @ {@"x" : @(0.3), @"y" : @(0.4)},
    @"endPoint" : @ {@"x" : @(0.6), @"y" : @(0.7)},
    @"ratio" : @(1.5),
  };
  NSDictionary *json = @{
    @"solidColors" : @[ solidColorDict ],
    @"gradientColors" : @[ gradientColorDict ],
    @"fileVersion" : @(1),
  };

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertNotNil(result, @"Should parse a valid dictionary");
  XCTAssertEqual(result.solidColors.count, 1u, @"Should have one solid color");
  XCTAssertEqual(result.gradientColors.count, 1u, @"Should have one gradient color");
  XCTAssertEqual(result.fileVersion, 1, @"Should parse file version");
  XCTAssertEqualObjects(result.solidColors.firstObject.type, @"linear", @"Solid color type should be linear");
  XCTAssertEqualObjects(result.gradientColors.firstObject.type, @"radial", @"Gradient color type should be radial");
}

- (void)testFromDictionary_WithEmptyDictionary_ReturnsEmptyArrays
{
  NSDictionary *json = @{};

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertNotNil(result, @"Should return a valid object even for empty input");
  XCTAssertEqual(result.solidColors.count, 0u, @"Should have no solid colors");
  XCTAssertEqual(result.gradientColors.count, 0u, @"Should have no gradient colors");
  XCTAssertEqual(result.fileVersion, 0, @"File version should default to 0 when missing");
}

- (void)testFromDictionary_WithMultipleSolidColors_ParsesAll
{
  NSDictionary *color1 = @{@"type" : @"linear", @"stops" : @[]};
  NSDictionary *color2 = @{@"type" : @"radial", @"stops" : @[]};
  NSDictionary *color3 = @{@"type" : @"none", @"stops" : @[]};
  NSDictionary *json = @{
    @"solidColors" : @[ color1, color2, color3 ],
    @"gradientColors" : @[],
    @"fileVersion" : @(1),
  };

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertEqual(result.solidColors.count, 3u, @"Should parse all three solid colors");
  XCTAssertEqualObjects(result.solidColors[0].type, @"linear", @"First color type should be linear");
  XCTAssertEqualObjects(result.solidColors[1].type, @"radial", @"Second color type should be radial");
  XCTAssertEqualObjects(result.solidColors[2].type, @"none", @"Third color type should be none");
}

- (void)testFromDictionary_WithInvalidItemsInArray_SkipsNonDictionaries
{
  NSDictionary *validColor = @{@"type" : @"linear", @"stops" : @[]};
  NSDictionary *json = @{
    @"solidColors" : @[ @"not_a_dict", validColor, @(42) ],
    @"gradientColors" : @[ @(123), @"string" ],
    @"fileVersion" : @(1),
  };

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertEqual(result.solidColors.count, 1u, @"Should only include valid dictionary entries");
  XCTAssertEqualObjects(result.solidColors.firstObject.type, @"linear", @"Valid entry should be parsed");
  XCTAssertEqual(result.gradientColors.count, 0u, @"Should skip all invalid gradient entries");
}

- (void)testFromDictionary_WithWrongTypeForArrayKeys_ReturnsEmptyArrays
{
  NSDictionary *json = @{
    @"solidColors" : @"not_an_array",
    @"gradientColors" : @(42),
    @"fileVersion" : @(1),
  };

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertEqual(result.solidColors.count, 0u, @"Non-array solidColors should result in empty array");
  XCTAssertEqual(result.gradientColors.count, 0u, @"Non-array gradientColors should result in empty array");
}

- (void)testFromDictionary_WithFileVersionAsString_ReturnsZeroVersion
{
  NSDictionary *json = @{
    @"solidColors" : @[],
    @"gradientColors" : @[],
    @"fileVersion" : @"not_a_number",
  };

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertEqual(result.fileVersion, 0, @"Non-numeric fileVersion should default to 0");
}

- (void)testFromDictionary_WithLargeFileVersion_ParsesCorrectly
{
  NSDictionary *json = @{
    @"solidColors" : @[],
    @"gradientColors" : @[],
    @"fileVersion" : @(999),
  };

  DDocumentColors *result = [DDocumentColors fromDictionaryRepresentation:json];

  XCTAssertEqual(result.fileVersion, 999, @"Should parse large file version values");
}

#pragma mark - dictionaryRepresentation Tests

- (void)testDictionaryRepresentation_WithPopulatedObject_SerializesAllFields
{
  DEGradientStop *stop = [[DEGradientStop alloc] initWithPosition:0.5 red:1.0 green:0.0 blue:0.0 alpha:1.0];
  DEGradientColor *solidColor = [[DEGradientColor alloc] initWithType:@"linear"
                                                                stops:@[ stop ]
                                                       startPositionX:0.1
                                                       startPositionY:0.2
                                                         endPositionX:0.8
                                                         endPositionY:0.9
                                                                ratio:2.0];
  DEGradientColor *gradientColor = [[DEGradientColor alloc] initWithType:@"radial"
                                                                   stops:@[ stop ]
                                                          startPositionX:0.3
                                                          startPositionY:0.4
                                                            endPositionX:0.6
                                                            endPositionY:0.7
                                                                   ratio:1.5];
  DDocumentColors *colors = [[DDocumentColors alloc] initWithSolidColors:@[ solidColor ]
                                                          gradientColors:@[ gradientColor ]
                                                             fileVersion:1];

  NSDictionary *dict = [colors dictionaryRepresentation];

  XCTAssertNotNil(dict, @"Should produce a dictionary");
  NSArray *solidColorsArray = dict[@"solidColors"];
  NSArray *gradientColorsArray = dict[@"gradientColors"];
  XCTAssertEqual(solidColorsArray.count, 1u, @"Should have one solid color entry");
  XCTAssertEqual(gradientColorsArray.count, 1u, @"Should have one gradient color entry");
  XCTAssertEqualObjects(dict[@"fileVersion"], @(1), @"File version should be 1");
}

- (void)testDictionaryRepresentation_WithEmptyArrays_SerializesEmptyArrays
{
  DDocumentColors *colors = [[DDocumentColors alloc] initWithSolidColors:@[] gradientColors:@[] fileVersion:1];

  NSDictionary *dict = [colors dictionaryRepresentation];

  NSArray *solidColorsArray = dict[@"solidColors"];
  NSArray *gradientColorsArray = dict[@"gradientColors"];
  XCTAssertEqual(solidColorsArray.count, 0u, @"Should serialize empty solid colors array");
  XCTAssertEqual(gradientColorsArray.count, 0u, @"Should serialize empty gradient colors array");
  XCTAssertEqualObjects(dict[@"fileVersion"], @(1), @"File version should be 1");
}

- (void)testDictionaryRepresentation_WithZeroFileVersion_DefaultsToOne
{
  DDocumentColors *colors = [[DDocumentColors alloc] initWithSolidColors:@[] gradientColors:@[] fileVersion:0];

  NSDictionary *dict = [colors dictionaryRepresentation];

  XCTAssertEqualObjects(dict[@"fileVersion"], @(1), @"Zero fileVersion should default to kCurrentFileVersion (1)");
}

- (void)testDictionaryRepresentation_WithNonZeroFileVersion_PreservesVersion
{
  DDocumentColors *colors = [[DDocumentColors alloc] initWithSolidColors:@[] gradientColors:@[] fileVersion:5];

  NSDictionary *dict = [colors dictionaryRepresentation];

  XCTAssertEqualObjects(dict[@"fileVersion"], @(5), @"Non-zero fileVersion should be preserved");
}

#pragma mark - Round-Trip Tests

- (void)testRoundTrip_SerializeAndDeserialize_PreservesData
{
  DEGradientStop *stop = [[DEGradientStop alloc] initWithPosition:0.5 red:1.0 green:0.0 blue:0.0 alpha:1.0];
  DEGradientColor *solidColor = [[DEGradientColor alloc] initWithType:@"linear"
                                                                stops:@[ stop ]
                                                       startPositionX:0.1
                                                       startPositionY:0.2
                                                         endPositionX:0.8
                                                         endPositionY:0.9
                                                                ratio:2.0];
  DEGradientColor *gradientColor = [[DEGradientColor alloc] initWithType:@"radial"
                                                                   stops:@[ stop ]
                                                          startPositionX:0.3
                                                          startPositionY:0.4
                                                            endPositionX:0.6
                                                            endPositionY:0.7
                                                                   ratio:1.5];
  DDocumentColors *original = [[DDocumentColors alloc] initWithSolidColors:@[ solidColor ]
                                                            gradientColors:@[ gradientColor ]
                                                               fileVersion:2];

  NSDictionary *dict = [original dictionaryRepresentation];
  DDocumentColors *restored = [DDocumentColors fromDictionaryRepresentation:dict];

  XCTAssertEqual(
    restored.solidColors.count, original.solidColors.count, @"Solid colors count should survive round-trip");
  XCTAssertEqual(
    restored.gradientColors.count, original.gradientColors.count, @"Gradient colors count should survive round-trip");
  XCTAssertEqual(restored.fileVersion, original.fileVersion, @"File version should survive round-trip");

  DEGradientColor *restoredSolid = restored.solidColors.firstObject;
  XCTAssertEqualObjects(restoredSolid.type, @"linear", @"Solid color type should survive round-trip");
  XCTAssertEqualWithAccuracy(restoredSolid.startPositionX, 0.1, 0.001, @"startPositionX should survive round-trip");
  XCTAssertEqualWithAccuracy(restoredSolid.startPositionY, 0.2, 0.001, @"startPositionY should survive round-trip");
  XCTAssertEqualWithAccuracy(restoredSolid.endPositionX, 0.8, 0.001, @"endPositionX should survive round-trip");
  XCTAssertEqualWithAccuracy(restoredSolid.endPositionY, 0.9, 0.001, @"endPositionY should survive round-trip");
  XCTAssertEqualWithAccuracy(restoredSolid.ratio, 2.0, 0.001, @"ratio should survive round-trip");

  DEGradientColor *restoredGradient = restored.gradientColors.firstObject;
  XCTAssertEqualObjects(restoredGradient.type, @"radial", @"Gradient color type should survive round-trip");
  XCTAssertEqualWithAccuracy(restoredGradient.ratio, 1.5, 0.001, @"Gradient ratio should survive round-trip");
}

- (void)testRoundTrip_WithEmptyColors_PreservesStructure
{
  DDocumentColors *original = [[DDocumentColors alloc] initWithSolidColors:@[] gradientColors:@[] fileVersion:1];

  NSDictionary *dict = [original dictionaryRepresentation];
  DDocumentColors *restored = [DDocumentColors fromDictionaryRepresentation:dict];

  XCTAssertEqual(restored.solidColors.count, 0u, @"Empty solid colors should survive round-trip");
  XCTAssertEqual(restored.gradientColors.count, 0u, @"Empty gradient colors should survive round-trip");
  XCTAssertEqual(restored.fileVersion, 1, @"File version should survive round-trip");
}

- (void)testRoundTrip_WithMultipleStops_PreservesStopCount
{
  DEGradientStop *stop1 = [[DEGradientStop alloc] initWithPosition:0.0 red:1.0 green:0.0 blue:0.0 alpha:1.0];
  DEGradientStop *stop2 = [[DEGradientStop alloc] initWithPosition:0.5 red:0.0 green:1.0 blue:0.0 alpha:1.0];
  DEGradientStop *stop3 = [[DEGradientStop alloc] initWithPosition:1.0 red:0.0 green:0.0 blue:1.0 alpha:1.0];
  DEGradientColor *color = [[DEGradientColor alloc] initWithType:@"linear"
                                                           stops:@[ stop1, stop2, stop3 ]
                                                  startPositionX:0.0
                                                  startPositionY:0.0
                                                    endPositionX:1.0
                                                    endPositionY:1.0
                                                           ratio:1.0];
  DDocumentColors *original = [[DDocumentColors alloc] initWithSolidColors:@[ color ] gradientColors:@[] fileVersion:1];

  NSDictionary *dict = [original dictionaryRepresentation];
  DDocumentColors *restored = [DDocumentColors fromDictionaryRepresentation:dict];

  XCTAssertEqual(restored.solidColors.firstObject.stops.count, 3u, @"All three stops should survive round-trip");
}

@end
