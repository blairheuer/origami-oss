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

#import <Utils/NSEnumerator+DAdditions.h>

@interface NSEnumeratorDAdditionsTests : XCTestCase

@end

@implementation NSEnumeratorDAdditionsTests

#pragma mark - -[NSEnumerator (DEAdditions) de_firstObjectPassingTest:]

- (void)testFirstObjectPassingTestReturnsNilForEmptyEnumerator
{
  NSArray *array = @[];
  id result = [array.objectEnumerator de_firstObjectPassingTest:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertNil(result);
}

- (void)testFirstObjectPassingTestReturnsNilWhenNoObjectsPass
{
  NSArray *array = @[ @1, @2, @3 ];
  id result = [array.objectEnumerator de_firstObjectPassingTest:^BOOL(id obj) {
    return NO;
  }];
  XCTAssertNil(result);
}

- (void)testFirstObjectPassingTestReturnsFirstMatchingObject
{
  NSArray *array = @[ @1, @2, @3, @4, @5 ];
  id result = [array.objectEnumerator de_firstObjectPassingTest:^BOOL(id obj) {
    return [obj intValue] > 2;
  }];
  XCTAssertEqualObjects(result, @3);
}

- (void)testFirstObjectPassingTestWorksWithNSSet
{
  NSSet *set = [NSSet setWithArray:@[ @1, @2, @3 ]];
  id result = [set.objectEnumerator de_firstObjectPassingTest:^BOOL(id obj) {
    return [obj intValue] == 2;
  }];
  XCTAssertEqualObjects(result, @2);
}

#pragma mark - -[NSEnumerator (DEAdditions) all:]

- (void)testAllReturnsYESForEmptyEnumerator
{
  NSArray *array = @[];
  BOOL result = [array.objectEnumerator all:^BOOL(id obj) {
    return NO;
  }];
  XCTAssertTrue(result);
}

- (void)testAllReturnsYESWhenAllObjectsPass
{
  NSArray *array = @[ @2, @4, @6, @8 ];
  BOOL result = [array.objectEnumerator all:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  XCTAssertTrue(result);
}

- (void)testAllReturnsNOWhenAnyObjectFails
{
  NSArray *array = @[ @2, @4, @5, @8 ];
  BOOL result = [array.objectEnumerator all:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  XCTAssertFalse(result);
}

#pragma mark - -[NSEnumerator (DEAdditions) any:]

- (void)testAnyReturnsNOForEmptyEnumerator
{
  NSArray *array = @[];
  BOOL result = [array.objectEnumerator any:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertFalse(result);
}

- (void)testAnyReturnsYESWhenAnyObjectPasses
{
  NSArray *array = @[ @1, @3, @5, @8 ];
  BOOL result = [array.objectEnumerator any:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  XCTAssertTrue(result);
}

- (void)testAnyReturnsNOWhenNoObjectsPass
{
  NSArray *array = @[ @1, @3, @5, @7 ];
  BOOL result = [array.objectEnumerator any:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  XCTAssertFalse(result);
}

#pragma mark - -[NSEnumerator (DEAdditions) countObjectsPassingTest:]

- (void)testCountObjectsPassingTestReturnsZeroForEmptyEnumerator
{
  NSArray *array = @[];
  NSUInteger count = [array.objectEnumerator countObjectsPassingTest:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertEqual(count, 0);
}

- (void)testCountObjectsPassingTestReturnsZeroWhenNoObjectsPass
{
  NSArray *array = @[ @1, @2, @3 ];
  NSUInteger count = [array.objectEnumerator countObjectsPassingTest:^BOOL(id obj) {
    return NO;
  }];
  XCTAssertEqual(count, 0);
}

- (void)testCountObjectsPassingTestReturnsAllWhenAllObjectsPass
{
  NSArray *array = @[ @1, @2, @3, @4, @5 ];
  NSUInteger count = [array.objectEnumerator countObjectsPassingTest:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertEqual(count, 5);
}

- (void)testCountObjectsPassingTestReturnsCorrectCountForPartialMatch
{
  NSArray *array = @[ @1, @2, @3, @4, @5, @6 ];
  NSUInteger count = [array.objectEnumerator countObjectsPassingTest:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  XCTAssertEqual(count, 3);
}

#pragma mark - -[NSEnumerator (DEAdditions) filter:]

- (void)testFilterReturnsEmptyArrayForEmptyEnumerator
{
  NSArray *array = @[];
  NSArray *result = [array.objectEnumerator filter:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertEqual(result.count, 0);
}

- (void)testFilterReturnsEmptyArrayWhenNoObjectsPass
{
  NSArray *array = @[ @1, @2, @3 ];
  NSArray *result = [array.objectEnumerator filter:^BOOL(id obj) {
    return NO;
  }];
  XCTAssertEqual(result.count, 0);
}

- (void)testFilterReturnsAllObjectsWhenAllPass
{
  NSArray *array = @[ @1, @2, @3 ];
  NSArray *result = [array.objectEnumerator filter:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertEqualObjects(result, array);
}

- (void)testFilterReturnsOnlyMatchingObjects
{
  NSArray *array = @[ @1, @2, @3, @4, @5, @6 ];
  NSArray *result = [array.objectEnumerator filter:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  NSArray *expected = @[ @2, @4, @6 ];
  XCTAssertEqualObjects(result, expected);
}

@end
