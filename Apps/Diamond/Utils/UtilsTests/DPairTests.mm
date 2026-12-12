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

#import <Utils/DPair.h>

@interface DPairTests : XCTestCase

@end

@implementation DPairTests

- (void)testItDoesNotCopyFirst
{
  NSMutableArray *first = [NSMutableArray new];
  DPair *pair = [DPair newWithFirst:first second:@""];
  XCTAssertEqual(pair.first, first); // Pointer equality
}

- (void)testItDoesNotCopySecond
{
  NSMutableArray *second = [NSMutableArray new];
  DPair *pair = [DPair newWithFirst:@"" second:second];
  XCTAssertEqual(pair.second, second); // Pointer equality
}

- (void)testItIsEqualWhenComponentsArePointerEqual
{
  DPair *pair1 = [DPair newWithFirst:@"" second:@"1"];
  DPair *pair2 = [DPair newWithFirst:@"" second:@"1"];
  XCTAssertEqualObjects(pair1, pair2);
}

- (void)testItIsEqualWhenComponentsAreNotPointerEqualButEqual
{
  DPair *pair1 = [DPair newWithFirst:[@"" mutableCopy] second:[@"1" mutableCopy]];
  DPair *pair2 = [DPair newWithFirst:[@"" mutableCopy] second:[@"1" mutableCopy]];
  XCTAssertEqualObjects(pair1, pair2);
}

- (void)testItIsNotEqualWhenFirstAreNotEqual
{
  DPair *pair1 = [DPair newWithFirst:@"1" second:@""];
  DPair *pair2 = [DPair newWithFirst:@"0" second:@""];
  XCTAssertNotEqualObjects(pair1, pair2);
}

- (void)testItIsNotEqualWhenSecondAreNotEqual
{
  DPair *pair1 = [DPair newWithFirst:@"" second:@"1"];
  DPair *pair2 = [DPair newWithFirst:@"" second:@"0"];
  XCTAssertNotEqualObjects(pair1, pair2);
}

- (void)testCopyingReturnsAPointerEqualObject
{
  DPair *pair = [DPair newWithFirst:@"" second:@"1"];
  XCTAssertEqual([pair copy], pair); // Pointer equality.
}

- (void)testItCanBeUsedAsAKeyInADictionary
{
  NSDictionary<DPair *, NSString *> *map = @{[DPair newWithFirst:@"0" second:@"1"] : @"1"};
  DPair *key = [DPair newWithFirst:@"0" second:@"1"];
  XCTAssertEqualObjects(map[key], @"1");
}

@end
