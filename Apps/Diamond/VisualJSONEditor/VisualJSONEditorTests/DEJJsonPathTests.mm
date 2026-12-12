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

#import "DEJDocument.h"
#import "DEJJsonPathFilter.h"
#import "DEJNode.h"

@interface DEJJsonPathTests : XCTestCase
@property (nonatomic, strong) DEJNode *rootNode;
@end

@implementation DEJJsonPathTests

- (void)setUp
{
  [super setUp];
  // Create a sample JSON structure for testing:
  // {
  //   "store": {
  //     "book": [
  //       { "category": "reference", "author": "Nigel Rees", "title": "Sayings", "price": 8.95 },
  //       { "category": "fiction", "author": "Evelyn Waugh", "title": "Sword", "price": 12.99 },
  //       { "category": "fiction", "author": "Herman Melville", "title": "Moby Dick", "price": 8.99 },
  //       { "category": "fiction", "author": "J.R.R. Tolkien", "title": "The Lord", "price": 22.99 }
  //     ],
  //     "bicycle": { "color": "red", "price": 19.95 }
  //   },
  //   "expensive": 10
  // }
  NSDictionary *json = @{
    @"store" : @ {
      @"book" : @[
        @{@"category" : @"reference", @"author" : @"Nigel Rees", @"title" : @"Sayings", @"price" : @8.95},
        @{@"category" : @"fiction", @"author" : @"Evelyn Waugh", @"title" : @"Sword", @"price" : @12.99},
        @{@"category" : @"fiction", @"author" : @"Herman Melville", @"title" : @"Moby Dick", @"price" : @8.99},
        @{@"category" : @"fiction", @"author" : @"J.R.R. Tolkien", @"title" : @"The Lord", @"price" : @22.99}
      ],
      @"bicycle" : @ {@"color" : @"red", @"price" : @19.95}
    },
    @"expensive" : @10
  };

  NSError *error = nil;
  NSData *data = [NSJSONSerialization dataWithJSONObject:json options:0 error:&error];
  XCTAssertNil(error);

  DEJDocument *doc = [DEJDocument documentWithData:data error:&error];
  XCTAssertNil(error);
  self.rootNode = doc.rootNode;
}

- (void)tearDown
{
  self.rootNode = nil;
  [super tearDown];
}

#pragma mark - Validation Tests

- (void)testEmptyPathIsInvalid
{
  XCTAssertFalse([DEJJsonPathFilter isValidPath:@""]);
  XCTAssertNotNil([DEJJsonPathFilter errorForPath:@""]);
}

- (void)testDotNotationIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.bicycle.color"]);
}

- (void)testBracketNotationIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"['store']['book']"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"[\"store\"][\"book\"]"]);
}

- (void)testArrayIndexIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[0]"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[-1]"]);
}

- (void)testWildcardIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.*"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[*]"]);
}

- (void)testRecursiveDescentIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"..author"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"..price"]);
}

- (void)testSliceIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[0:2]"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[:2]"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[1:]"]);
}

- (void)testFilterIsValid
{
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[?(@.price)]"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store.book[?(@.price < 10)]"]);
}

#pragma mark - Optional $ Tests

- (void)testDollarIsOptional
{
  // $ is optional - both forms should be valid
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"$"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"$.store"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@".store"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"$['store']"]);
  XCTAssertTrue([DEJJsonPathFilter isValidPath:@"['store']"]);
}

- (void)testDollarAndNoDollarProduceSameResults
{
  // Verify that paths with and without $ produce identical results
  NSArray<DEJNode *> *withDollar = [DEJJsonPathFilter nodesMatchingPath:@"$.store.book[0]" rootNode:self.rootNode];
  NSArray<DEJNode *> *withoutDollar = [DEJJsonPathFilter nodesMatchingPath:@".store.book[0]" rootNode:self.rootNode];
  XCTAssertEqual(withDollar.count, withoutDollar.count);
  XCTAssertEqualObjects(withDollar.firstObject, withoutDollar.firstObject);

  // Test with bracket notation
  withDollar = [DEJJsonPathFilter nodesMatchingPath:@"$['store']['bicycle']" rootNode:self.rootNode];
  withoutDollar = [DEJJsonPathFilter nodesMatchingPath:@"['store']['bicycle']" rootNode:self.rootNode];
  XCTAssertEqual(withDollar.count, withoutDollar.count);
  XCTAssertEqualObjects(withDollar.firstObject, withoutDollar.firstObject);

  // Test with recursive descent
  withDollar = [DEJJsonPathFilter nodesMatchingPath:@"$..author" rootNode:self.rootNode];
  withoutDollar = [DEJJsonPathFilter nodesMatchingPath:@"..author" rootNode:self.rootNode];
  XCTAssertEqual(withDollar.count, withoutDollar.count);
}

- (void)testDollarAloneReturnsRoot
{
  // $ alone should return the root node
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@"$" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject, self.rootNode);
}

#pragma mark - Dot Notation Tests

- (void)testQueryDotNotationSingleLevel
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject.key, @"store");
  XCTAssertEqual(results.firstObject.type, DEJNodeTypeObject);
}

- (void)testQueryDotNotationMultiLevel
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.bicycle.color" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject.key, @"color");
  XCTAssertEqualObjects(results.firstObject.value, @"red");
}

- (void)testQueryNonexistentPath
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".nonexistent" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 0u);
}

#pragma mark - Bracket Notation Tests

- (void)testQueryBracketNotation
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@"['store']['bicycle']" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject.key, @"bicycle");
}

#pragma mark - Array Index Tests

- (void)testQueryArrayFirstElement
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[0]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  // First book should have author "Nigel Rees"
  DEJNode *authorNode = [self childOfNode:results.firstObject withKey:@"author"];
  XCTAssertEqualObjects(authorNode.value, @"Nigel Rees");
}

- (void)testQueryArrayLastElement
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[-1]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  // Last book should have author "J.R.R. Tolkien"
  DEJNode *authorNode = [self childOfNode:results.firstObject withKey:@"author"];
  XCTAssertEqualObjects(authorNode.value, @"J.R.R. Tolkien");
}

- (void)testQueryArrayOutOfBounds
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[10]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 0u);
}

#pragma mark - Origami Dot Notation Array Index Tests

- (void)testDotNotationArrayIndex
{
  // Origami extension: .0. notation for array indices (like books.0)
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book.0" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  DEJNode *authorNode = [self childOfNode:results.firstObject withKey:@"author"];
  XCTAssertEqualObjects(authorNode.value, @"Nigel Rees");
}

- (void)testDotNotationArrayIndexWithChildAccess
{
  // Origami extension: .0.title notation (like books.0.title)
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book.0.title" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject.value, @"Sayings");
}

- (void)testDotNotationArrayIndexMultiple
{
  // Test multiple indices with dot notation
  NSArray<DEJNode *> *results1 = [DEJJsonPathFilter nodesMatchingPath:@".store.book.1" rootNode:self.rootNode];
  NSArray<DEJNode *> *results2 = [DEJJsonPathFilter nodesMatchingPath:@".store.book.2" rootNode:self.rootNode];
  NSArray<DEJNode *> *results3 = [DEJJsonPathFilter nodesMatchingPath:@".store.book.3" rootNode:self.rootNode];

  XCTAssertEqual(results1.count, 1u);
  XCTAssertEqual(results2.count, 1u);
  XCTAssertEqual(results3.count, 1u);

  DEJNode *author1 = [self childOfNode:results1.firstObject withKey:@"author"];
  DEJNode *author2 = [self childOfNode:results2.firstObject withKey:@"author"];
  DEJNode *author3 = [self childOfNode:results3.firstObject withKey:@"author"];

  XCTAssertEqualObjects(author1.value, @"Evelyn Waugh");
  XCTAssertEqualObjects(author2.value, @"Herman Melville");
  XCTAssertEqualObjects(author3.value, @"J.R.R. Tolkien");
}

- (void)testDotNotationEquivalentToBracketNotation
{
  // Verify .0 and [0] produce identical results
  NSArray<DEJNode *> *dotResults = [DEJJsonPathFilter nodesMatchingPath:@".store.book.0.author" rootNode:self.rootNode];
  NSArray<DEJNode *> *bracketResults = [DEJJsonPathFilter nodesMatchingPath:@".store.book[0].author"
                                                                   rootNode:self.rootNode];

  XCTAssertEqual(dotResults.count, bracketResults.count);
  XCTAssertEqualObjects(dotResults.firstObject, bracketResults.firstObject);
}

- (void)testDotNotationArrayIndexOutOfBounds
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book.99" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 0u);
}

- (void)testDotNotationNegativeIndexRequiresBrackets
{
  // Negative indices should NOT work with dot notation (must use brackets)
  // .book.-1 is not valid; use .book[-1] instead
  XCTAssertFalse([DEJJsonPathFilter isValidPath:@".store.book.-1"]);
}

#pragma mark - Wildcard Tests

- (void)testQueryWildcardOnObject
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.*" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 2u); // book and bicycle
}

- (void)testQueryWildcardOnArray
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[*]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 4u); // 4 books
}

- (void)testQueryWildcardWithChildAccess
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[*].author" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 4u); // 4 authors

  NSMutableSet *authors = [NSMutableSet set];
  for (DEJNode *node in results) {
    [authors addObject:node.value];
  }
  XCTAssertTrue([authors containsObject:@"Nigel Rees"]);
  XCTAssertTrue([authors containsObject:@"Evelyn Waugh"]);
  XCTAssertTrue([authors containsObject:@"Herman Melville"]);
  XCTAssertTrue([authors containsObject:@"J.R.R. Tolkien"]);
}

#pragma mark - Recursive Descent Tests

- (void)testQueryRecursiveDescentForKey
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@"..author" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 4u); // 4 authors in books
}

- (void)testQueryRecursiveDescentForPrice
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@"..price" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 5u); // 4 book prices + 1 bicycle price
}

#pragma mark - Slice Tests

- (void)testQuerySliceFirstTwo
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[0:2]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 2u);
}

- (void)testQuerySliceFromStart
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[:2]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 2u);
}

- (void)testQuerySliceToEnd
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[2:]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 2u); // Last 2 books
}

#pragma mark - Filter Tests

- (void)testQueryFilterExistence
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[?(@.price)]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 4u); // All books have prices
}

- (void)testQueryFilterComparison
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[?(@.price < 10)]"
                                                            rootNode:self.rootNode];
  XCTAssertEqual(results.count, 2u); // Books with price < 10: Sayings (8.95) and Moby Dick (8.99)
}

- (void)testQueryFilterEquality
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[?(@.category == 'fiction')]"
                                                            rootNode:self.rootNode];
  XCTAssertEqual(results.count, 3u); // 3 fiction books
}

#pragma mark - Union Tests

- (void)testQueryUnionOfIndices
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store.book[0,2]" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 2u);
}

#pragma mark - Result Path Tests

- (void)testResultIncludesPath
{
  NSArray<DEJJsonPathResult *> *results = [DEJJsonPathFilter queryWithPath:@".store.bicycle.color"
                                                                  rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject.path, @"$.store.bicycle.color");
}

- (void)testResultPathForArrayElement
{
  NSArray<DEJJsonPathResult *> *results = [DEJJsonPathFilter queryWithPath:@".store.book[1].title"
                                                                  rootNode:self.rootNode];
  XCTAssertEqual(results.count, 1u);
  XCTAssertEqualObjects(results.firstObject.path, @"$.store.book[1].title");
}

#pragma mark - Node Matching Tests

- (void)testNodeMatchesPath
{
  DEJNode *storeNode = [self childOfNode:self.rootNode withKey:@"store"];
  XCTAssertTrue([DEJJsonPathFilter node:storeNode matchesPath:@".store" rootNode:self.rootNode]);
  XCTAssertFalse([DEJJsonPathFilter node:storeNode matchesPath:@".expensive" rootNode:self.rootNode]);
}

#pragma mark - Edge Cases

- (void)testNilRootNode
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@".store" rootNode:nil];
  XCTAssertEqual(results.count, 0u);
}

- (void)testInvalidPathReturnsEmpty
{
  NSArray<DEJNode *> *results = [DEJJsonPathFilter nodesMatchingPath:@"invalid" rootNode:self.rootNode];
  XCTAssertEqual(results.count, 0u);
}

#pragma mark - Helper Methods

- (DEJNode *)childOfNode:(DEJNode *)node withKey:(NSString *)key
{
  for (DEJNode *child in node.children) {
    if ([child.key isEqualToString:key]) {
      return child;
    }
  }
  return nil;
}

@end
