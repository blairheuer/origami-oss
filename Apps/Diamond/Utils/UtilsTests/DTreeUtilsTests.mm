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

#import <Utils/DTreeUtils.h>
#import <Utils/NSArray+DAdditions.h>

@interface MyTree : NSObject <DTreeProtocol>

@property (nonatomic, readonly, copy) NSArray<MyTree *> *children;
@property (nullable, nonatomic, readonly, weak) MyTree *parent;
@property (nonatomic, assign) NSUInteger value;

+ (instancetype)treeWithValue:(NSUInteger)value children:(nullable NSArray<MyTree *> *)children;

@end

@implementation MyTree

+ (instancetype)treeWithValue:(NSUInteger)value children:(nullable NSArray<MyTree *> *)children
{
  MyTree *node = [[self alloc] init];
  if (!node) {
    return nil;
  }

  node->_value = value;
  node->_children = [children copy];

  return node;
}

- (NSNumber *)key
{
  return @(_value);
}

- (instancetype)treeWithChildren:(NSArray<id> *)newChildren
{
  return [self.class treeWithValue:self.value children:newChildren];
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToMyTree:object];
}

- (BOOL)isEqualToMyTree:(MyTree *)other
{
  if (other == self) {
    return YES;
  }

  return other && _value == other->_value &&
    (_children == other->_children || [_children isEqualToArray:other->_children]);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%lu", _value];
}

@end

@interface DTreeUtilsTests : XCTestCase

@end

@implementation DTreeUtilsTests

- (void)testDFSToArray
{
  /*

   +-------------------------+
   |             +---+       |
   |             | 1 |       |
   |             +---+       |
   |               |         |
   |          +----+---+     |
   |        +-+-+     +-+-+  |
   |        | 2 |     | 3 |  |
   |        +---+     +---+  |
   |          |              |
   |   +------+------+       |
   | +-+-+  +-+-+  +-+-+     |
   | | 4 |  | 5 |  | 6 |     |
   | +---+  +---+  +---+     |
   +-------------------------+

   Considering we have a tree structure like the diagram above
   A DFS Traversal should return 1,2,4,5,6,3

   */

  MyTree *four = [MyTree treeWithValue:4 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:nil];
  MyTree *six = [MyTree treeWithValue:6 children:nil];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *two = [MyTree treeWithValue:2 children:@[ four, five, six ]];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, three ]];

  NSArray<MyTree *> *dfsArray = [DTreeUtils arrayFromTree:one traversal:DTreeTraversalDFS];
  NSArray<MyTree *> *expected = @[ one, two, four, five, six, three ];
  XCTAssertEqualObjects(dfsArray, expected);
}

- (void)testFindMultipleCyclicNodes
{
  /**

   +------------------------+
   |          +---+         |
   |          | 0 |         |
   |          +---+         |
   |            |           |
   |          +-+-+         |
   |          | 1 |         |
   |          +---+         |
   |            |           |
   |      +-----+-----+     |
   |      |     |     |     |
   |    +-+-+ +-+-+ +-+-+   |
   |    | 2 | | 1 | | 3 |   |
   |    +---+ +---+ +---+   |
   |            |           |
   |        +---+----+      |
   |        |        |      |
   |      +---+    +---+    |
   |      | 4 |    | 5 |    |
   |      +---+    +---+    |
   |                 |      |
   |                 |      |
   |               +---+    |
   |               | 1 |    |
   |               +---+    |
   |                 |      |
   |                 |      |
   |               +---+    |
   |               | 6 |    |
   |               +---+    |
   +------------------------+

   Considering we have a tree structure like the diagram above
   The paths where there's repetition are the ones with 1:
   [0, 0, 1] and [0, 0, 1, 1, 0]
   */

  MyTree *six = [MyTree treeWithValue:6 children:nil];
  MyTree *repeatedTwo = [MyTree treeWithValue:1 children:@[ six ]];
  MyTree *four = [MyTree treeWithValue:4 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:@[ repeatedTwo ]];
  MyTree *repeatedOne = [MyTree treeWithValue:1 children:@[ four, five ]];
  MyTree *two = [MyTree treeWithValue:2 children:nil];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, repeatedOne, three ]];
  MyTree *root = [MyTree treeWithValue:0 children:@[ one ]];

  NSArray<MyTree *> *dfsArray = [DTreeUtils arrayFromTree:root traversal:DTreeTraversalDFS];
  NSArray<MyTree *> *expected = @[ root, one, two, repeatedOne, four, five, repeatedTwo, six, three ];

  XCTAssertEqualObjects(dfsArray, expected);

  NSSet<NSIndexPath *> *indices = [DTreeUtils pathsOfCircularDependencies:root];
  NSUInteger indexes1[] = {0, 0, 1};
  NSIndexPath *indexPath1 = [[NSIndexPath alloc] initWithIndexes:indexes1 length:3];

  NSUInteger indexes2[] = {0, 0, 1, 1, 0};
  NSIndexPath *indexPath2 = [[NSIndexPath alloc] initWithIndexes:indexes2 length:5];

  NSSet<NSIndexPath *> *expectedIndices = [NSSet setWithArray:@[ indexPath1, indexPath2 ]];
  XCTAssertEqualObjects(indices, expectedIndices);
}

- (void)testFindNoCycles
{
  /*

   +-------------------------+
   |             +---+       |
   |             | 1 |       |
   |             +---+       |
   |               |         |
   |          +----+---+     |
   |        +-+-+     +-+-+  |
   |        | 2 |     | 3 |  |
   |        +---+     +---+  |
   |          |              |
   |   +------+------+       |
   | +-+-+  +-+-+  +-+-+     |
   | | 4 |  | 5 |  | 6 |     |
   | +---+  +---+  +---+     |
   +-------------------------+

   Considering we have a tree structure like the diagram above
   There should be no cycles.
   */

  MyTree *four = [MyTree treeWithValue:4 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:nil];
  MyTree *six = [MyTree treeWithValue:6 children:nil];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *two = [MyTree treeWithValue:2 children:@[ four, five, six ]];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, three ]];

  NSSet<NSIndexPath *> *indices = [DTreeUtils pathsOfCircularDependencies:one];
  XCTAssertTrue(indices.count == 0, @"There shouldn't be any cycle in this graph");
}

- (void)testFindDeeplyNestedRepeatedNodeKey
{
  MyTree *twelve = [MyTree treeWithValue:12 children:nil];
  MyTree *repeated = [MyTree treeWithValue:1 children:nil];
  MyTree *eleven = [MyTree treeWithValue:11 children:nil];
  MyTree *ten = [MyTree treeWithValue:10 children:@[ twelve ]];
  MyTree *nine = [MyTree treeWithValue:9 children:@[ ten, eleven, repeated ]];
  MyTree *eight = [MyTree treeWithValue:8 children:@[ nine ]];
  MyTree *four = [MyTree treeWithValue:4 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:nil];
  MyTree *six = [MyTree treeWithValue:6 children:nil];
  MyTree *seven = [MyTree treeWithValue:7 children:@[ eight ]];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *two = [MyTree treeWithValue:2 children:@[ four, five, six, seven ]];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, three ]];

  NSSet<NSIndexPath *> *indices = [DTreeUtils pathsOfCircularDependencies:one];

  NSUInteger indexes[] = {0, 0, 3, 0, 0, 2};
  NSIndexPath *indexPath = [[NSIndexPath alloc] initWithIndexes:indexes length:6];

  NSSet<NSIndexPath *> *expectedIndices = [NSSet setWithArray:@[ indexPath ]];
  XCTAssertEqualObjects(indices, expectedIndices);
}

- (void)testNodesByIndexPathFound
{
  MyTree *twelve = [MyTree treeWithValue:12 children:nil];
  MyTree *repeated = [MyTree treeWithValue:1 children:nil];
  MyTree *eleven = [MyTree treeWithValue:11 children:nil];
  MyTree *ten = [MyTree treeWithValue:10 children:@[ twelve ]];
  MyTree *nine = [MyTree treeWithValue:9 children:@[ ten, eleven, repeated ]];
  MyTree *eight = [MyTree treeWithValue:8 children:@[ nine ]];
  MyTree *four = [MyTree treeWithValue:4 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:nil];
  MyTree *six = [MyTree treeWithValue:6 children:nil];
  MyTree *seven = [MyTree treeWithValue:7 children:@[ eight ]];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *two = [MyTree treeWithValue:2 children:@[ four, five, six, seven ]];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, three ]];

  NSUInteger indexes[] = {0, 0, 3, 0, 0, 2};
  NSIndexPath *indexPath = [[NSIndexPath alloc] initWithIndexes:indexes length:6];

  NSArray<MyTree *> *foundNodes = [DTreeUtils nodesInTree:one byIndexPath:indexPath];
  NSArray<MyTree *> *expectedNodes = @[ one, two, seven, eight, nine, repeated ];
  XCTAssertEqualObjects(foundNodes, expectedNodes);
}

- (void)testNodesByIndexPathNotFound
{
  MyTree *four = [MyTree treeWithValue:4 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:nil];
  MyTree *six = [MyTree treeWithValue:6 children:nil];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *two = [MyTree treeWithValue:2 children:@[ four, five, six ]];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, three ]];

  NSUInteger indexes[] = {0, 1, 0};
  NSIndexPath *indexPath = [[NSIndexPath alloc] initWithIndexes:indexes length:3];

  NSArray<MyTree *> *foundNodes = [DTreeUtils nodesInTree:one byIndexPath:indexPath];
  XCTAssertTrue(foundNodes.count == 0);
}

- (void)testReplaceRepeatedNodesInATree
{
  /*
   Imagine the following tree structure (which looks more like a linked list):
   A -> B -> A -> B

   Where we have two repeated elements.
   At the end of this change we should have something like
   A -> B -> C -> D
  */

  MyTree *Bx = [MyTree treeWithValue:2 children:nil];
  MyTree *Ax = [MyTree treeWithValue:1 children:@[ Bx ]];
  MyTree *B = [MyTree treeWithValue:2 children:@[ Ax ]];
  MyTree *A = [MyTree treeWithValue:1 children:@[ B ]];
  MyTree *root = [MyTree treeWithValue:0 children:@[ A ]];

  NSSet<NSIndexPath *> *indices = [DTreeUtils pathsOfCircularDependencies:root];
  XCTAssertTrue(indices.count == 2, @"There should be two repeated keys");

  for (NSIndexPath *path in indices) {
    NSArray<MyTree *> *foundNodes = [DTreeUtils nodesInTree:root byIndexPath:path];
    XCTAssertTrue(foundNodes.count > 1);
    root = (MyTree *)[DTreeUtils updateTree:root
                            nodeAtIndexPath:path
                          withUpdatingBlock:^id _Nonnull(id<DTreeProtocol> _Nonnull oldNode) {
                            MyTree *tmp = static_cast<MyTree *>(oldNode);
                            return [MyTree treeWithValue:tmp.value * 100 children:tmp.children];
                          }];
  }

  indices = [DTreeUtils pathsOfCircularDependencies:root];
  XCTAssertTrue(indices.count == 0, @"There shouldn't be any repeated key here");
  NSArray<MyTree *> *dfsArray = [DTreeUtils arrayFromTree:root traversal:DTreeTraversalDFS];
  NSArray<NSNumber *> *values = [dfsArray map:^id(MyTree *obj) {
    return @(obj.value);
  }];

  NSArray<NSNumber *> *expectedValues = @[ @0, @1, @2, @100, @200 ];
  XCTAssertEqualObjects(values, expectedValues);
}

- (void)testReplaceRepeatedNodesAreSiblings
{
  /*

   +-------------------------+
   |             +---+       |
   |             | 1 |       |
   |             +---+       |
   |               |         |
   |          +----+---+     |
   |        +-+-+     +-+-+  |
   |        | 2 |     | 3 |  |
   |        +---+     +---+  |
   |          |              |
   |   +------+------+       |
   | +-+-+  +-+-+  +-+-+     |
   | | 1 |  | 5 |  | 1 |     |
   | +---+  +---+  +---+     |
   +-------------------------+

   Considering we have a tree structure like the diagram above
   There are two nodes that need to be replaced and both are siblings.
   */

  MyTree *four = [MyTree treeWithValue:1 children:nil];
  MyTree *five = [MyTree treeWithValue:5 children:nil];
  MyTree *six = [MyTree treeWithValue:1 children:nil];
  MyTree *three = [MyTree treeWithValue:3 children:nil];
  MyTree *two = [MyTree treeWithValue:2 children:@[ four, five, six ]];
  MyTree *one = [MyTree treeWithValue:1 children:@[ two, three ]];

  NSSet<NSIndexPath *> *indices = [DTreeUtils pathsOfCircularDependencies:one];
  XCTAssertTrue(indices.count == 2, @"There should be two repeated keys");

  __block NSInteger counter = 99;

  for (NSIndexPath *path in indices) {
    NSArray<MyTree *> *foundNodes = [DTreeUtils nodesInTree:one byIndexPath:path];
    XCTAssertTrue(foundNodes.count > 1);
    one = (MyTree *)[DTreeUtils updateTree:one
                           nodeAtIndexPath:path
                         withUpdatingBlock:^id _Nonnull(id<DTreeProtocol> _Nonnull oldNode) {
                           MyTree *tmp = static_cast<MyTree *>(oldNode);
                           counter++;
                           return [MyTree treeWithValue:tmp.value + counter children:tmp.children];
                         }];
  }

  NSArray<MyTree *> *dfsArray = [DTreeUtils arrayFromTree:one traversal:DTreeTraversalDFS];
  NSArray<NSNumber *> *values = [dfsArray map:^id(MyTree *obj) {
    return @(obj.value);
  }];

  NSArray<NSNumber *> *expectedValues = @[ @1, @2, @101, @5, @102, @3 ];
  XCTAssertEqualObjects(values, expectedValues);
}

@end
