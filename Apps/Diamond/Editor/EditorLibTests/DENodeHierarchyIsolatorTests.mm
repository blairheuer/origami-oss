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

#import <EditorTestInfra/DEPortBindingsState+TestUtils.h>
#import <EditorTestInfra/DERendererTestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DELayer.h>
#import <Model/DENodeHierarchyIsolator.h>

@interface DENodeHierarchyIsolatorTests : XCTestCase

@end

@implementation DENodeHierarchyIsolatorTests

- (void)test_FindSimpleNode
{
  const DEIdentifier mainLayer = 12299;

  DTComposition c =
    DTComposition().child(DTScreen().child(DTGroup().child(DTText()).child(DTGroup(mainLayer).child(DTRectangle()))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DENodeHierarchyIsolator *finder =
    [[DENodeHierarchyIsolator alloc] initWithContainer:editor.currentContainer
                                         bindingsState:testEditor.bindingsState
                                                values:testEditor.modelController.portValuesManager.staticPortValues];

  // Find all hierarchies that do not contain a text layer.
  DEHierarchyNodeStateChecker validationBlock = ^DEHierarchyNodeState(DEPatchInstance *instance,
                                                                      DELayer *layer,
                                                                      DELayer *parent,
                                                                      DEPatchContainer *container,
                                                                      DEPortBindingsState *bindingsState,
                                                                      DIdentifierDictionary<DEValue *> *values) {
    if ([instance.prototype isEqualToString:DEPatchPrototypeTextLayer]) {
      return DEHierarchyNodeStateInvalid;
    }

    const BOOL hasChildren = (layer.sublayers.count + layer.maskedLayers.count) > 0;
    if ([instance isGroup] && hasChildren) {
      return DEHierarchyNodeStateTracking;
    }
    return DEHierarchyNodeStateNonImportant;
  };

  auto identifiers = [finder isolatedHierarchyNodes:validationBlock];

  // There must be only one hierarchy found.
  XCTAssertEqual(identifiers.count, 1);

  // mainLayer should be the correct hierarchy.
  XCTAssertTrue([identifiers containsObject:@(mainLayer)]);
}

- (void)test_NoValidHierarchiesFound
{
  DTComposition c =
    DTComposition().child(DTScreen().child(DTGroup().child(DTRectangle()).child(DTGroup().child(DTText()))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DENodeHierarchyIsolator *finder =
    [[DENodeHierarchyIsolator alloc] initWithContainer:editor.currentContainer
                                         bindingsState:testEditor.bindingsState
                                                values:testEditor.modelController.portValuesManager.staticPortValues];

  // Find all hierarchies that do not contain a text layer.
  DEHierarchyNodeStateChecker validationBlock = ^DEHierarchyNodeState(DEPatchInstance *instance,
                                                                      DELayer *layer,
                                                                      DELayer *parent,
                                                                      DEPatchContainer *container,
                                                                      DEPortBindingsState *bindingsState,
                                                                      DIdentifierDictionary<DEValue *> *values) {
    if ([instance.prototype isEqualToString:DEPatchPrototypeTextLayer]) {
      return DEHierarchyNodeStateInvalid;
    }

    const BOOL hasChildren = (layer.sublayers.count + layer.maskedLayers.count) > 0;
    if ([instance isGroup] && hasChildren) {
      return DEHierarchyNodeStateTracking;
    }
    return DEHierarchyNodeStateNonImportant;
  };

  auto identifiers = [finder isolatedHierarchyNodes:validationBlock];

  // There are no valid hierarchies in this test, so the set should be empty
  XCTAssertEqual(identifiers.count, 0);
}

- (void)test_FindMultipleNodes
{
  const DEIdentifier node1 = DEIdentifierCreate();
  const DEIdentifier node2 = DEIdentifierCreate();
  const DEIdentifier node3 = DEIdentifierCreate();

  DTComposition c = DTComposition().child(DTScreen().child(
    DTGroup()
      .child(DTRectangle())
      .child(DTGroup())
      .child(DTGroup()
               .child(DTRectangle())
               .child(DTGroup().child(DTGroup()
                                        .child(DTGroup().child(DTText()))
                                        .child(DTRectangle())
                                        .child(DTRectangle())
                                        .child(DTGroup()
                                                 .child(DTGroup(node1).child(DTRectangle()))
                                                 .child(DTText())
                                                 .child(DTGroup(node2).child(DTRectangle()).child(DTRectangle()))
                                                 .child(DTRectangle())
                                                 .child(DTGroup(node3).child(DTRectangle()).child(DTRectangle()))))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DENodeHierarchyIsolator *finder =
    [[DENodeHierarchyIsolator alloc] initWithContainer:editor.currentContainer
                                         bindingsState:testEditor.bindingsState
                                                values:testEditor.modelController.portValuesManager.staticPortValues];

  // Find all hierarchies that do not contain a text layer.
  DEHierarchyNodeStateChecker validationBlock = ^DEHierarchyNodeState(DEPatchInstance *instance,
                                                                      DELayer *layer,
                                                                      DELayer *parent,
                                                                      DEPatchContainer *container,
                                                                      DEPortBindingsState *bindingsState,
                                                                      DIdentifierDictionary<DEValue *> *values) {
    if ([instance.prototype isEqualToString:DEPatchPrototypeTextLayer]) {
      return DEHierarchyNodeStateInvalid;
    }

    const BOOL hasChildren = (layer.sublayers.count + layer.maskedLayers.count) > 0;
    if ([instance isGroup] && hasChildren) {
      return DEHierarchyNodeStateTracking;
    }
    return DEHierarchyNodeStateNonImportant;
  };

  auto identifiers = [finder isolatedHierarchyNodes:validationBlock];

  // There are three valid hierarchies in this test.
  XCTAssertEqual(identifiers.count, 3);

  // should contain the correct hierarchies.
  XCTAssertTrue([identifiers containsObject:@(node1)]);
  XCTAssertTrue([identifiers containsObject:@(node2)]);
  XCTAssertTrue([identifiers containsObject:@(node3)]);
}

- (void)test_FindOnlyTopLevelHierarchy
{
  const DEIdentifier topLevelNode = DEIdentifierCreate();
  const DEIdentifier node1 = DEIdentifierCreate();
  const DEIdentifier node2 = DEIdentifierCreate();
  const DEIdentifier node3 = DEIdentifierCreate();

  DTComposition c = DTComposition().child(DTScreen().child(
    DTGroup()
      .child(DTRectangle())
      .child(DTGroup())
      .child(DTGroup()
               .child(DTRectangle())
               .child(DTGroup().child(DTGroup()
                                        .child(DTGroup().child(DTText()))
                                        .child(DTRectangle())
                                        .child(DTRectangle())
                                        .child(DTGroup(topLevelNode)
                                                 .child(DTGroup(node1).child(DTRectangle()))
                                                 .child(DTGroup(node2).child(DTRectangle()).child(DTRectangle()))
                                                 .child(DTRectangle())
                                                 .child(DTGroup(node3).child(DTRectangle()).child(DTRectangle()))))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DENodeHierarchyIsolator *finder =
    [[DENodeHierarchyIsolator alloc] initWithContainer:editor.currentContainer
                                         bindingsState:testEditor.bindingsState
                                                values:testEditor.modelController.portValuesManager.staticPortValues];

  // Find all hierarchies that do not contain a text layer.
  DEHierarchyNodeStateChecker validationBlock = ^DEHierarchyNodeState(DEPatchInstance *instance,
                                                                      DELayer *layer,
                                                                      DELayer *parent,
                                                                      DEPatchContainer *container,
                                                                      DEPortBindingsState *bindingsState,
                                                                      DIdentifierDictionary<DEValue *> *values) {
    if ([instance.prototype isEqualToString:DEPatchPrototypeTextLayer]) {
      return DEHierarchyNodeStateInvalid;
    }

    const BOOL hasChildren = (layer.sublayers.count + layer.maskedLayers.count) > 0;
    if ([instance isGroup] && hasChildren) {
      return DEHierarchyNodeStateTracking;
    }
    return DEHierarchyNodeStateNonImportant;
  };

  auto identifiers = [finder isolatedHierarchyNodes:validationBlock];

  // Although there are several valid hierarchies in this test, only the top-most should be returned
  XCTAssertEqual(identifiers.count, 1);

  // The set shouldn't contain any of the non-top level hierarchies.
  XCTAssertFalse([identifiers containsObject:@(node1)]);
  XCTAssertFalse([identifiers containsObject:@(node2)]);
  XCTAssertFalse([identifiers containsObject:@(node3)]);

  // Must contain the top level node.
  XCTAssertTrue([identifiers containsObject:@(topLevelNode)]);
}

@end
