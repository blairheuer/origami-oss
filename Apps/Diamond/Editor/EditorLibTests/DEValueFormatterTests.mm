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

#import <DEDevice/DEDeviceInfo.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>

@interface DEValueFormatterTests : XCTestCase

@end

@implementation DEValueFormatterTests

DEValue * (^actualValueF)(DEValueFormatter *valueFormatter,
                          NSString *formula) = ^DEValue *(DEValueFormatter *valueFormatter, NSString *formula) {
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  return [valueFormatter valueFromString:formula typeInfo:typeInfo];
};

DEValue * (^actualValueDuration)(DEValueFormatter *valueFormatter,
                                 NSString *formula) = ^DEValue *(DEValueFormatter *valueFormatter, NSString *formula) {
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:{.floatSubtype = DEValueSubtypeFloat::Duration}];
  return [valueFormatter valueFromString:formula typeInfo:typeInfo];
};

DEValue * (^expectedValueF)(DEFloat result) = ^DEValue *(DEFloat result) {
  return [DEValue valueWithFloat:result];
};

- (void)testNumericFormulaPreprocessingFloat
{
  DEValueFormatter *f = [DEValueFormatter new];
  DEFloat accuracy = 0.00001;

  DEValue *actual = actualValueF(f, @"1");
  DEValue *expected = expectedValueF(1);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"12");
  expected = expectedValueF(12);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"123");
  expected = expectedValueF(123);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1234");
  expected = expectedValueF(1234);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1234.5");
  expected = expectedValueF(1234.5);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1234.56");
  expected = expectedValueF(1234.56);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1.2");
  expected = expectedValueF(1.2);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1.23");
  expected = expectedValueF(1.23);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"2+2");
  expected = expectedValueF(4);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"2+");
  expected = expectedValueF(2);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"2++");
  expected = expectedValueF(2);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"sin(1)");
  expected = expectedValueF(sin(1));
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"sin(1");
  expected = expectedValueF(sin(1));
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"5%2");
  expected = expectedValueF(1);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @")))");
  expected = expectedValueF(0);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"+++");
  expected = expectedValueF(0);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1,");
  expected = expectedValueF(1);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1,2");
  expected = expectedValueF(1.2);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1,2+3,4");
  expected = expectedValueF(4.6);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"0/0"); // NaN
  expected = expectedValueF(0);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"1/0"); // INF
  expected = expectedValueF(0);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);
}

- (void)testNumericFormulaPreprocessingInteger
{
  DEValue *actual;
  DEValue * (^actualValue)(NSString *formula) = ^DEValue *(NSString *formula) {
    DEValueFormatter *f = [DEValueFormatter new];
    DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::INTEGER];
    return [f valueFromString:formula typeInfo:typeInfo];
  };

  DEValue *expected;
  DEValue * (^expectedValue)(DEInteger result) = ^DEValue *(DEInteger result) {
    return [DEValue valueWithInteger:result];
  };

  actual = actualValue(@"1");
  expected = expectedValue(1);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"12");
  expected = expectedValue(12);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"123");
  expected = expectedValue(123);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"1234");
  expected = expectedValue(1234);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"2+2");
  expected = expectedValue(4);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"2+");
  expected = expectedValue(2);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"sin(1)");
  expected = expectedValue(0);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"sin(1");
  expected = expectedValue(0);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"5%2");
  expected = expectedValue(1);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@")))");
  expected = expectedValue(0);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"+++");
  expected = expectedValue(0);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"1,");
  expected = expectedValue(1);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"1,2");
  expected = expectedValue(1); // 1.2 -> 1
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"1,2+3,4");
  expected = expectedValue(4); // 1.2 + 3.4 = 4.6 -> 4
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"0/0"); // NaN
  expected = expectedValue(0);
  XCTAssertEqual(actual.integerValue, expected.integerValue);

  actual = actualValue(@"1/0"); // INF
  expected = expectedValue(0);
  XCTAssertEqual(actual.integerValue, expected.integerValue);
}

- (void)testDeviceConstants
{
  // Set device, check constants.
  DEDeviceInfo *device = [[DEDeviceInfo alloc] initWithSerializedRepresentation:@{
    @"screenSize" : @[ @320, @480 ],
    @"screenScale" : @2.0,
  }];

  DEValueFormatter *f = [DEValueFormatter new];
  [f updateDeviceConstants:device];

  DEFloat accuracy = 0.00001;

  DEValue *actual = actualValueF(f, @"w");
  DEValue *expected = expectedValueF(320);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"h");
  expected = expectedValueF(480);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"s");
  expected = expectedValueF(2);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  // Update device, check updated constants.
  device = [[DEDeviceInfo alloc] initWithSerializedRepresentation:@{
    @"screenSize" : @[ @375, @667 ],
    @"screenScale" : @3.0,
  }];
  [f updateDeviceConstants:device];

  actual = actualValueF(f, @"w");
  expected = expectedValueF(375);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"h");
  expected = expectedValueF(667);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  actual = actualValueF(f, @"s");
  expected = expectedValueF(3);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);
}

- (void)testAllowingSuffixesOnDurationStringFormatting
{
  DEValueFormatter *f = [DEValueFormatter new];
  DEFloat accuracy = 0.00001;

  // No suffix = correct value
  DEValue *actual = actualValueDuration(f, @"2.3");
  DEValue *expected = expectedValueF(2.3);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  // lowercase s = correct value
  actual = actualValueDuration(f, @"2.3s");
  expected = expectedValueF(2.3);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  // uppercase s = correct value
  actual = actualValueDuration(f, @"2.3S");
  expected = expectedValueF(2.3);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  // s with a space
  actual = actualValueDuration(f, @"2.3 s");
  expected = expectedValueF(2.3);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);

  // multiple suffixes
  actual = actualValueDuration(f, @"2.3ds");
  expected = expectedValueF(0);
  XCTAssertEqualWithAccuracy(actual.floatValue, expected.floatValue, accuracy);
}

@end
