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

#import <Utils/NSSet+DAdditions.h>

@interface NSSetDAdditionsTests : XCTestCase

@end

@implementation NSSetDAdditionsTests

- (void)testMapReturnsEmptySetForEmptySet
{
  NSSet *result = [NSSet.set map:^id(__unused id obj) {
    return obj;
  }];

  XCTAssertEqualObjects(result, NSSet.set);
}

- (void)testMapDropsNilResultsAndDuplicateValues
{
  NSSet<NSNumber *> *result = [[NSSet setWithArray:@[ @1, @2, @3 ]] map:^NSNumber *(NSNumber *number) {
    return number.integerValue == 1 ? nil : @0;
  }];

  XCTAssertEqualObjects(result, [NSSet setWithObject:@0]);
}

- (void)testFilterReturnsPassingObjects
{
  NSSet<NSNumber *> *result = [[NSSet setWithArray:@[ @1, @2, @3, @4 ]] filter:^BOOL(NSNumber *number) {
    return number.integerValue % 2 == 0;
  }];
  NSSet<NSNumber *> *expected = [NSSet setWithArray:@[ @2, @4 ]];

  XCTAssertEqualObjects(result, expected);
}

- (void)testAnyReturnsFalseForEmptySet
{
  XCTAssertFalse([NSSet.set any:^BOOL(__unused id obj) {
    return YES;
  }]);
}

- (void)testAnyStopsAfterFirstMatch
{
  __block NSUInteger invocationCount = 0;
  BOOL result = [[NSSet setWithArray:@[ @1, @2, @3 ]] any:^BOOL(__unused NSNumber *number) {
    invocationCount++;
    return YES;
  }];

  XCTAssertTrue(result);
  XCTAssertEqual(invocationCount, 1);
}

@end
