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

#import <Utils/DCombinedEnumerator.h>

@interface DCombinedEnumeratorTests : XCTestCase

@end

@implementation DCombinedEnumeratorTests

- (void)testMultipleArrays
{
  NSMutableArray<NSString *> *results = [NSMutableArray array];

  for (NSString *string in
       [DCombinedEnumerator combineEnumerators:@[ @"A", @"B" ], @[], @[ @"C", @"D", @"E" ], @[ @"F" ], @[], nil]) {
    [results addObject:string];
  }

  NSArray<NSString *> *expected = @[ @"A", @"B", @"C", @"D", @"E", @"F" ];
  XCTAssertEqualObjects(results, expected);
}

- (void)testEmpty
{
  NSMutableArray<NSString *> *results = [NSMutableArray array];

  for (NSString *string in [DCombinedEnumerator combineEnumerators:@[], nil]) {
    [results addObject:string];
  }

  NSArray<NSString *> *expected = @[];
  XCTAssertEqualObjects(results, expected);

  for (NSString *string in [DCombinedEnumerator combineEnumerators:nil]) {
    [results addObject:string];
  }
  XCTAssertEqualObjects(results, expected); // Still empty
}

- (void)testBackwards
{
  NSMutableArray<NSString *> *results = [NSMutableArray array];

  // Not at all useful to go through several reversed enumerators, but it is just testing the idea of these composed enumerators instead of just array enumerators
  for (NSString *string in [DCombinedEnumerator combineEnumerators:@[ @"1", @"2", @"3", @"4" ].reverseObjectEnumerator,
                                                                   @[ @"A", @"B", @"C" ].reverseObjectEnumerator,
                                                                   nil]) {
    [results addObject:string];
  }

  NSArray<NSString *> *expected = @[ @"4", @"3", @"2", @"1", @"C", @"B", @"A" ];
  XCTAssertEqualObjects(results, expected);
}

- (void)testKeyEnumerators
{
  NSMutableSet<NSString *> *results = [NSMutableSet set];

  for (NSString *string in [DCombinedEnumerator combineEnumerators:@{@"A" : @1, @"B" : @(1)}.keyEnumerator,
                                                                   @{}.keyEnumerator,
                                                                   @{@"C" : @1, @"D" : @1, @"E" : @(1)}.keyEnumerator,
                                                                   @{@"F" : @(1)}.keyEnumerator,
                                                                   @{},
                                                                   nil]) {
    [results addObject:string];
  }

  NSSet<NSString *> *expected = [NSSet setWithObjects:@"A", @"B", @"C", @"D", @"E", @"F", nil];
  XCTAssertEqualObjects(results, expected);
}

- (void)testUseTwice_definingUndefinedBehavior
{
  // Enumerators shouldn't be used twice!!!!! This is technically testing undefined behavior
  DCombinedEnumerator *enumerator =
    [DCombinedEnumerator combineEnumerators:@[ @"A", @"B" ], @[], @[ @"C", @"D", @"E" ], @[ @"F" ], @[], nil];

  NSMutableArray<NSString *> *results1 = [NSMutableArray array];

  for (NSString *string in enumerator) {
    [results1 addObject:string];
  }

  NSMutableArray<NSString *> *results2 = [NSMutableArray array];
  for (NSString *string in enumerator) {
    [results2 addObject:string];
  }

  NSArray<NSString *> *expected1 = @[ @"A", @"B", @"C", @"D", @"E", @"F" ];
  XCTAssertEqualObjects(results1, expected1);

  NSArray<NSString *> *expected2 = @[];
  XCTAssertEqualObjects(results2, expected2);
}

- (void)testWithMutableArrays
{
  NSMutableArray<NSString *> *array1 = [NSMutableArray arrayWithObjects:@"A", @"B", nil];
  // Important that array1 is modified a different number of times as array2 in order to test that we properly disabled mutationsPtr
  [array1 addObject:@"C"];

  NSMutableArray<NSString *> *array2 = [NSMutableArray arrayWithObjects:@"D", @"E", @"F", nil];

  NSMutableArray<NSString *> *results = [NSMutableArray array];

  for (NSString *string in [DCombinedEnumerator combineEnumerators:array1, array2, nil]) {
    [results addObject:string];
  }

  NSArray<NSString *> *expected = @[ @"A", @"B", @"C", @"D", @"E", @"F" ];
  XCTAssertEqualObjects(results, expected);
}

@end
