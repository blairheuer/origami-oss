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
#import <Utils/NSMutableArray+DAdditions.h>

@interface NSMutableArrayDAdditionsTests : XCTestCase

@end

@implementation NSMutableArrayDAdditionsTests

#pragma mark - Moving Single Index.

- (void)testMovingObjectToIndexObjects
{
  NSString *object1 = @"1";
  NSString *object2 = @"2";
  NSString *object3 = @"3";
  NSString *object4 = @"4";

  NSMutableArray<NSString *> *array = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  [array moveObjectFromIndex:2 toIndex:0];

  NSMutableArray<NSString *> *expected = [NSMutableArray arrayWithArray:@[ object3, object1, object2, object4 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMovingObjectToHigherIndex
{
  NSString *object1 = @"1";
  NSString *object2 = @"2";
  NSString *object3 = @"3";
  NSString *object4 = @"4";

  NSMutableArray<NSString *> *array = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  [array moveObjectFromIndex:0 toIndex:2];

  NSMutableArray<NSString *> *expected = [NSMutableArray arrayWithArray:@[ object2, object3, object1, object4 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMovingObjectOutOfBounds
{
  NSString *object1 = @"1";
  NSString *object2 = @"2";
  NSString *object3 = @"3";
  NSString *object4 = @"4";

  NSMutableArray<NSString *> *array = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  [array moveObjectFromIndex:0 toIndex:10];

  // In this case it should be moved to the last index
  NSMutableArray<NSString *> *expected = [NSMutableArray arrayWithArray:@[ object2, object3, object4, object1 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMovingObjectToSameIndex
{
  NSString *object1 = @"1";
  NSString *object2 = @"2";
  NSString *object3 = @"3";
  NSString *object4 = @"4";

  NSMutableArray<NSString *> *array = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  [array moveObjectFromIndex:2 toIndex:2];

  // This is a no-op
  NSMutableArray<NSString *> *expected = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMovingObjectFromOutOfRange
{
  NSString *object1 = @"1";
  NSString *object2 = @"2";
  NSString *object3 = @"3";
  NSString *object4 = @"4";

  NSMutableArray<NSString *> *array = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  [array moveObjectFromIndex:6 toIndex:2];

  // This is a no-op
  NSMutableArray<NSString *> *expected = [NSMutableArray arrayWithArray:@[ object1, object2, object3, object4 ]];

  XCTAssertEqualObjects(array, expected);
}

#pragma mark - Moving Multiple Indices.

- (void)testMoveMultipleDisjointedIndicesToAHigherIndex
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndex:1];
  [indexSet addIndex:5];

  [array moveObjectsFromIndexSet:indexSet toAboveIndex:8];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @0, @2, @3, @4, @6, @7, @1, @5, @8, @9 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMoveMultipleDisjointedIndicesToInBetweenIndex
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndex:1];
  [indexSet addIndex:5];

  [array moveObjectsFromIndexSet:indexSet toAboveIndex:3];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @0, @2, @1, @5, @3, @4, @6, @7, @8, @9 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMoveMultipleDisjointedIndicesToALowerIndex
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndex:1];
  [indexSet addIndex:5];

  [array moveObjectsFromIndexSet:indexSet toAboveIndex:0];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @1, @5, @0, @2, @3, @4, @6, @7, @8, @9 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMoveMultipleDisjointedIndicesToEnd
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndex:1];
  [indexSet addIndex:5];

  [array moveObjectsFromIndexSet:indexSet toAboveIndex:10];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @0, @2, @3, @4, @6, @7, @8, @9, @1, @5 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMoveMultipleDisjointedIndicesToSameIndex
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndex:1];
  [indexSet addIndex:5];

  // One index is the same, but the other is not, so this actually produces a new array.
  [array moveObjectsFromIndexSet:indexSet toAboveIndex:1];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @0, @1, @5, @2, @3, @4, @6, @7, @8, @9 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMoveMultipleContigousIndices
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(2, 5)];

  [array moveObjectsFromIndexSet:indexSet toAboveIndex:9];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @0, @1, @7, @8, @2, @3, @4, @5, @6, @9 ]];

  XCTAssertEqualObjects(array, expected);
}

- (void)testMoveMultipleContigousIndicesOutOfBounds
{
  NSMutableArray<NSNumber *> *array = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  NSIndexSet *indexSet = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(2, 5)];

  // This should be a no-op
  [array moveObjectsFromIndexSet:indexSet toAboveIndex:12];

  NSMutableArray<NSNumber *> *expected = [NSMutableArray arrayWithArray:@[ @0, @1, @2, @3, @4, @5, @6, @7, @8, @9 ]];

  XCTAssertEqualObjects(array, expected);
}

@end
