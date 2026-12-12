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

#import <Utils/DPair.h>
#import <Utils/NSArray+DAdditions.h>

@interface NSArrayDAdditionsTests : XCTestCase

@end

@implementation NSArrayDAdditionsTests

#pragma mark - -[NSArray (DAdditions) de_countObjectsPassingTest:]

- (void)testCountObjectsPassingTestReturnsZeroForEmptyArray
{
  NSArray *array = @[];
  NSUInteger count = [array de_countObjectsPassingTest:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertEqual(count, 0);
}

- (void)testCountObjectsPassingTestReturnsZeroWhenNoObjectsPass
{
  NSArray *array = @[ @1, @2, @3 ];
  NSUInteger count = [array de_countObjectsPassingTest:^BOOL(id obj) {
    return NO;
  }];
  XCTAssertEqual(count, 0);
}

- (void)testCountObjectsPassingTestReturnsAllWhenAllObjectsPass
{
  NSArray *array = @[ @1, @2, @3, @4, @5 ];
  NSUInteger count = [array de_countObjectsPassingTest:^BOOL(id obj) {
    return YES;
  }];
  XCTAssertEqual(count, 5);
}

- (void)testCountObjectsPassingTestReturnsCorrectCountForPartialMatch
{
  NSArray *array = @[ @1, @2, @3, @4, @5, @6 ];
  NSUInteger count = [array de_countObjectsPassingTest:^BOOL(id obj) {
    return [obj intValue] % 2 == 0;
  }];
  XCTAssertEqual(count, 3);
}

#pragma mark - -[NSArray (DAdditions) indexBy:]

- (void)testIndexByKeepsLastInstanceOfEqualObjects
{
  DPair *pair1 = [DPair newWithFirst:@"0" second:@"1"];
  DPair *pair2 = [DPair newWithFirst:@"0" second:@"1"];
  DPair *pair3 = [DPair newWithFirst:@"1" second:@"2"];
  NSArray<DPair *> *array = @[ pair1, pair2, pair3 ];
  NSDictionary<NSString *, DPair *> *result = [array indexBy:^(DPair *obj) {
    return obj.first;
  }];
  NSDictionary<NSString *, DPair *> *expected = @{@"0" : pair2, @"1" : pair3};
  XCTAssertEqualObjects(result, expected);
}

- (void)testIndexByDropsObjectsWithNilIndices
{
  DPair *pair1 = [DPair newWithFirst:@"0" second:@"1"];
  DPair *pair2 = [DPair newWithFirst:@"1" second:@"0"];
  DPair *pair3 = [DPair newWithFirst:@"2" second:@"1"];
  NSArray<DPair *> *array = @[ pair1, pair2, pair3 ];
  NSDictionary<NSString *, DPair *> *result = [array indexBy:^(DPair *obj) {
    return [obj.second isEqualToString:@"1"] ? obj.first : nil;
  }];
  NSDictionary<NSString *, DPair *> *expected = @{@"0" : pair1, @"2" : pair3};
  XCTAssertEqualObjects(result, expected);
}

@end
