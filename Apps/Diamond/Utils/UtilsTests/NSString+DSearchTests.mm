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

#import <Utils/NSString+DSearch.h>

@interface NSString_DSearchTests : XCTestCase

@end

// Shared string that we use for all our tests below
static NSString *const kDSearchString = @"Hello world, This is a sTrINg to search (dog) for!";

@implementation NSString_DSearchTests

- (void)testSearchingAStringForASingleWord
{
  XCTAssertTrue([kDSearchString matchesSearchTerm:@"dog"], @"Expected to find 'dog' in the string");
}

- (void)testSearchingAStringForASingleWordCaseInsensitive
{
  XCTAssertTrue([kDSearchString matchesSearchTerm:@"string"],
                @"Expected to find 'string' in the string, regardless of case");
}

- (void)testFailingToFindAWord
{
  XCTAssertFalse([kDSearchString matchesSearchTerm:@"12345"], @"Expected to not find '12345' in the string");
}

- (void)testSearchingMultipleComponents
{
  NSArray<NSString *> *const components = @[ @"Hello", @"Origami", @"Stu  dio" ];
  XCTAssertTrue([NSString components:components matchSearchTerm:@"orig"], @"Expected to find 'orig' in the components");
  XCTAssertTrue([NSString components:components matchSearchTerm:@"HEL"], @"Expected to find 'HEL' in the components");
  XCTAssertFalse([NSString components:components matchSearchTerm:@"studio"],
                 @"Expected to not find 'studio' in the components");
}

- (void)testMultiWordSearch
{
  NSArray<NSString *> *const components = @[ @"one", @"two", @"three" ];
  XCTAssertTrue([NSString components:components matchSearchTerm:@"one two"],
                @"Expected to find results from the search");
  XCTAssertFalse([NSString components:components matchSearchTerm:@"three four"],
                 @"Expected to not find results with invalid words");
}

@end
