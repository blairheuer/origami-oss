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

#import <Utils/DEFuzzySearchMatcher.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEFuzzySearchMatcherTests : XCTestCase
@end

@implementation DEFuzzySearchMatcherTests {
  DEFuzzySearchMatcher *_matcher;
}

- (void)setUp
{
  [super setUp];
  _matcher = [DEFuzzySearchMatcher new];
}

#pragma mark - matchString:withQuery:ignorePrefixCost:

- (void)testExactMatchHasNoCostAndCoversTheWholeString
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Button" withQuery:@"Button" ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 0);
  XCTAssertEqual(result.startIndex, 0);
  XCTAssertEqual(result.length, 6);
}

- (void)testIgnoredPrefixIsFree
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Animated Button"
                                                  withQuery:@"Button"
                                           ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 0);
  XCTAssertEqual(result.startIndex, 9);
  XCTAssertEqual(result.length, 6);
}

- (void)testPrefixCostsWhenNotIgnored
{
  DEFuzzySearchResult *const ignoringPrefix = [_matcher matchString:@"Animated Button"
                                                          withQuery:@"Button"
                                                   ignorePrefixCost:YES];
  DEFuzzySearchResult *const countingPrefix = [_matcher matchString:@"Animated Button"
                                                          withQuery:@"Button"
                                                   ignorePrefixCost:NO];

  XCTAssertEqual(ignoringPrefix.cost, 0);
  XCTAssertGreaterThan(countingPrefix.cost, 0);
}

- (void)testSuffixIsAlwaysFree
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Button Group" withQuery:@"Button" ignorePrefixCost:NO];

  XCTAssertEqual(result.cost, 0);
  XCTAssertEqual(result.startIndex, 0);
  XCTAssertEqual(result.length, 6);
}

- (void)testSubstitutionCostsOne
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Button" withQuery:@"Bitton" ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 1);
}

- (void)testAdjacentTranspositionCostsOne
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Button" withQuery:@"Buttno" ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 1);
  XCTAssertEqual(result.startIndex, 0);
  XCTAssertEqual(result.length, 6);
}

- (void)testMatchingIsCaseSensitive
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Button" withQuery:@"button" ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 1);
}

- (void)testEmptyQueryIsNotMatched
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"Button" withQuery:@"" ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 6);
  XCTAssertEqual(result.length, 0);
}

- (void)testEmptyTargetIsNotMatched
{
  DEFuzzySearchResult *const result = [_matcher matchString:@"" withQuery:@"Button" ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, 6);
  XCTAssertEqual(result.length, 0);
}

- (void)testQueryLongerThanTheMaximumLengthIsNotMatched
{
  NSString *const longString = @"abcdefghijklmnopqrstuvwxyz";

  DEFuzzySearchResult *const result = [_matcher matchString:longString withQuery:longString ignorePrefixCost:YES];

  XCTAssertEqual(result.cost, static_cast<NSInteger>(longString.length));
  XCTAssertEqual(result.length, 0);
}

#pragma mark - fuzzyMatchString:withQuery:

- (void)testFuzzyMatchAcceptsOneErrorPerThreeQueryCharacters
{
  XCTAssertTrue([_matcher fuzzyMatchString:@"Animated Button" withQuery:@"Button"]);
  XCTAssertTrue([_matcher fuzzyMatchString:@"Animated Button" withQuery:@"Buttno"]);
  XCTAssertFalse([_matcher fuzzyMatchString:@"Animated Button" withQuery:@"zzzzzz"]);
}

- (void)testFuzzyMatchAllowsAtLeastOneErrorForShortQueries
{
  XCTAssertTrue([_matcher fuzzyMatchString:@"Tab" withQuery:@"Tb"]);
}

- (void)testFuzzyMatchUsesTheConfiguredMaxCost
{
  [_matcher setMaxCost:0];
  XCTAssertFalse([_matcher fuzzyMatchString:@"Button" withQuery:@"Buttno"]);
  XCTAssertTrue([_matcher fuzzyMatchString:@"Button" withQuery:@"Button"]);

  [_matcher setMaxCost:1];
  XCTAssertTrue([_matcher fuzzyMatchString:@"Button" withQuery:@"Buttno"]);
}

- (void)testFuzzyMatchRejectsAnEmptyQuery
{
  XCTAssertFalse([_matcher fuzzyMatchString:@"Button" withQuery:@""]);
}

@end

NS_ASSUME_NONNULL_END
