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

#import <diamond/utils/math.h>

using namespace diamond::math;

@interface MathUtilsTests : XCTestCase

@end

@implementation MathUtilsTests

- (void)testCompareTwoEqualFloats {
  XCTAssertTrue(
      FloatsEqual(1.0f, 1.0f), @"Equal simple floats should be equal.");
  XCTAssertTrue(
      FloatsEqual(1.012341f, 1.012341f),
      @"Equal precise floats should be equal.");
  XCTAssertFalse(
      FloatsEqual(1.0f, -1.0f), @"Different floats should not be equal.");
}

- (void)testFloatsEqualWithTolerance {
  // Small numbers, small epsilon
  XCTAssertTrue(FloatsEqualWithTolerance(0.005, 0.0055, 0.001));
  XCTAssertFalse(FloatsEqualWithTolerance(0.005, 0.0055, 0.0001));
  // Small numbers single precision
  XCTAssertTrue(FloatsEqualWithTolerance(0.005f, 0.0055f, 0.001f));
  XCTAssertFalse(FloatsEqualWithTolerance(0.005f, 0.0055f, 0.0001f));

  // Small numbers, big epsilon
  XCTAssertTrue(FloatsEqualWithTolerance(0.005, 0.0055, 15));
  // Note: Not false like the other cases because I cannot create a small number
  // that is not equal to another small number with a big epsilon.
  XCTAssertTrue(FloatsEqualWithTolerance(0.005, 0.0055, 5));

  // Big numbers, small epsilon
  XCTAssertTrue(FloatsEqualWithTolerance(400.005, 400.0055, 0.001));
  XCTAssertFalse(FloatsEqualWithTolerance(400.005, 400.0055, 0.0001));
  // Single precision
  XCTAssertTrue(FloatsEqualWithTolerance(400.005f, 400.0055f, 0.001f));
  XCTAssertFalse(FloatsEqualWithTolerance(400.005f, 400.0055f, 0.0001f));

  // Big numbers, big epsilon
  // Big numbers, big epsilon
  XCTAssertTrue(FloatsEqualWithTolerance(400., 410., 15.));
  XCTAssertFalse(FloatsEqualWithTolerance(400., 410., 5.));
  // Single precision
  XCTAssertTrue(FloatsEqualWithTolerance(400.f, 410.f, 15.f));
  XCTAssertFalse(FloatsEqualWithTolerance(400.f, 410.f, 5.f));
}

- (void)testCompareOptionalFloatsEqual {
  std::optional<float> f1 = std::nullopt;
  std::optional<float> f2 = std::nullopt;
  XCTAssertTrue(
      OptionalFloatsEqual(f1, f2),
      @"Optionals without values should be equal.");
  f1 = 1.0f;
  f2 = std::nullopt;
  XCTAssertFalse(
      OptionalFloatsEqual(f1, f2),
      @"Optionals with one with value and one without should not be equal.");
  f1 = std::nullopt;
  f2 = 1.0f;
  XCTAssertFalse(
      OptionalFloatsEqual(f1, f2),
      @"Optionals with one with value and one without should not be equal.");
  f1 = 1.0f;
  f2 = 1.0f;
  XCTAssertTrue(
      OptionalFloatsEqual(f1, f2),
      @"Optionals with equal simple values should be equal.");
  f1 = 1.012341f;
  f2 = 1.012341f;
  XCTAssertTrue(
      OptionalFloatsEqual(f1, f2),
      @"Optionals with equal precise values should be equal.");
  f1 = 1.0f;
  f2 = -1.0f;
  XCTAssertFalse(
      OptionalFloatsEqual(f1, f2),
      @"Optionals with different precise values should be equal.");
}

- (void)testCompareTwoEqualDoubles {
  XCTAssertTrue(
      FloatsEqual(1.0, 1.0), @"Equal simple doubles should be equal.");
  XCTAssertTrue(
      FloatsEqual(1.012341, 1.012341),
      @"Equal precise doubles should be equal.");
  XCTAssertFalse(
      FloatsEqual(1.012341, -1.012341),
      @"Different doubles should not be equal.");
}

@end
