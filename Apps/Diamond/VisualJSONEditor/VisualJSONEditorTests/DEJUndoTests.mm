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
#import "DEJNode.h"
#import "DEJNodeSnapshot.h"
#import "DEJUndoManager.h"

@interface DEJUndoTests : XCTestCase
@property (nonatomic, strong) DEJDocument *document;
@property (nonatomic, strong) DEJNode *rootNode;
@end

@implementation DEJUndoTests

- (void)setUp
{
  [super setUp];
  // Create a test document with sample data
  NSDictionary *testJSON = @{
    @"name" : @"Test",
    @"count" : @42,
    @"enabled" : @YES,
    @"items" : @[ @"one", @"two" ],
    @"nested" : @ {@"value" : @100}
  };
  NSData *data = [NSJSONSerialization dataWithJSONObject:testJSON options:0 error:nil];
  self.document = [DEJDocument documentWithData:data error:nil];
  self.rootNode = self.document.rootNode;
}

- (void)tearDown
{
  self.document = nil;
  self.rootNode = nil;
  [super tearDown];
}

#pragma mark - Node Snapshot Tests

- (void)testShallowSnapshot
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.key = @"testKey";
  node.value = @"testValue";

  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot snapshotWithNode:node];

  XCTAssertEqual(snapshot.type, DEJNodeTypeString);
  XCTAssertEqualObjects(snapshot.key, @"testKey");
  XCTAssertEqualObjects(snapshot.value, @"testValue");
  XCTAssertEqual(snapshot.childSnapshots.count, 0);
}

- (void)testDeepSnapshot
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeObject];
  parent.key = @"parent";

  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeString];
  child1.key = @"child1";
  child1.value = @"value1";
  [parent addChild:child1];

  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.key = @"child2";
  child2.value = @42;
  [parent addChild:child2];

  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot deepSnapshotWithNode:parent];

  XCTAssertEqual(snapshot.type, DEJNodeTypeObject);
  XCTAssertEqualObjects(snapshot.key, @"parent");
  XCTAssertEqual(snapshot.childSnapshots.count, 2);
  XCTAssertEqualObjects(snapshot.childSnapshots[0].key, @"child1");
  XCTAssertEqualObjects(snapshot.childSnapshots[0].value, @"value1");
  XCTAssertEqualObjects(snapshot.childSnapshots[1].key, @"child2");
  XCTAssertEqualObjects(snapshot.childSnapshots[1].value, @42);
}

- (void)testRestoreToNode
{
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeString];
  original.key = @"original";
  original.value = @"originalValue";

  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot snapshotWithNode:original];

  // Modify the node
  original.key = @"modified";
  original.value = @"modifiedValue";

  // Restore from snapshot
  [snapshot restoreToNode:original];

  XCTAssertEqualObjects(original.key, @"original");
  XCTAssertEqualObjects(original.value, @"originalValue");
}

- (void)testRestoreTreeToNode
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"child";
  child.value = @"original";
  [parent addChild:child];

  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot deepSnapshotWithNode:parent];

  // Modify the tree
  [parent removeChildAtIndex:0];
  DEJNode *newChild = [DEJNode nodeWithType:DEJNodeTypeNumber];
  newChild.key = @"newChild";
  newChild.value = @999;
  [parent addChild:newChild];

  // Restore from snapshot
  [snapshot restoreTreeToNode:parent];

  XCTAssertEqual(parent.childCount, 1);
  XCTAssertEqualObjects(parent.children[0].key, @"child");
  XCTAssertEqualObjects(parent.children[0].value, @"original");
}

#pragma mark - Undo Manager Basic Tests

- (void)testUndoManagerCreation
{
  DEJUndoManager *undoManager = [[DEJUndoManager alloc] init];

  XCTAssertNotNil(undoManager);
  XCTAssertNotNil(undoManager.undoManager);
  XCTAssertFalse(undoManager.canUndo);
  XCTAssertFalse(undoManager.canRedo);
}

- (void)testDocumentHasUndoManager
{
  XCTAssertNotNil(self.document.undoManager);
}

- (void)testUndoRegistrationControl
{
  DEJUndoManager *undoManager = [[DEJUndoManager alloc] init];

  XCTAssertTrue(undoManager.isUndoRegistrationEnabled);

  [undoManager disableUndoRegistration];
  XCTAssertFalse(undoManager.isUndoRegistrationEnabled);

  [undoManager enableUndoRegistration];
  XCTAssertTrue(undoManager.isUndoRegistrationEnabled);
}

#pragma mark - Key Change Undo Tests

- (void)testUndoKeyChange
{
  // Find a node with a key
  DEJNode *node = self.rootNode.children[0]; // "count" (sorted alphabetically)
  NSString *originalKey = node.key;

  // Change the key
  NSString *newKey = @"newKey";
  node.key = newKey;

  // Register undo with old key
  [self.document.undoManager registerKeyChangeForNode:node oldKey:originalKey];

  XCTAssertEqualObjects(node.key, newKey);
  XCTAssertTrue(self.document.undoManager.canUndo);

  // Undo
  [self.document.undoManager undo];

  XCTAssertEqualObjects(node.key, originalKey);
  XCTAssertTrue(self.document.undoManager.canRedo);

  // Redo
  [self.document.undoManager redo];

  XCTAssertEqualObjects(node.key, newKey);
}

#pragma mark - Value Change Undo Tests

- (void)testUndoValueChange
{
  // Find a string node
  DEJNode *nameNode = nil;
  for (DEJNode *child in self.rootNode.children) {
    if ([child.key isEqualToString:@"name"]) {
      nameNode = child;
      break;
    }
  }
  XCTAssertNotNil(nameNode);

  NSString *originalValue = nameNode.value;
  NSString *newValue = @"NewName";

  // Change value and register undo
  [self.document.undoManager registerValueChangeForNode:nameNode oldValue:originalValue];
  nameNode.value = newValue;

  XCTAssertEqualObjects(nameNode.value, newValue);
  XCTAssertTrue(self.document.undoManager.canUndo);

  // Undo
  [self.document.undoManager undo];

  XCTAssertEqualObjects(nameNode.value, originalValue);
}

- (void)testUndoNumberValueChange
{
  // Find the count node
  DEJNode *countNode = nil;
  for (DEJNode *child in self.rootNode.children) {
    if ([child.key isEqualToString:@"count"]) {
      countNode = child;
      break;
    }
  }
  XCTAssertNotNil(countNode);

  NSNumber *originalValue = countNode.value;
  NSNumber *newValue = @100;

  // Change value and register undo
  [self.document.undoManager registerValueChangeForNode:countNode oldValue:originalValue];
  countNode.value = newValue;

  XCTAssertEqualObjects(countNode.value, newValue);

  // Undo
  [self.document.undoManager undo];

  XCTAssertEqualObjects(countNode.value, originalValue);
}

#pragma mark - Type Change Undo Tests

- (void)testUndoTypeChange
{
  // Find the name node (String)
  DEJNode *nameNode = nil;
  for (DEJNode *child in self.rootNode.children) {
    if ([child.key isEqualToString:@"name"]) {
      nameNode = child;
      break;
    }
  }
  XCTAssertNotNil(nameNode);
  XCTAssertEqual(nameNode.type, DEJNodeTypeString);

  // Take snapshot before type change
  DEJNodeSnapshot *beforeSnapshot = [DEJNodeSnapshot deepSnapshotWithNode:nameNode];

  // Change type
  [nameNode convertToType:DEJNodeTypeNumber];
  [self.document.undoManager registerTypeChangeForNode:nameNode beforeSnapshot:beforeSnapshot];

  XCTAssertEqual(nameNode.type, DEJNodeTypeNumber);

  // Undo
  [self.document.undoManager undo];

  XCTAssertEqual(nameNode.type, DEJNodeTypeString);
  XCTAssertEqualObjects(nameNode.value, @"Test");
}

- (void)testUndoTypeChangeWithChildren
{
  // Find the items array
  DEJNode *itemsNode = nil;
  for (DEJNode *child in self.rootNode.children) {
    if ([child.key isEqualToString:@"items"]) {
      itemsNode = child;
      break;
    }
  }
  XCTAssertNotNil(itemsNode);
  XCTAssertEqual(itemsNode.type, DEJNodeTypeArray);
  XCTAssertEqual(itemsNode.childCount, 2);

  // Take snapshot before type change
  DEJNodeSnapshot *beforeSnapshot = [DEJNodeSnapshot deepSnapshotWithNode:itemsNode];

  // Change type to string (loses children)
  [itemsNode convertToType:DEJNodeTypeString];
  [self.document.undoManager registerTypeChangeForNode:itemsNode beforeSnapshot:beforeSnapshot];

  XCTAssertEqual(itemsNode.type, DEJNodeTypeString);
  XCTAssertEqual(itemsNode.childCount, 0);

  // Undo should restore array with children
  [self.document.undoManager undo];

  XCTAssertEqual(itemsNode.type, DEJNodeTypeArray);
  XCTAssertEqual(itemsNode.childCount, 2);
}

#pragma mark - Add/Delete Node Undo Tests

- (void)testUndoAddNode
{
  NSUInteger originalChildCount = self.rootNode.childCount;

  // Add a new node
  DEJNode *newNode = [DEJNode nodeWithType:DEJNodeTypeString];
  newNode.key = @"newKey";
  newNode.value = @"newValue";
  NSUInteger insertIndex = originalChildCount;
  [self.rootNode addChild:newNode];
  [self.document.undoManager registerAddNode:newNode toParent:self.rootNode atIndex:insertIndex];

  XCTAssertEqual(self.rootNode.childCount, originalChildCount + 1);

  // Undo
  [self.document.undoManager undo];

  XCTAssertEqual(self.rootNode.childCount, originalChildCount);

  // Redo
  [self.document.undoManager redo];

  XCTAssertEqual(self.rootNode.childCount, originalChildCount + 1);
}

- (void)testUndoDeleteNode
{
  NSUInteger originalChildCount = self.rootNode.childCount;

  // Get a node to delete
  DEJNode *nodeToDelete = self.rootNode.children[0];
  NSUInteger deleteIndex = 0;
  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot deepSnapshotWithNode:nodeToDelete];

  // Delete the node
  [self.rootNode removeChildAtIndex:deleteIndex];
  [self.document.undoManager registerDeleteNodeWithSnapshot:snapshot fromParent:self.rootNode atIndex:deleteIndex];

  XCTAssertEqual(self.rootNode.childCount, originalChildCount - 1);

  // Undo
  [self.document.undoManager undo];

  XCTAssertEqual(self.rootNode.childCount, originalChildCount);

  // Redo
  [self.document.undoManager redo];

  XCTAssertEqual(self.rootNode.childCount, originalChildCount - 1);
}

#pragma mark - Multiple Undo Levels Tests

- (void)testMultipleUndoLevels
{
  // Find the name node
  DEJNode *nameNode = nil;
  for (DEJNode *child in self.rootNode.children) {
    if ([child.key isEqualToString:@"name"]) {
      nameNode = child;
      break;
    }
  }
  XCTAssertNotNil(nameNode);

  NSString *original = nameNode.value;
  NSString *newValue = @"ChangedValue";

  // Make a change
  nameNode.value = newValue;
  [self.document.undoManager registerValueChangeForNode:nameNode oldValue:original];

  XCTAssertEqualObjects(nameNode.value, newValue);
  XCTAssertTrue(self.document.undoManager.canUndo);

  // Undo
  [self.document.undoManager undo];
  XCTAssertEqualObjects(nameNode.value, original);
  XCTAssertTrue(self.document.undoManager.canRedo);

  // Redo
  [self.document.undoManager redo];
  XCTAssertEqualObjects(nameNode.value, newValue);
}

#pragma mark - Remove All Actions Tests

- (void)testRemoveAllActions
{
  DEJNode *node = self.rootNode.children[0];
  NSString *originalKey = node.key;

  [self.document.undoManager registerKeyChangeForNode:node oldKey:originalKey];
  node.key = @"changed";

  XCTAssertTrue(self.document.undoManager.canUndo);

  [self.document.undoManager removeAllActions];

  XCTAssertFalse(self.document.undoManager.canUndo);
  XCTAssertFalse(self.document.undoManager.canRedo);
}

#pragma mark - Undo Operation Names Tests

- (void)testUndoOperationNames
{
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationAdd), @"Add");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationDelete), @"Delete");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationModifyKey), @"Change Key");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationModifyValue), @"Change Value");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationModifyType), @"Change Type");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationMove), @"Move");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationCut), @"Cut");
  XCTAssertEqualObjects(DEJUndoOperationName(DEJUndoOperationPaste), @"Paste");
}

@end
