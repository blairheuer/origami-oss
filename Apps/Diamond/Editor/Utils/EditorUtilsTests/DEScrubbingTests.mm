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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <AppKit/AppKit.h>
#import <EditorUtils/DEScrubbing.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>

using namespace diamond;

#pragma mark - Test Class

@interface DEScrubbingTests : XCTestCase
@end

@implementation DEScrubbingTests

#pragma mark - scrubIsFromNonZeroAutoSentinel Tests

- (void)testScrubIsFromNonZeroAutoSentinel_WhenNilAutoSentinel_ReturnsNO
{
  // Act
  BOOL result = scrubIsFromNonZeroAutoSentinel(5.0, nil);

  // Assert
  XCTAssertFalse(result, @"Should return NO when autoSentinelValue is nil");
}

- (void)testScrubIsFromNonZeroAutoSentinel_WhenZeroAutoSentinel_ReturnsNO
{
  // Arrange
  DEValue *autoSentinel = [DEValue valueWithFloat:0.0];

  // Act
  BOOL result = scrubIsFromNonZeroAutoSentinel(0.0, autoSentinel);

  // Assert
  XCTAssertFalse(result, @"Should return NO when auto sentinel is zero");
}

- (void)testScrubIsFromNonZeroAutoSentinel_WhenMatchingNonZero_ReturnsYES
{
  // Arrange
  DEValue *autoSentinel = [DEValue valueWithFloat:5.0];

  // Act
  BOOL result = scrubIsFromNonZeroAutoSentinel(5.0, autoSentinel);

  // Assert
  XCTAssertTrue(result, @"Should return YES when number matches non-zero auto sentinel");
}

- (void)testScrubIsFromNonZeroAutoSentinel_WhenNonMatchingNonZero_ReturnsNO
{
  // Arrange
  DEValue *autoSentinel = [DEValue valueWithFloat:5.0];

  // Act
  BOOL result = scrubIsFromNonZeroAutoSentinel(3.0, autoSentinel);

  // Assert
  XCTAssertFalse(result, @"Should return NO when number does not match auto sentinel");
}

#pragma mark - scrubFloat Tests

- (void)testScrubFloat_NormalUp_IncrementsBy1
{
  // Act
  DEFloat result = scrubFloat(10.0, ScrubSize::Normal, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 11.0, 0.001, @"Normal up should increment by 1");
}

- (void)testScrubFloat_NormalDown_DecrementsBy1
{
  // Act
  DEFloat result = scrubFloat(10.0, ScrubSize::Normal, ScrubDirection::Down, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 9.0, 0.001, @"Normal down should decrement by 1");
}

- (void)testScrubFloat_LargeUp_IncrementsBy10
{
  // Act
  DEFloat result = scrubFloat(10.0, ScrubSize::Large, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 20.0, 0.001, @"Large up should increment by 10");
}

- (void)testScrubFloat_LargeDown_DecrementsBy10
{
  // Act
  DEFloat result = scrubFloat(10.0, ScrubSize::Large, ScrubDirection::Down, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.0, 0.001, @"Large down should decrement by 10");
}

- (void)testScrubFloat_SizeNone_NoChange
{
  // Act
  DEFloat result = scrubFloat(10.0, ScrubSize::None, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 10.0, 0.001, @"None size should not change value");
}

- (void)testScrubFloat_WhenAutoSentinelMatches_ReturnsZero
{
  // Arrange
  DEValue *sentinel = [DEValue valueWithFloat:10.0];

  // Act
  DEFloat result = scrubFloat(10.0, ScrubSize::Normal, ScrubDirection::Up, sentinel);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.0, 0.001, @"Should return 0 when scrubbing from non-zero auto sentinel");
}

#pragma mark - scrubPercent Tests

- (void)testScrubPercent_NormalUp_IncrementsBy001
{
  // Act
  DEFloat result = scrubPercent(0.5, ScrubSize::Normal, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.51, 0.0001, @"Normal up should increment by 0.01");
}

- (void)testScrubPercent_LargeUp_IncrementsBy01
{
  // Act
  DEFloat result = scrubPercent(0.5, ScrubSize::Large, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.6, 0.0001, @"Large up should increment by 0.1");
}

- (void)testScrubPercent_NormalDown_DecrementsBy001
{
  // Act
  DEFloat result = scrubPercent(0.5, ScrubSize::Normal, ScrubDirection::Down, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.49, 0.0001, @"Normal down should decrement by 0.01");
}

- (void)testScrubPercent_WhenAutoSentinelMatches_ReturnsZero
{
  // Arrange
  DEValue *sentinel = [DEValue valueWithFloat:0.5];

  // Act
  DEFloat result = scrubPercent(0.5, ScrubSize::Normal, ScrubDirection::Up, sentinel);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.0, 0.0001, @"Should return 0 when scrubbing from non-zero auto sentinel");
}

#pragma mark - scrubInteger Tests

- (void)testScrubInteger_NormalUp_IncrementsBy1
{
  // Act
  DEInteger result = scrubInteger(10, ScrubSize::Normal, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqual(result, (DEInteger)11, @"Normal up should increment by 1");
}

- (void)testScrubInteger_LargeDown_DecrementsBy10
{
  // Act
  DEInteger result = scrubInteger(10, ScrubSize::Large, ScrubDirection::Down, nil);

  // Assert
  XCTAssertEqual(result, (DEInteger)0, @"Large down should decrement by 10");
}

- (void)testScrubInteger_SizeNone_NoChange
{
  // Act
  DEInteger result = scrubInteger(10, ScrubSize::None, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqual(result, (DEInteger)10, @"None size should not change value");
}

- (void)testScrubInteger_WhenAutoSentinelMatches_ReturnsZero
{
  // Arrange
  DEValue *sentinel = [DEValue valueWithFloat:10.0];

  // Act
  DEInteger result = scrubInteger(10, ScrubSize::Normal, ScrubDirection::Up, sentinel);

  // Assert
  XCTAssertEqual(result, (DEInteger)0, @"Should return 0 when scrubbing from non-zero auto sentinel");
}

#pragma mark - scrubPoint Tests

- (void)testScrubPoint_Up_IncrementsY
{
  // Arrange
  DEFloatVec2 point = {5.0, 10.0};

  // Act
  DEFloatVec2 result = scrubPoint(point, ScrubSize::Normal, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result.x, 5.0, 0.001, @"X should not change for Up");
  XCTAssertEqualWithAccuracy(result.y, 11.0, 0.001, @"Y should increment by 1 for Up");
}

- (void)testScrubPoint_Down_DecrementsY
{
  // Arrange
  DEFloatVec2 point = {5.0, 10.0};

  // Act
  DEFloatVec2 result = scrubPoint(point, ScrubSize::Normal, ScrubDirection::Down, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result.x, 5.0, 0.001, @"X should not change for Down");
  XCTAssertEqualWithAccuracy(result.y, 9.0, 0.001, @"Y should decrement by 1 for Down");
}

- (void)testScrubPoint_Left_DecrementsX
{
  // Arrange
  DEFloatVec2 point = {5.0, 10.0};

  // Act
  DEFloatVec2 result = scrubPoint(point, ScrubSize::Normal, ScrubDirection::Left, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result.x, 4.0, 0.001, @"X should decrement by 1 for Left");
  XCTAssertEqualWithAccuracy(result.y, 10.0, 0.001, @"Y should not change for Left");
}

- (void)testScrubPoint_Right_IncrementsX
{
  // Arrange
  DEFloatVec2 point = {5.0, 10.0};

  // Act
  DEFloatVec2 result = scrubPoint(point, ScrubSize::Normal, ScrubDirection::Right, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result.x, 6.0, 0.001, @"X should increment by 1 for Right");
  XCTAssertEqualWithAccuracy(result.y, 10.0, 0.001, @"Y should not change for Right");
}

- (void)testScrubPoint_DirectionNone_NoChange
{
  // Arrange
  DEFloatVec2 point = {5.0, 10.0};

  // Act
  DEFloatVec2 result = scrubPoint(point, ScrubSize::Normal, ScrubDirection::None, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result.x, 5.0, 0.001, @"X should not change for None");
  XCTAssertEqualWithAccuracy(result.y, 10.0, 0.001, @"Y should not change for None");
}

- (void)testScrubPoint_LargeUp_IncrementsYBy10
{
  // Arrange
  DEFloatVec2 point = {5.0, 10.0};

  // Act
  DEFloatVec2 result = scrubPoint(point, ScrubSize::Large, ScrubDirection::Up, nil);

  // Assert
  XCTAssertEqualWithAccuracy(result.x, 5.0, 0.001, @"X should not change");
  XCTAssertEqualWithAccuracy(result.y, 20.0, 0.001, @"Y should increment by 10 for Large Up");
}

#pragma mark - multiplierForInteractiveScrubOfType Tests

- (void)testMultiplier_FloatType_NoModifiers_Returns1
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Generic;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 1.0, 0.001, @"Float with no modifiers should return 1.0");
}

- (void)testMultiplier_FloatType_OptionModifier_Returns01
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Generic;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, NSEventModifierFlagOption);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.1, 0.001, @"Option modifier should multiply by 0.1");
}

- (void)testMultiplier_FloatType_ShiftModifier_Returns10
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Generic;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, NSEventModifierFlagShift);

  // Assert
  XCTAssertEqualWithAccuracy(result, 10.0, 0.001, @"Shift modifier should multiply by 10");
}

- (void)testMultiplier_FloatPercent_NoModifiers_Returns001
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Percent;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.01, 0.0001, @"Float Percent should multiply by 0.01");
}

- (void)testMultiplier_FloatCharacterSpacing_NoModifiers_Returns001
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::CharacterSpacing;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.01, 0.0001, @"Float CharacterSpacing should multiply by 0.01");
}

- (void)testMultiplier_FloatRangedSlider_NoModifiers_Returns001
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Generic;
  DEValue *minVal = [DEValue valueWithFloat:0.0];
  DEValue *maxVal = [DEValue valueWithFloat:1.0];
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:subtype
                                         minimumValue:minVal
                                         maximumValue:maxVal];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.01, 0.0001, @"Ranged slider [0,1] should multiply by 0.01");
}

- (void)testMultiplier_IntegerEnum_NoModifiers_Returns005
{
  // Arrange
  DEValueSubtype subtype;
  subtype.integerSubtype = DEValueSubtypeInteger::Enum;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::INTEGER
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.05, 0.001, @"Integer Enum should multiply by 0.05");
}

- (void)testMultiplier_IntegerGeneric_NoModifiers_Returns1
{
  // Arrange
  DEValueSubtype subtype;
  subtype.integerSubtype = DEValueSubtypeInteger::Generic;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::INTEGER
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 1.0, 0.001, @"Integer Generic should return 1.0");
}

- (void)testMultiplier_Vec2Percent_NoModifiers_Returns001
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Percent;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC2
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.01, 0.0001, @"Vec2 Percent should multiply by 0.01");
}

- (void)testMultiplier_Vec2Anchor_NoModifiers_Returns001
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Anchor;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC2
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.01, 0.0001, @"Vec2 Anchor should multiply by 0.01");
}

- (void)testMultiplier_Vec4Edges_NoModifiers_Returns1
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Edges;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC4
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 1.0, 0.001, @"Vec4 Edges should return 1.0");
}

- (void)testMultiplier_Vec4CornerRadius_NoModifiers_Returns1
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::CornerRadius;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC4
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 1.0, 0.001, @"Vec4 CornerRadius should return 1.0");
}

- (void)testMultiplier_Vec4Generic_NoModifiers_Returns001
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Generic;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC4
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 0.01, 0.0001, @"Vec4 Generic should multiply by 0.01");
}

- (void)testMultiplier_Vec4Position_NoModifiers_Returns1
{
  // Arrange
  DEValueSubtype subtype;
  subtype.floatSubtype = DEValueSubtypeFloat::Position;
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC4
                                              subtype:subtype
                                         minimumValue:nil
                                         maximumValue:nil];

  // Act
  DEFloat result = multiplierForInteractiveScrubOfType(typeInfo, 0);

  // Assert
  XCTAssertEqualWithAccuracy(result, 1.0, 0.001, @"Vec4 Position should return 1.0");
}

@end
