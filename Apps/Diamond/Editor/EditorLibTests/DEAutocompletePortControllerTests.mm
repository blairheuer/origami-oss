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

#import <EditorLib/DEDimensionAutocompletePortController.h>
#import <EditorLib/DESpacingAutocompletePortController.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>

// Sanity check tests for DEAutocompletePortController (and vector based variants) protocol
@interface DEAutocompletePortControllerTests : XCTestCase

@end

@implementation DEAutocompletePortControllerTests

- (void)testDimensionController
{
  // Setup objects for our tests
  DETypeInfo *vectorType = [DETypeInfo typeInfoWithType:DEValueType::DIMENSION_VEC2];
  DEDimensionAutocompletePortController *controller = [DEDimensionAutocompletePortController new];
  DEValue *dimensionValue = [DEValue valueWithDimension:diamond::engine::DimensionMake(0)];

  // We should have 2 components
  XCTAssertEqual([controller numberOfComponentsForTypeInfo:vectorType],
                 2,
                 @"Expected this controller to support 2 components for dimension vector");

  // We should support scrubbing
  XCTAssertTrue(controller.scrubbingSupported, @"Expected this controller to support scrubbing");

  // Ensure our scrubbing type is correct
  XCTAssertEqual([controller scrubbingTypeForTypeInfo:vectorType].type,
                 DEValueType::DIMENSION,
                 @"Expected our scrubbing type to be Dimension");

  // Ensure after scrubbing we get a value of the correct type
  DEValue *value = [controller valueAfterScrubbingFloat:dimensionValue.floatValue
                                   usingEngineDimension:dimensionValue.dimensionValue];
  XCTAssertEqual(value.type, DEValueType::DIMENSION, @"Expected the value after scrubbing to be of type Dimension");
}

- (void)testSpacingController
{
  // Setup objects for our tests
  DETypeInfo *vectorType = [DETypeInfo typeInfoWithType:DEValueType::SPACING_VEC2];
  DESpacingAutocompletePortController *controller = [DESpacingAutocompletePortController new];
  DEValue *spacing = [DEValue valueWithSpacing:diamond::engine::SpacingMake(0)];

  // We should have 2 components
  XCTAssertEqual([controller numberOfComponentsForTypeInfo:vectorType],
                 2,
                 @"Expected this controller to support 2 components for spacing vector");

  // We should support scrubbing
  XCTAssertTrue(controller.scrubbingSupported, @"Expected this controller to support scrubbing");

  // Ensure our scrubbing type is correct
  XCTAssertEqual([controller scrubbingTypeForTypeInfo:vectorType].type,
                 DEValueType::SPACING,
                 @"Expected our scrubbing type to be Spacing");

  // Ensure after scrubbing we get a value of the correct type
  DEValue *value = [controller valueAfterScrubbingFloat:spacing.floatValue usingEngineDimension:spacing.dimensionValue];
  XCTAssertEqual(value.type, DEValueType::SPACING, @"Expected the value after scrubbing to be of type Spacing");
}

@end
