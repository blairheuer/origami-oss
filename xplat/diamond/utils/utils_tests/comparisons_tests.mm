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

#import <diamond/utils/comparisons.h>

@interface ComparisonsTests : XCTestCase
@end

@implementation ComparisonsTests

- (void)testObjcComparison {
  NSString* str = @"hello world";
  NSString* str2 = [NSString stringWithFormat:@"%@", str];

  XCTAssertTrue(diamond::comparisons::isEqual(str, str));
  XCTAssertTrue(
      [str isEqualToString:str2],
      @"string content equality must match for %@ and %@",
      str,
      str2);
  XCTAssertFalse(
      diamond::comparisons::isEqual(str, str2),
      @"str %p should not be str2 %p",
      str,
      str2);
}

- (void)testFloatComparison {
  const double x = 3.14;
  const double y = 3.14;
  const double z = 3.1415926;

  XCTAssertTrue(diamond::comparisons::isEqual(x, y));
  XCTAssertFalse(diamond::comparisons::isEqual(x, z));
}

- (void)testIntComparison {
  const double x = 4;
  const double y = 4;
  const double z = 5;

  XCTAssertTrue(diamond::comparisons::isEqual(x, y));
  XCTAssertFalse(diamond::comparisons::isEqual(x, z));
}

- (void)testisEqualToAnyOf {
  const int x = 2;
  XCTAssertTrue(diamond::comparisons::isEqualToAnyOf(x, {1, 2, 3}));
  XCTAssertFalse(diamond::comparisons::isEqualToAnyOf(x, {4, 5}));
  XCTAssertFalse(diamond::comparisons::isEqualToAnyOf(x, {}));
  XCTAssertTrue(diamond::comparisons::isEqualToAnyOf(x, {2}));
}

@end
