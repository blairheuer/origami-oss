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

#import <VisualJSONEditor/DEJNode.h>
#import <VisualJSONEditor/DEJSearchController.h>

#pragma mark - Test Helper

@interface DEJSearchTestDelegate : NSObject <DEJSearchControllerDelegate>
@property (nonatomic, assign) NSUInteger updateResultsCallCount;
@property (nonatomic, assign) NSUInteger changeCurrentMatchCallCount;
@property (nullable, nonatomic, strong) DEJNode *lastCurrentMatch;
@end

@implementation DEJSearchTestDelegate

- (void)searchControllerDidUpdateResults
{
  _updateResultsCallCount++;
}

- (void)searchControllerDidChangeCurrentMatch:(DEJNode *)node
{
  _changeCurrentMatchCallCount++;
  _lastCurrentMatch = node;
}

@end

#pragma mark - Tests

@interface DEJSearchTests : XCTestCase
@property (nonatomic, strong) DEJSearchController *searchController;
@property (nonatomic, strong) DEJSearchTestDelegate *delegate;
@property (nonatomic, strong) DEJNode *rootNode;
@end

@implementation DEJSearchTests

- (void)setUp
{
  [super setUp];

  // Create a test JSON tree:
  // {
  //   "name": "John",
  //   "age": 30,
  //   "active": true,
  //   "address": {
  //     "city": "New York",
  //     "zip": "10001"
  //   },
  //   "tags": ["developer", "designer"]
  // }

  _rootNode = [DEJNode nodeWithType:DEJNodeTypeObject];

  DEJNode *nameNode = [DEJNode nodeWithType:DEJNodeTypeString];
  nameNode.key = @"name";
  nameNode.value = @"John";
  [_rootNode addChild:nameNode];

  DEJNode *ageNode = [DEJNode nodeWithType:DEJNodeTypeNumber];
  ageNode.key = @"age";
  ageNode.value = @30;
  [_rootNode addChild:ageNode];

  DEJNode *activeNode = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  activeNode.key = @"active";
  activeNode.value = @YES;
  [_rootNode addChild:activeNode];

  DEJNode *addressNode = [DEJNode nodeWithType:DEJNodeTypeObject];
  addressNode.key = @"address";
  [_rootNode addChild:addressNode];

  DEJNode *cityNode = [DEJNode nodeWithType:DEJNodeTypeString];
  cityNode.key = @"city";
  cityNode.value = @"New York";
  [addressNode addChild:cityNode];

  DEJNode *zipNode = [DEJNode nodeWithType:DEJNodeTypeString];
  zipNode.key = @"zip";
  zipNode.value = @"10001";
  [addressNode addChild:zipNode];

  DEJNode *tagsNode = [DEJNode nodeWithType:DEJNodeTypeArray];
  tagsNode.key = @"tags";
  [_rootNode addChild:tagsNode];

  DEJNode *tag1 = [DEJNode nodeWithType:DEJNodeTypeString];
  tag1.value = @"developer";
  [tagsNode addChild:tag1];

  DEJNode *tag2 = [DEJNode nodeWithType:DEJNodeTypeString];
  tag2.value = @"designer";
  [tagsNode addChild:tag2];

  _searchController = [[DEJSearchController alloc] init];
  _searchController.rootNode = _rootNode;

  _delegate = [[DEJSearchTestDelegate alloc] init];
  _searchController.delegate = _delegate;
}

- (void)tearDown
{
  _searchController = nil;
  _delegate = nil;
  _rootNode = nil;
  [super tearDown];
}

#pragma mark - Basic Search Tests

- (void)testSearchReturnsNoResultsForEmptyQuery
{
  [_searchController search:@""];

  XCTAssertEqual(_searchController.matchCount, 0U);
  XCTAssertFalse(_searchController.hasActiveSearch);
  XCTAssertEqual(_searchController.currentMatchIndex, -1);
}

- (void)testSearchReturnsNoResultsForWhitespaceOnlyQuery
{
  [_searchController search:@"   "];

  XCTAssertEqual(_searchController.matchCount, 0U);
  XCTAssertFalse(_searchController.hasActiveSearch);
}

- (void)testSearchFindsByKey
{
  [_searchController search:@"name"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertTrue(_searchController.hasActiveSearch);
  XCTAssertEqualObjects(_searchController.currentMatch.key, @"name");
}

- (void)testSearchFindsByValue
{
  [_searchController search:@"John"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.currentMatch.value, @"John");
}

- (void)testSearchIsCaseInsensitive
{
  [_searchController search:@"john"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.currentMatch.value, @"John");
}

- (void)testSearchFindsMultipleMatches
{
  // "de" should match "developer" and "designer"
  [_searchController search:@"de"];

  XCTAssertEqual(_searchController.matchCount, 2U);
}

- (void)testSearchFindsNestedNodes
{
  [_searchController search:@"city"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.currentMatch.key, @"city");
  XCTAssertEqualObjects(_searchController.currentMatch.value, @"New York");
}

- (void)testSearchFindsInNumberValue
{
  [_searchController search:@"30"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.currentMatch.key, @"age");
}

- (void)testSearchFindsBooleanTrue
{
  [_searchController search:@"true"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.currentMatch.key, @"active");
}

- (void)testSearchReturnsNoResultsForNonexistentTerm
{
  [_searchController search:@"nonexistent"];

  XCTAssertEqual(_searchController.matchCount, 0U);
  XCTAssertTrue(_searchController.hasActiveSearch);
  XCTAssertNil(_searchController.currentMatch);
}

#pragma mark - Navigation Tests

- (void)testNextMatchNavigatesForward
{
  [_searchController search:@"de"];

  XCTAssertEqual(_searchController.currentMatchIndex, 0);

  [_searchController nextMatch];

  XCTAssertEqual(_searchController.currentMatchIndex, 1);
}

- (void)testNextMatchWrapsAround
{
  [_searchController search:@"de"];

  XCTAssertEqual(_searchController.matchCount, 2U);

  [_searchController nextMatch];
  [_searchController nextMatch];

  XCTAssertEqual(_searchController.currentMatchIndex, 0);
}

- (void)testPreviousMatchNavigatesBackward
{
  [_searchController search:@"de"];

  [_searchController nextMatch];
  XCTAssertEqual(_searchController.currentMatchIndex, 1);

  [_searchController previousMatch];
  XCTAssertEqual(_searchController.currentMatchIndex, 0);
}

- (void)testPreviousMatchWrapsAround
{
  [_searchController search:@"de"];

  XCTAssertEqual(_searchController.currentMatchIndex, 0);

  [_searchController previousMatch];

  XCTAssertEqual(_searchController.currentMatchIndex, 1);
}

- (void)testNextMatchDoesNothingWithNoResults
{
  [_searchController search:@"nonexistent"];

  [_searchController nextMatch];

  XCTAssertEqual(_searchController.currentMatchIndex, -1);
}

#pragma mark - Clear Search Tests

- (void)testClearSearchResetsState
{
  [_searchController search:@"name"];

  XCTAssertEqual(_searchController.matchCount, 1U);

  [_searchController clearSearch];

  XCTAssertEqual(_searchController.matchCount, 0U);
  XCTAssertFalse(_searchController.hasActiveSearch);
  XCTAssertEqual(_searchController.currentMatchIndex, -1);
  XCTAssertNil(_searchController.currentMatch);
}

#pragma mark - Delegate Tests

- (void)testDelegateReceivesUpdateResultsOnSearch
{
  [_searchController search:@"name"];

  XCTAssertEqual(_delegate.updateResultsCallCount, 1U);
}

- (void)testDelegateReceivesChangeCurrentMatchOnSearch
{
  [_searchController search:@"name"];

  XCTAssertEqual(_delegate.changeCurrentMatchCallCount, 1U);
  XCTAssertNotNil(_delegate.lastCurrentMatch);
}

- (void)testDelegateReceivesChangeCurrentMatchOnNavigation
{
  [_searchController search:@"de"];
  _delegate.changeCurrentMatchCallCount = 0;

  [_searchController nextMatch];

  XCTAssertEqual(_delegate.changeCurrentMatchCallCount, 1U);
}

- (void)testDelegateReceivesNilMatchOnClear
{
  [_searchController search:@"name"];
  _delegate.changeCurrentMatchCallCount = 0;

  [_searchController clearSearch];

  XCTAssertNil(_delegate.lastCurrentMatch);
}

#pragma mark - Match Checking Tests

- (void)testNodeMatchesSearchReturnsTrueForMatchingNode
{
  [_searchController search:@"name"];

  DEJNode *nameNode = _rootNode.children[0];
  XCTAssertTrue([_searchController nodeMatchesSearch:nameNode]);
}

- (void)testNodeMatchesSearchReturnsFalseForNonMatchingNode
{
  [_searchController search:@"city"];

  DEJNode *nameNode = _rootNode.children[0];
  XCTAssertFalse([_searchController nodeMatchesSearch:nameNode]);
}

- (void)testIsCurrentMatchReturnsTrueForCurrentMatch
{
  [_searchController search:@"de"];

  DEJNode *currentNode = _searchController.currentMatch;
  XCTAssertTrue([_searchController isCurrentMatch:currentNode]);
}

- (void)testIsCurrentMatchReturnsFalseForOtherMatch
{
  [_searchController search:@"de"];

  // Navigate to second match
  [_searchController nextMatch];

  // First match should not be current
  DEJNode *firstMatch = _searchController.matchingNodes[0];
  XCTAssertFalse([_searchController isCurrentMatch:firstMatch]);
}

#pragma mark - Edge Case Tests

- (void)testSearchWithNilRootNode
{
  _searchController.rootNode = nil;

  [_searchController search:@"test"];

  XCTAssertEqual(_searchController.matchCount, 0U);
  XCTAssertTrue(_searchController.hasActiveSearch);
}

- (void)testDuplicateSearchQueryDoesNotRetriggerSearch
{
  [_searchController search:@"name"];
  _delegate.updateResultsCallCount = 0;

  [_searchController search:@"name"];

  XCTAssertEqual(_delegate.updateResultsCallCount, 0U);
}

- (void)testSearchTrimsWhitespace
{
  [_searchController search:@"  name  "];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.searchQuery, @"name");
}

- (void)testSearchFindsPartialMatch
{
  [_searchController search:@"Jo"];

  XCTAssertEqual(_searchController.matchCount, 1U);
  XCTAssertEqualObjects(_searchController.currentMatch.value, @"John");
}

- (void)testSearchMatchingNodesArrayIsImmutable
{
  [_searchController search:@"de"];

  NSArray *matchingNodes = _searchController.matchingNodes;
  XCTAssertEqual(matchingNodes.count, 2U);

  // Verify it's a copy (changes to root don't affect results)
  [_searchController clearSearch];
  XCTAssertEqual(matchingNodes.count, 2U);
}

@end
