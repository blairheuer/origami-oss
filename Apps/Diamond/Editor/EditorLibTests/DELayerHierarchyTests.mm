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

#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>

@interface DELayerHierarchyTests : DERealBuiltinTestCase

@end

@implementation DELayerHierarchyTests

#pragma mark -[DELayerHierarchy find:]

- (void)test_lookingForAnIdNotInTheHierarchy_returnsNil
{
  DELayer *root = [[DELayer alloc] initWithIdentifier:123 sublayers:@[] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  XCTAssertNil([layerHierarchy find:23]);
}

- (void)test_lookingForTheRootId_returnsTheRoot
{
  DELayer *root = [[DELayer alloc] initWithIdentifier:123 sublayers:@[] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  XCTAssertEqual(root, [layerHierarchy find:123]);
}

- (void)test_lookingForARegularLayer_itFindsIt
{
  DELayer *leaf2 = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *leaf1 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ leaf1, leaf2 ] maskedLayers:@[]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  XCTAssertEqual(leaf2, [layerHierarchy find:3]);
}

- (void)test_lookingForAMaskedLayer_itFindsIt
{
  DELayer *leaf2 = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *leaf1 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf1, leaf2 ]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  XCTAssertEqual(leaf2, [layerHierarchy find:3]);
}

#pragma mark -[DELayerHierarchy layerHierarchyByRemovingLayerFromMask:]

- (void)test_unmaskingANonExistingLayer_itReturnsNil
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  XCTAssertNil([layerHierarchy layerHierarchyByRemovingLayerFromMask:44]);
}

- (void)test_unmaskingAExistingLayerThatIsNotMasked_itReturnsNil
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  XCTAssertNil([layerHierarchy layerHierarchyByRemovingLayerFromMask:1]);
}

- (void)test_unmaskingAExistingMaskedLayerButTheMaskedLayerIsTheRoot_itReturnsTheUpdatedHierarchy
{
  // This input case doesn't even make sense, realized after writing the test
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  DELayerHierarchy *result = [layerHierarchy layerHierarchyByRemovingLayerFromMask:1];
  XCTAssertNil(result);
}

- (void)test_unmaskingAExistingMaskedLayer_itReturnsTheUpdatedHierarchy
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  DELayer *expectedLeaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *expectedInner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *expectedRoot = [[DELayer alloc] initWithIdentifier:0
                                                    sublayers:@[ expectedInner, expectedLeaf ]
                                                 maskedLayers:@[]];
  DELayerHierarchy *expected = [DELayerHierarchy newWithRoot:expectedRoot];

  DELayerHierarchy *result = [layerHierarchy layerHierarchyByRemovingLayerFromMask:2];
  DEAssertEqualLayerHierarchies(expected, result);
}

- (void)test_deletingAMask
{
  DTComposition c = DTComposition(1).child(
    DTGroup(100).child(DTRectangle(10011).mask(DTRectangle(5000)).mask(DTRectangle(5001)).mask(DTRectangle(5002))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  // Select the Rectangle that is the mask
  [editor setFocus:[DEEditorFocus layerPatch:10011]];

  // Delete it
  [editor deleteSelectionWithPriorityRenderer:nil];

  // Check that it is gone. The siblings it was masking are moved up in the data model
  DTComposition d =
    DTComposition(1).child(DTGroup(100).child(DTRectangle(5000)).child(DTRectangle(5001)).child(DTRectangle(5002)));
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Undo, for fun
  [editor.undoManager undo];
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Redo, for fun
  [editor.undoManager redo];
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
}

- (void)test_deletingAMaskedMask
{
  DTComposition c = DTComposition(1).child(DTGroup(100).child(
    DTRectangle(10011)
      .mask(DTRectangle(5000))
      .mask(
        DTRectangle(
          5001) // This is being masked by 10011, and it is also masking 6000, 6001. This can happen in rare cases, even though it isn't actually supported by the product
          .mask(DTRectangle(6000))
          .mask(DTRectangle(6001)))
      .mask(DTRectangle(5002))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  // Select the Rectangle that is both a mask and being masked.
  [editor setFocus:[DEEditorFocus layerPatch:5001]];

  // Delete it
  [editor deleteSelectionWithPriorityRenderer:nil];

  // Check that it is gone. The siblings it was masking are moved up in the data model
  DTComposition d = DTComposition(1).child(DTGroup(100).child(DTRectangle(10011)
                                                                .mask(DTRectangle(5000))
                                                                .mask(DTRectangle(6000))
                                                                .mask(DTRectangle(6001))
                                                                .mask(DTRectangle(5002))));
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Undo, for fun
  [editor.undoManager undo];
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Redo, for fun
  [editor.undoManager redo];
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
}

- (void)test_deletingAVirtualSublayer
{
  DTComposition c = DTComposition(1).mainComponent(
    DTBasicLayerComponent("myComponent", 101, 201).sublayer(DTRectangle(102)).sublayerContainer());
  DTComposition expectedComposition = c;

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;

  // Select the Component.
  DEComponent *myComponent =
    [composition documentComponentWithPrototype:DEDocumentComponentPrototypeWithName(@"myComponent")];
  XCTAssertNotNil(myComponent, @"Could not find myComponent component.");

  // 1. And then the virtual sublayer.
  DEComponentInstance *myComponentVirtualSublayer = (DEComponentInstance *)[myComponent findVirtualSublayer];
  XCTAssertNotNil(myComponentVirtualSublayer, @"Could not find virtual sublayer main for myComponent.");

  // Enter component.
  DEPatchContainer *mainComponent = [editor.modelController.composition componentByTestName:@"myComponent"];
  [editor editMainComponentAndPushOnStack:mainComponent observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Select virtual sublayer and attempt to delete it.
  [editor setFocus:[DEEditorFocus layerPatch:myComponentVirtualSublayer.identifier]];
  [editor deleteSelectionWithPriorityRenderer:nil];

  // Check that the virtual sublayer is still there.
  XCTAssertTrue(
    expectedComposition.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Test in a different way: selecting.
  XCTAssertNotNil([myComponent findVirtualSublayer]);

  // 2. It should be allowed to delete both the virtual sublayer and the container sublayer container.
  DEComponentInstance *myComponentSublayerContainer = (DEComponentInstance *)[myComponent findSublayerContainer];
  [editor
    setFocus:[DEEditorFocus
               layerPatches:@[ @(myComponentVirtualSublayer.identifier), @(myComponentSublayerContainer.identifier) ]]];
  [editor deleteSelectionWithPriorityRenderer:nil];

  // Check that the virtual sublayer was deleted this time.
  expectedComposition =
    DTComposition(1).mainComponent(DTBasicLayerComponent("myComponent", 101, 201).sublayer(DTRectangle(102)));
  XCTAssertTrue(
    expectedComposition.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
}

#pragma mark - -[DELayerHierarchy replaceLayerWithId:withLayer:]

- (void)test_replacingANonExistingLayer_returnsSelf
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  DELayer *newLayer = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayerHierarchy *result = [layerHierarchy layerHierarchyByReplacingLayerWithId:333 withLayer:newLayer];

  DEAssertEqualLayerHierarchies(layerHierarchy, result);
}

- (void)test_replacingAnExistingLayer_returnsAnUpdatedLayerHierarchy
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  DELayer *newLayer = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];

  DELayer *expectedRoot = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ newLayer ] maskedLayers:@[]];
  DELayerHierarchy *expected = [DELayerHierarchy newWithRoot:expectedRoot];

  DELayerHierarchy *result = [layerHierarchy layerHierarchyByReplacingLayerWithId:1 withLayer:newLayer];

  DEAssertEqualLayerHierarchies(expected, result);
}

- (void)test_replacingAnExistingMaskedLayer_returnsAnUpdatedLayerHierarchy
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner ]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  DELayer *newLayer = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];

  DELayer *expectedRoot = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ newLayer ]];
  DELayerHierarchy *expected = [DELayerHierarchy newWithRoot:expectedRoot];

  DELayerHierarchy *result = [layerHierarchy layerHierarchyByReplacingLayerWithId:1 withLayer:newLayer];

  DEAssertEqualLayerHierarchies(expected, result);
}

#pragma mark - -[DELayerHierarchy layerHierarchyByTransferringSublayer:to:atIndex:]

- (void)testTransferLayerHierarchyFromChildToParent
{
  DEPatchContainer *before =
    DTComposition(1)
      .child(DTGroup(100)
               .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)).child(DTRectangle(10013)))
               .child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DEPatchContainer *expected = DTComposition(1)
                                 .child(DTGroup(100)
                                          .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)))
                                          .child(DTRectangle(10013))
                                          .child(DTRectangle(1002)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayerHierarchy *result = [before.layerHierarchy layerHierarchyByTransferringSublayer:10013 to:100 atIndex:1];

  DEAssertEqualLayerHierarchies(result, expected.layerHierarchy);
}

- (void)testTransferLayerHierarchyFromParentToChild
{
  DEPatchContainer *before = DTComposition(1)
                               .child(DTGroup(100)
                                        .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)))
                                        .child(DTRectangle(10013))
                                        .child(DTRectangle(1002)))
                               .buildCompositionAndValues(self.patchLibrary)
                               .composition.root;

  DEPatchContainer *expected =
    DTComposition(1)
      .child(DTGroup(100)
               .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)).child(DTRectangle(10013)))
               .child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DELayerHierarchy *result = [before.layerHierarchy layerHierarchyByTransferringSublayer:10013 to:1001 atIndex:0];

  DEAssertEqualLayerHierarchies(result, expected.layerHierarchy);
}

- (void)testTransferLayerHierarchySame
{
  DEPatchContainer *before =
    DTComposition(1)
      .child(DTGroup(100)
               .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)).child(DTRectangle(10013)))
               .child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DELayerHierarchy *result = [before.layerHierarchy layerHierarchyByTransferringSublayer:10013 to:1001 atIndex:0];
  // Moving the sublayer to the same parent at the same index should produce exactly the same.
  DEAssertEqualLayerHierarchies(result, before.layerHierarchy);
}

- (void)testTransferLayerHierarchyToRoot
{
  DEPatchContainer *before =
    DTComposition(1)
      .child(DTGroup(100)
               .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)).child(DTRectangle(10013)))
               .child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DELayerHierarchy *result = [before.layerHierarchy layerHierarchyByTransferringSublayer:100 to:1 atIndex:0];
  // Moving the sublayer to the same parent at the same index should produce exactly the same.
  DEAssertEqualLayerHierarchies(result, before.layerHierarchy);
}

#pragma mark - -[DELayerHierarchy areAnyAncestorsOfLayer:inIdentifierSet:]

- (void)testFilteringOutChildrenIfParentIsAlsoSelectedInHierarchy
{
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1000 sublayers:@[] maskedLayers:@[]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  NSSet<NSNumber *> *selectedIdentifiers = [NSSet setWithObjects:@0, @1000, nil];
  BOOL containsParent = [layerHierarchy areAnyAncestorsOfLayer:1000 inIdentifierSet:selectedIdentifiers];
  XCTAssertTrue(containsParent, @"Expected the parent to be found in the selected identifier set");
}

- (void)testFilteringOutChildrenWithNestedHierarchy
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2000 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1000 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  NSSet<NSNumber *> *selectedIdentifiers = [NSSet setWithObjects:@0, @2000, nil];
  BOOL containsParent = [layerHierarchy areAnyAncestorsOfLayer:2000 inIdentifierSet:selectedIdentifiers];
  XCTAssertTrue(containsParent, @"Expected the grandparent to be found in the selected identifier set");
}

- (void)testFilteringDoesntFilterLayerWhenItsTheOnlyItem
{
  DELayer *root = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:root];

  NSSet<NSNumber *> *selectedIdentifiers = [NSSet setWithObjects:@0, nil];
  BOOL containsParent = [layerHierarchy areAnyAncestorsOfLayer:0 inIdentifierSet:selectedIdentifiers];
  XCTAssertFalse(containsParent, @"Expected the parent to NOT be found as we just have a single layer");
}

#pragma mark -[DELayerHierarchy findParentOfLayerWithIdentifier:]

- (void)testParentOfSingleLayer
{
  DTComposition c = DTComposition(1).child(DTScreen(100).child(DTGroup(201).child(DTRectangle(202))));

  NSError *error = nil;
  auto compAndValues = c.buildCompositionAndValues(self.patchLibrary, YES, &error);
  XCTAssertNil(error, @"error %@", error.description);

  DELayer *parent = [compAndValues.composition.root.layerHierarchy findParentOfLayerWithIdentifier:202];
  XCTAssertEqual(parent.identifier, 201, @"Expected parent should be Group (201)");
}

- (void)testParentOfAMask
{
  DTComposition c = DTComposition(1).child(DTScreen(100).child(DTRectangle(201).mask(DTRectangle(202))));

  NSError *error = nil;
  auto compAndValues = c.buildCompositionAndValues(self.patchLibrary, YES, &error);
  XCTAssertNil(error, @"error %@", error.description);
  auto h = compAndValues.composition.root;

  DELayer *parentMask = [h.layerHierarchy findParentOfLayerWithIdentifier:202];
  DELayer *parentMasked = [h.layerHierarchy findParentOfLayerWithIdentifier:202];
  XCTAssertEqualObjects(parentMask, parentMasked, @"Both the Mask and the masked layer should have the same parent");
  XCTAssertEqual(parentMask.identifier, 100, @"Expected parent should be Artboard (100)");
}

- (void)testParentOfMaskInGroup
{
  DTComposition c =
    DTComposition(1).child(DTScreen(100).child(DTRectangle(201).mask(DTGroup(202).child(DTRectangle(301)))));

  NSError *error = nil;
  auto compAndValues = c.buildCompositionAndValues(self.patchLibrary, YES, &error);
  XCTAssertNil(error, @"error %@", error.description);
  auto h = compAndValues.composition.root;

  DELayer *parent = [h.layerHierarchy findParentOfLayerWithIdentifier:301];
  XCTAssertEqual(parent.identifier, 202, @"Expected parent should be Group (202)");
}

#pragma mark - -[DELayerHierarchy findNewSelectionAfterDeletingLayers:]

- (void)testSelectAfterDeletingNoMasks
{
  DTComposition c = DTComposition(1).child(
    DTScreen(100)
      .child(
        DTGroup(200).child(DTRectangle(300)).child(DTRectangle(301)).child(DTRectangle(302)).child(DTRectangle(303)))
      .child(DTGroup(210).child(DTRectangle(310)).child(DTRectangle(311))));

  NSError *error = nil;
  auto compAndValues = c.buildCompositionAndValues(self.patchLibrary, YES, &error);
  XCTAssertNil(error, @"error %@", error.description);
  auto h = compAndValues.composition.root;

  NSSet
    *deleted; // We can't use [NSSet setWithObjects:....] inside XCTAssertEqual so we always do it on a separate line
  deleted = [NSSet setWithObjects:@301, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 302,
                 @"Expected to select next sibling down (302)");

  deleted = [NSSet setWithObjects:@303, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 302,
                 @"Expected to select the sibling up (because no siblings down) (302)");

  deleted = [NSSet setWithObjects:@300, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 301,
                 @"Expected to select the sibling down (301)");

  deleted = [NSSet setWithObjects:@300, @301, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 302,
                 @"Expected to select the sibling down (302)");

  deleted = [NSSet setWithObjects:@300, @302, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 303,
                 @"Expected to select the sibling down below 302 (303)");

  deleted = [NSSet setWithObjects:@301, @303, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 302,
                 @"Expected to select the sibling above 303, because none below 303 (302)");

  deleted = [NSSet setWithObjects:@300, @301, @302, @303, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 200,
                 @"Expected to select the parent (200)");

  deleted = [NSSet setWithObjects:@200, @301, @302, nil]; // Parent is deleted, so children being deleted is irrelevant
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 210,
                 @"Expected to select the sibling of 200 (210)");

  deleted = [NSSet setWithObjects:@200, @210, nil]; // Parent is deleted, so children being deleted is irrelevant
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 100,
                 @"Expected to select the parent of 200 and 210 (100)");

  deleted = [NSSet setWithObjects:@311, @302, nil]; // Spanning multiple trees. Based on bottom-most layer 311
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 310,
                 @"Expected to select only sibling of 311 (310)");

  deleted = [NSSet setWithObjects:@310, @311, @302, nil]; // Spanning multiple trees. Based on bottom-most layer 311
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 210,
                 @"Expected to select parent of 310 and 311 (210)");

  deleted = [NSSet setWithObjects:@100, nil]; // Delete everything!
  XCTAssertNil([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted],
               @"Expected to select nothing after deleting everything.");
}

- (void)testSelectAfterDeleting_masksKnownOddCases
{
  // In the layer list, this would show the mask like this
  // 200
  // 301
  // V 302     -- masked by 304
  // V 303     -- masked by 304
  // M 304     -- this is a mask
  // 305

  DTComposition c =
    DTComposition(1).child(DTScreen(100).child(DTGroup(200)
                                                 .child(DTRectangle(301))
                                                 .child(DTRectangle(304).mask(DTRectangle(302)).mask(DTRectangle(303)))
                                                 .child(DTRectangle(305))));

  NSError *error = nil;
  auto compAndValues = c.buildCompositionAndValues(self.patchLibrary, YES, &error);
  XCTAssertNil(error, @"error %@", error.description);
  auto h = compAndValues.composition.root;

  NSSet
    *deleted; // We can't use [NSSet setWithObjects:....] inside XCTAssertEqual so we always do it on a separate line
  deleted = [NSSet setWithObjects:@302, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 303,
                 @"Expected to select next sibling down (302)");

  deleted = [NSSet setWithObjects:@302, @303, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 304,
                 @"Deleted both masked, expected to select next down / mask (304)");

  deleted = [NSSet setWithObjects:@304, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 305,
                 @"Deleted the mask, expected to select next sibling down (305)");

  /******* Known weird cases *********/
  // These cases are wrong, but documented by this test. You can fix them and then update this test if you'd like

  deleted = [NSSet setWithObjects:@303, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 302,
                 @"Expected to select other masked sibling (302, but even better would have been 304)");

  deleted = [NSSet setWithObjects:@301, nil];
  XCTAssertEqual([h.layerHierarchy findNewSelectionAfterDeletingLayers:deleted].identifier,
                 304,
                 @"Expected to select sibling (304, but even better would have been the visual sibling 302)");
}

#pragma mark - -[DELayerHierarchy layerHierarchyByKeepingLayersPassingTest:]

- (void)testLayerHierarchyFilter
{
  DEPatchContainer *before =
    DTComposition(1)
      .child(DTGroup(100)
               .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)).child(DTRectangle(10013)))
               .child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DEPatchContainer *expected =
    DTComposition(1)
      .child(
        DTGroup(100).child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012))).child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DELayerHierarchy *result = [before.layerHierarchy layerHierarchyByKeepingLayersPassingTest:^BOOL(DELayer *l) {
    return (l.identifier != 10013);
  }];

  DEAssertEqualLayerHierarchies(result, expected.layerHierarchy);
}

- (void)testLayerHierarchyFilterAllTrue
{
  DEPatchContainer *before =
    DTComposition(1)
      .child(DTGroup(100)
               .child(DTGroup(1001).child(DTRectangle(10011)).child(DTRectangle(10012)).child(DTRectangle(10013)))
               .child(DTRectangle(1002)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  DELayerHierarchy *result = [before.layerHierarchy layerHierarchyByKeepingLayersPassingTest:^BOOL(DELayer *l) {
    return YES;
  }];
  DEAssertEqualLayerHierarchies(result, before.layerHierarchy);
}

#pragma mark - -[DELayerHierarchy enumerateChildren:]

- (void)test_enumerateChildrenOfComplexHierarchy
{
  DEPatchContainer *before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTRectangle(6000).mask(
                 DTGroup(2000)
                   .mask(DTRectangle(33)) // it does not visit masks of masks as they are not supported
                   .child(DTRectangle(3000)) // it does visit children of masks and their masks tho...
                   .child(DTRectangle(5000).mask(DTRectangle(4000)))))
               .child(DTRectangle(7000)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  __block NSMutableArray<NSNumber *> *children = [NSMutableArray array];
  __block NSMutableArray<NSNumber *> *parents = [NSMutableArray array];
  __block NSMutableArray<id> *maskedBys = [NSMutableArray array];
  __block NSMutableArray<NSNumber *> *levels = [NSMutableArray array];

  [before.layerHierarchy enumerateChildren:^(DELayer *_Nonnull child,
                                             DELayer *_Nonnull parent,
                                             DELayer *_Nullable maskedBy,
                                             NSUInteger level,
                                             BOOL *_Nonnull stop) {
    [children addObject:@(child.identifier)];
    [parents addObject:@(parent.identifier)];
    [maskedBys addObject:maskedBy.identifier ? @(maskedBy.identifier) : [NSNull null]];
    [levels addObject:@(level)];
  }];

  NSArray<NSNumber *> *expectedChildren = @[ @1000, @2000, @3000, @4000, @5000, @6000, @7000 ];
  XCTAssertEqualObjects(expectedChildren, children);

  NSArray<id> *expectedParents = @[ @1, @1000, @2000, @2000, @2000, @1000, @1000 ];
  XCTAssertEqualObjects(expectedParents, parents);

  NSArray<id> *expectedMaskedBys =
    @[ [NSNull null], @6000, [NSNull null], @5000, [NSNull null], [NSNull null], [NSNull null] ];
  XCTAssertEqualObjects(expectedMaskedBys, maskedBys);

  NSArray<NSNumber *> *expectedLevels = @[ @0, @1, @2, @2, @2, @1, @1 ];
  XCTAssertEqualObjects(expectedLevels, levels);
}

#pragma mark - layerIdsInOrder

- (void)test_layerIdsInOrder
{
  auto *const layerHierarchy = DTComposition()
                                 .child(DTGroup(1000)
                                          .child(DTGroup(1001)
                                                   .mask(DTRectangle(3001))
                                                   .mask(DTRectangle(3002))
                                                   .mask(DTRectangle(3003))
                                                   .child(DTRectangle(2001))
                                                   .child(DTRectangle(2002))
                                                   .child(DTRectangle(2003)))
                                          .child(DTRectangle(1002))
                                          .child(DTRectangle(1003)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root.layerHierarchy;

  // Down hierarchy
  auto *input = @[ @1000, @1001, @1002, @1003 ]; // In order
  auto *output = @[ @1000, @1001, @1002, @1003 ];
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @1003, @1002, @1001, @1000 ]; // Reverse order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @1001, @1003, @1000, @1002 ]; // Scrambled order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);

  // Children
  input = @[ @2001, @2002, @2003 ]; // In order
  output = @[ @2001, @2002, @2003 ];
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @2003, @2002, @2001 ]; // Reverse order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @2001, @2003, @2002 ]; // Scrambled order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);

  // Masks
  input = @[ @3001, @3002, @3003 ]; // In order
  output = @[ @3001, @3002, @3003 ];
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @3003, @3002, @3001 ]; // Reverse order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @3001, @3003, @3002 ]; // Scrambled order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);

  // Layer, mask (above), and sublayer (below)
  input = @[ @3001, @1001, @2001 ]; // In order
  output = @[ @3001, @1001, @2001 ];
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @2001, @1001, @3001 ]; // Reverse order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
  input = @[ @1001, @2001, @3001 ]; // Scrambled order
  XCTAssertEqualObjects([layerHierarchy layerIDsInOrder:input], output);
}

@end
