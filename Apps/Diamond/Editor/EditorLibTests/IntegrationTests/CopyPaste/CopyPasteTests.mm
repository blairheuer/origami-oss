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

#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEPasteInfo.h>
#import <EditorLib/DEPastePatchInfo.h>
#import <EditorLib/DEPatchPasteboard+Utils.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

@interface CopyPasteTests : XCTestCase
@end

@implementation CopyPasteTests

- (void)testCopyPastePatchesAndMaintainExternalConnection
{
  /*
   Here's the setup for this test, and the patches selected to be copied are only [B, C and D]

   +----+     +----+   +----+
   |  A |--+->|  B |-->|  D |
   +----+  |  +----+   +----+
           |  +----+
           +->|  C |
              +----+

   When pasted, we should preserve the connection from A to B' and C'

   +----+     +----+   +----+
   |  A |--+->|  B |-->|  D |
   +----+  |  +----+   +----+
           |  +----+
           +->|  C |
           |  +----+
           |
           |  +----+   +----+
           +-->  B'|-->|  D'|
           |  +----+   +----+
           |  +----+
           +-->  C'|
              +----+
   */

  const DEIdentifier patchA = DEIdentifierCreate();
  const DEIdentifier patchB = DEIdentifierCreate();
  const DEIdentifier patchC = DEIdentifierCreate();
  const DEIdentifier patchD = DEIdentifierCreate();

  DTComposition c = DTComposition()
                      .child(DTSplitter(Type::FLOAT, "A", patchA))
                      .child(DTSplitter(Type::FLOAT, "B", patchB))
                      .child(DTSplitter(Type::FLOAT, "C", patchC))
                      .child(DTSplitter(Type::FLOAT, "D", patchD))
                      .connect({.from = {.patch = patchA, .tag = DESplitterPortTagResult},
                                .to = {.patch = patchB, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = patchA, .tag = DESplitterPortTagResult},
                                .to = {.patch = patchC, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = patchB, .tag = DESplitterPortTagResult},
                                .to = {.patch = patchD, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Copy patches B, C and D

  [testEditor.editor setFocus:[DEEditorFocus graphPatches:@[ @(patchB), @(patchC), @(patchD) ]]];

  DEPastePatchInfo *copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:testEditor.editor.focus
                     resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];
  DEPastePatchInfo *pastePatchInfo = pasteInfo.patch;

  // Confirm it can be pasted
  XCTAssertTrue([testEditor.editor canBePasted:pastePatchInfo]);

  BOOL pasted = [testEditor.editor paste:pastePatchInfo
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  DEPatchGraph *rootGraph = testEditor.modelController.composition.root.patchGraph;

  XCTAssertNotNil(rootGraph);
  XCTAssertTrue(7 == rootGraph.patches.count, @"After paste there should be 7 patches in the root");
  XCTAssertTrue(6 == rootGraph.connections.count, @"After paste there should be 6 connections in the root");

  DEPatchInstance *copyOfPatchB;
  DEPatchInstance *copyOfPatchC;
  DEPatchInstance *copyOfPatchD;

  // From the new inserted patches, we need to figure out (based on the name) which one is the copy of each patch.
  for (NSNumber *n in testEditor.editor.focus.selectedPatches) {
    DEPatchInstance *tmpInstance = [rootGraph findPatchWithIdentifier:n.deIdentifierValue];
    if ([tmpInstance.name isEqualToString:@"B"]) {
      copyOfPatchB = tmpInstance;
    } else if ([tmpInstance.name isEqualToString:@"C"]) {
      copyOfPatchC = tmpInstance;
    } else if ([tmpInstance.name isEqualToString:@"D"]) {
      copyOfPatchD = tmpInstance;
    }
  }

  // Check all three patches exist.
  XCTAssertNotNil(copyOfPatchB, @"Missing Patch B");
  XCTAssertNotNil(copyOfPatchC, @"Missing Patch C");
  XCTAssertNotNil(copyOfPatchD, @"Missing Patch D");

  // Check the new patches have actually a different identifier.
  XCTAssertNotEqual(copyOfPatchB.identifier, patchB);
  XCTAssertNotEqual(copyOfPatchC.identifier, patchC);
  XCTAssertNotEqual(copyOfPatchD.identifier, patchD);

  // There should be four connections from patchA, and two of them should be to B' and C'
  {
    DEConnectionModel *conn = [rootGraph findConnectionToInputPort:copyOfPatchB.firstInputPortID];
    XCTAssertTrue(conn.fromPatch == patchA);
  }

  {
    DEConnectionModel *conn = [rootGraph findConnectionToInputPort:copyOfPatchC.firstInputPortID];
    XCTAssertTrue(conn.fromPatch == patchA);
  }

  [pb releaseGlobally];
}

- (void)testCopyPastePatchesThatDontKeepExternalConnection
{
  /*
   Here's the setup for this test, and the patches selected to be copied are only [B, C and D]

   +----+     +----+   +----+
   |  A |--+->|  B |-->|  D |
   +----+  |  +----+   +----+
           |  +----+
           +->|  C |
              +----+

   When pasted in a context where A is missing we shouldn't preserve the connection from A.

   +----+   +----+
   |  B'|-->|  D'|
   +----+   +----+
   +----+
   |  C'|
   +----+

   */

  const DEIdentifier patchA = DEIdentifierCreate();
  const DEIdentifier patchB = DEIdentifierCreate();
  const DEIdentifier patchC = DEIdentifierCreate();
  const DEIdentifier patchD = DEIdentifierCreate();

  DTComposition c = DTComposition()
                      .mainComponent(DTMainComponent("testComponent"))
                      .child(DTSplitter(Type::FLOAT, "A", patchA).input(Value(5.)))
                      .child(DTSplitter(Type::FLOAT, "B", patchB))
                      .child(DTSplitter(Type::FLOAT, "C", patchC))
                      .child(DTSplitter(Type::FLOAT, "D", patchD))
                      .connect({.from = {.patch = patchA, .tag = DESplitterPortTagResult},
                                .to = {.patch = patchB, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = patchA, .tag = DESplitterPortTagResult},
                                .to = {.patch = patchC, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = patchB, .tag = DESplitterPortTagResult},
                                .to = {.patch = patchD, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Copy patches B, C and D

  [testEditor.editor setFocus:[DEEditorFocus graphPatches:@[ @(patchB), @(patchC), @(patchD) ]]];

  DEPastePatchInfo *copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  DEComponent *testComponent = [testEditor.modelController.composition componentByTestName:@"testComponent"];
  XCTAssertNotNil(testComponent);

  // Enter testComponent, in this context there's no patchA so the conections should not be preserved after paste.
  [testEditor.editor selectAndEnterContainer:testComponent
                                   withFocus:testEditor.editor.focus
                            selectedRenderer:testEditor.editor.selectedRenderer];

  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:testEditor.editor.focus
                     resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];
  DEPastePatchInfo *pastePatchInfo = pasteInfo.patch;

  // Confirm it can be pasted
  XCTAssertTrue([testEditor.editor canBePasted:pastePatchInfo]);

  BOOL pasted = [testEditor.editor paste:pastePatchInfo
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get an updated copy of the component after paste.
  testComponent = [testEditor.modelController.composition componentByTestName:@"testComponent"];
  XCTAssertNotNil(testComponent);

  DEPatchGraph *testGraph = testComponent.patchGraph;
  XCTAssertNotNil(testGraph);
  XCTAssertTrue(3 == testGraph.patches.count, @"After paste there should be 3 patches in the component");
  XCTAssertTrue(1 == testGraph.connections.count, @"After paste there should be only 1 connection in the component");

  DEPatchInstance *copyOfPatchB;
  DEPatchInstance *copyOfPatchC;
  DEPatchInstance *copyOfPatchD;

  // From the new inserted patches, we need to figure out (based on the name) which one is the copy of each patch.
  for (NSNumber *n in testEditor.editor.focus.selectedPatches) {
    DEPatchInstance *tmpInstance = [testGraph findPatchWithIdentifier:n.deIdentifierValue];
    if ([tmpInstance.name isEqualToString:@"B"]) {
      copyOfPatchB = tmpInstance;
    } else if ([tmpInstance.name isEqualToString:@"C"]) {
      copyOfPatchC = tmpInstance;
    } else if ([tmpInstance.name isEqualToString:@"D"]) {
      copyOfPatchD = tmpInstance;
    }
  }

  // Check all three patches exist.
  XCTAssertNotNil(copyOfPatchB, @"Missing Patch B");
  XCTAssertNotNil(copyOfPatchC, @"Missing Patch C");
  XCTAssertNotNil(copyOfPatchD, @"Missing Patch D");

  // Check the new patches have actually a different identifier.
  XCTAssertNotEqual(copyOfPatchB.identifier, patchB);
  XCTAssertNotEqual(copyOfPatchC.identifier, patchC);
  XCTAssertNotEqual(copyOfPatchD.identifier, patchD);

  // Check the only connection is between B' and D'
  {
    DEConnectionModel *conn = testGraph.connections.firstObject;
    XCTAssertTrue(conn.fromPatch == copyOfPatchB.identifier);
    XCTAssertTrue(conn.toPatch == copyOfPatchD.identifier);
  }

  // The input value of C' should be 5, what once a dynamic value on its previous container.
  // must convert into a static value that should've been copied.
  {
    DEValue *staticCValue =
      [testEditor.modelController.portValuesManager readValueForPort:copyOfPatchC.inputs.firstObject
                                                             ofPatch:copyOfPatchC];
    XCTAssertEqualObjects(staticCValue, [DEValue valueWithFloat:5.]);
  }

  // On the root, we should still have three patches and one three connections
  DEPatchGraph *rootGraph = testEditor.modelController.composition.root.patchGraph;

  XCTAssertNotNil(rootGraph);
  XCTAssertTrue(4 == rootGraph.patches.count);
  XCTAssertTrue(3 == rootGraph.connections.count);

  [pb releaseGlobally];
}

- (void)testCopyingAGroupAddsAllItsChildrenToPasteboard
{
  const DEIdentifier mainGroup = DEIdentifierCreate();
  const DEIdentifier rect1 = DEIdentifierCreate();
  const DEIdentifier text1 = DEIdentifierCreate();
  const DEIdentifier subgroup = DEIdentifierCreate();
  const DEIdentifier rect2 = DEIdentifierCreate();
  const DEIdentifier rect3 = DEIdentifierCreate();
  const DEIdentifier text2 = DEIdentifierCreate();

  DTComposition c = DTComposition().child(
    DTGroup(mainGroup)
      .child(DTRectangle(rect1))
      .child(DTText(text1))
      .child(DTGroup(subgroup).child(DTText(text2)).child(DTRectangle(rect2)).child(DTRectangle(rect3))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchGraph *initialRootGraph = testEditor.modelController.composition.root.patchGraph;
  XCTAssertEqual(7, initialRootGraph.patches.count, @"The initial composition has 7 patches");

  // Selecting "mainGroup" to copy should copy all it's children (rect1, text1, subgroup [text2, rect2 and rect3])
  [testEditor.editor setFocus:[DEEditorFocus layerPatch:mainGroup]];

  DEPastePatchInfo *copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:testEditor.editor.focus
                     resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];
  DEPastePatchInfo *pastePatchInfo = pasteInfo.patch;

  // Confirm it can be pasted
  XCTAssertTrue([testEditor.editor canBePasted:pastePatchInfo]);

  // Select nothing so that we do not paste inside the group we copied.
  [testEditor.editor setFocus:[DEEditorFocus layers]];

  BOOL pasted = [testEditor.editor paste:pastePatchInfo
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  DEPatchGraph *finalRootGraph = testEditor.modelController.composition.root.patchGraph;
  XCTAssertEqual(14, finalRootGraph.patches.count, @"After the paste, the composition should have 14 patches");

  // The new composition should have the new group added as a sibling right next to the original mainGroup

  DTComposition d =
    DTComposition()
      .child(DTGroup(mainGroup)
               .child(DTRectangle(rect1))
               .child(DTText(text1))
               .child(DTGroup(subgroup).child(DTText(text2)).child(DTRectangle(rect2)).child(DTRectangle(rect3))))
      .child(DTGroup()
               .child(DTRectangle())
               .child(DTText())
               .child(DTGroup().child(DTText()).child(DTRectangle()).child(DTRectangle())));

  XCTAssertTrue(d.equalsComposition(testEditor.modelController.composition, testEditor.modelController.portValues));

  [pb releaseGlobally];
}

- (void)testCopyingAndPastingABinding
{
  const DEIdentifier group = DEIdentifierCreate();
  const DEIdentifier rectangle = DEIdentifierCreate();
  const DEIdentifier binding = DEIdentifierCreate();

  // We create a composition with a layer and a binding.

  DTComposition c = DTComposition()
                      .child(DTGroup(group))
                      .child(DTRectangle(rectangle))
                      .child(DTBinding({.patch = rectangle, .port = "Scale"}, binding).input(Value(1.0)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Selecting the binding patch to copy should copy without its layer, should produce an empty pasteboard.
  [testEditor.editor setFocus:[DEEditorFocus graphPatch:binding]];

  DEPastePatchInfo *copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:testEditor.editor.focus
                     resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];

  // Since the pasteboard is empty it should not be able to be pasted.
  XCTAssertFalse([testEditor.editor canBePasted:pasteInfo.patch]);

  // Now select the binding and another layer.
  [testEditor.editor setFocus:[DEEditorFocus layerPatches:@[ @(binding), @(group) ]]];

  copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  [copyInfo writeToPasteboard:pb];
  pasteInfo = [DEPasteInfo pasteInfoFromPasteboard:pb
                                         withFocus:testEditor.editor.focus
                               resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];

  // Pasteboard is now valid, because it has the group copied, but it shouldn't have the binding.
  XCTAssertTrue([testEditor.editor canBePasted:pasteInfo.patch]);

  BOOL pasted = [testEditor.editor paste:pasteInfo.patch
    isDuplicating:YES
    insertInsideIfPossible:NO // Do not insert duplication inside itself
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  DEPatchGraph *rootGraph = testEditor.modelController.composition.root.patchGraph;

  NSUInteger numBindings = [rootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
    return object.isLayerBinding;
  }];

  XCTAssertEqual(1, numBindings, @"There should be only one binding");

  // Now select the binding and its layer.
  [testEditor.editor setFocus:[DEEditorFocus layerPatches:@[ @(binding), @(rectangle) ]]];

  copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  [copyInfo writeToPasteboard:pb];
  pasteInfo = [DEPasteInfo pasteInfoFromPasteboard:pb
                                         withFocus:testEditor.editor.focus
                               resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];

  // Pasteboard should be valid and contain the rectangle and the binding.
  XCTAssertTrue([testEditor.editor canBePasted:pasteInfo.patch]);

  pasted = [testEditor.editor paste:pasteInfo.patch
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  rootGraph = testEditor.modelController.composition.root.patchGraph;

  numBindings = [rootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
    return object.isLayerBinding;
  }];

  XCTAssertEqual(2, numBindings, @"There should be only two bindings now");
  XCTAssertEqual(6, rootGraph.patches.count, @"There should be 6 total patches");

  [pb releaseGlobally];
}

- (void)testCopyingABindingWithHiddenVecPatch
{
  const DEIdentifier rectangle = DEIdentifierCreate();
  const DEIdentifier binding = DEIdentifierCreate();

  // We create a composition with a layer and a partial binding.
  DTComposition c =
    DTComposition()
      .child(DTRectangle(rectangle))
      .child(DTBinding({.patch = rectangle, .port = "Position", .componentIndex = 1}, binding).input(Value(1.0)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initially there should be three layers: layer, the binding, and the hiddenVecPatch
  DEPatchGraph *initialRootGraph = testEditor.modelController.composition.root.patchGraph;

  XCTAssertEqual(3, initialRootGraph.patches.count);
  XCTAssertEqual(2, initialRootGraph.connections.count);

  NSUInteger numBindings =
    [initialRootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
      return object.isLayerBinding;
    }];
  XCTAssertEqual(1, numBindings);

  NSUInteger numHiddenVecPatches =
    [initialRootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
      return object.isHiddenVecBindingPatch;
    }];
  XCTAssertEqual(1, numHiddenVecPatches);

  NSUInteger numLayers = [initialRootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
    return object.isLayer;
  }];
  XCTAssertEqual(1, numLayers);

  // Now select the binding and its layer.
  // It should also copy the hiddenVecPatch
  [testEditor.editor setFocus:[DEEditorFocus layerPatches:@[ @(binding), @(rectangle) ]]];

  DEPastePatchInfo *copyInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:testEditor.editor.focus
                     resourceDestination:testEditor.editor.modelController.resourceManager.cacheDirectoryURL];

  XCTAssertTrue([testEditor.editor canBePasted:pasteInfo.patch]);

  BOOL pasted = [testEditor.editor paste:pasteInfo.patch
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  // After paste it should have 6 patches. Everything should be double
  DEPatchGraph *finalRootGraph = testEditor.modelController.composition.root.patchGraph;

  XCTAssertEqual(6, finalRootGraph.patches.count);
  XCTAssertEqual(4, finalRootGraph.connections.count);

  numBindings = [finalRootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
    return object.isLayerBinding;
  }];
  XCTAssertEqual(2, numBindings);

  numHiddenVecPatches = [finalRootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
    return object.isHiddenVecBindingPatch;
  }];
  XCTAssertEqual(2, numHiddenVecPatches);

  numLayers = [finalRootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
    return object.isLayer;
  }];
  XCTAssertEqual(2, numLayers);

  [pb releaseGlobally];
}

@end

@interface OnlyNormalizedCopyPasteTests : XCTestCase

@end

@implementation OnlyNormalizedCopyPasteTests

- (void)testCopyingAComponentWithNoConflicts
{
  const DEIdentifier text1 = DEIdentifierCreate();
  const DEIdentifier rectangle = DEIdentifierCreate();
  const DEIdentifier testComponentInstance = DEIdentifierCreate();
  const DEIdentifier groupDoc2 = DEIdentifierCreate();

  auto dtTestComponent = DTBasicLayerComponent("testComponent")
                           .size(DTSize(150., 150.))
                           .sublayer(DTText(text1).text("Hello"))
                           .sublayer(DTRectangle(rectangle));

  DTComposition compOne =
    DTComposition()
      .mainComponent(dtTestComponent)
      .child(DTLayerComponentInstance("testComponent", testComponentInstance).position(DTAbsolute(20., 50.)));

  NSError *error = nil;

  // Load first document with a document component and an instance.
  DETestEditor *documentOne = [DETestEditor editorFromTestComposition:compOne test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Select and copy the instance.
  [documentOne.editor setFocus:[DEEditorFocus layerPatch:testComponentInstance]];

  DEPastePatchInfo *copyInfo = [documentOne.editor copy:documentOne.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  // Load a second document that also has the exact same main document component as the first composition
  DTComposition compTwo =
    DTComposition().mainComponent(dtTestComponent).child(DTGroup(groupDoc2).size(DTSize(300., 300.)));

  DETestEditor *documentTwo = [DETestEditor editorFromTestComposition:compTwo test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchGraph *rootGraph = documentTwo.modelController.composition.root.patchGraph;

  BOOL hasInstanceComponent = [rootGraph.patches any:^BOOL(DEPatchInstance *_Nonnull object) {
    return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
  }];

  XCTAssertFalse(hasInstanceComponent, @"There should not be any instance of testComponent in documentTwo");

  // Select the group
  [documentTwo.editor setFocus:[DEEditorFocus layerPatch:groupDoc2]];

  // Paste the instance from the first document.
  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:documentTwo.editor.focus
                     resourceDestination:documentTwo.editor.modelController.resourceManager.cacheDirectoryURL];

  XCTAssertTrue([documentTwo.editor canBePasted:pasteInfo.patch]);

  BOOL pasted = [documentTwo.editor paste:pasteInfo.patch
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  // There shouldn't be any conflict since both document components in both compositions are (not just prototypically) equal.
  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  // The updated graph now should have an instance of testComponent
  rootGraph = documentTwo.modelController.composition.root.patchGraph;
  DEPatchInstance *testComponentPatchInstance =
    [rootGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
    }];

  XCTAssertNotNil(testComponentPatchInstance);

  // step into the renderer before querying it.
  [documentTwo evaluateAndWaitEditorUpdate:self];

  DREditingLayerInfo *layerInfo = [documentTwo layerInfoForEditingForLayerPatch:testComponentPatchInstance.identifier
                                                                      loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{20., 50.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  [pb releaseGlobally];
}

- (void)testCopyingAComponentWithNoInstances
{
  const DEIdentifier text1 = DEIdentifierCreate();
  const DEIdentifier rectangle = DEIdentifierCreate();
  const DEIdentifier testComponentId = DEIdentifierCreate();
  const DEIdentifier testComponentInstance = DEIdentifierCreate();
  const DEIdentifier groupDoc2 = DEIdentifierCreate();

  DTComposition compOne =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("testComponent", testComponentId)
                       .size(DTSize(150., 150.))
                       .sublayer(DTText(text1).text("Hello"))
                       .sublayer(DTRectangle(rectangle)))
      .child(DTLayerComponentInstance("testComponent", testComponentInstance).position(DTAbsolute(20., 50.)));

  NSError *error = nil;

  // Load first document with a document component and an instance.
  DETestEditor *documentOne = [DETestEditor editorFromTestComposition:compOne test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Select and copy the main component
  [documentOne.editor setFocus:[DEEditorFocus layerPatch:testComponentId]];

  DEPastePatchInfo *copyInfo = [documentOne.editor copy:documentOne.editor.focus.selectedPatches];

  // Load a second document with no document components.
  DTComposition compTwo = DTComposition().child(DTGroup(groupDoc2).size(DTSize(300., 300.)));

  DETestEditor *documentTwo = [DETestEditor editorFromTestComposition:compTwo test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchGraph *rootGraph = documentTwo.modelController.composition.root.patchGraph;

  BOOL hasInstanceComponent = [rootGraph.patches any:^BOOL(DEPatchInstance *_Nonnull object) {
    return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
  }];

  XCTAssertFalse(hasInstanceComponent, @"There should not be any instance of testComponent in documentTwo");

  XCTAssertEqual(
    0, documentTwo.modelController.composition.documentComponents.count, @"There should be zero document components");

  // Select the group
  [documentTwo.editor setFocus:[DEEditorFocus layerPatch:groupDoc2]];

  XCTAssertTrue([documentTwo.editor canBePasted:copyInfo]);

  BOOL pasted = [documentTwo.editor paste:copyInfo
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  // There shouldn't be any conflicts
  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  // The updated graph now should still have no instances of testComponent
  rootGraph = documentTwo.modelController.composition.root.patchGraph;
  DEPatchInstance *testComponentPatchInstance =
    [rootGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
    }];

  XCTAssertNil(testComponentPatchInstance);

  // But the document component should be there.
  XCTAssertEqual(
    1, documentTwo.modelController.composition.documentComponents.count, @"There should be zero document components");

  DEComponent *mainTestComponent = documentTwo.modelController.composition.documentComponents.anyObject;
  XCTAssertTrue([mainTestComponent.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")]);
}

- (void)testCopyingLayersKeepsCorrectOrder
{
  // We will copy two groups, one with a child and one without and make sure that
  // they paste in the same order (since we can check the child count in the layer
  // hierachy easily to confirm ordering).

  const DEIdentifier groupWithChildID = DEIdentifierCreate();
  const DEIdentifier groupWithoutChildID = DEIdentifierCreate();

  DTComposition compOne =
    DTComposition().child(DTGroup(groupWithoutChildID)).child(DTGroup(groupWithChildID).child(DTRectangle()));

  NSError *error = nil;

  // Load first document with the groups to copy.
  DETestEditor *documentOne = [DETestEditor editorFromTestComposition:compOne test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Select and copy the two layers
  [documentOne.editor setFocus:[DEEditorFocus layerPatches:@[ @(groupWithChildID), @(groupWithoutChildID) ]]];
  DEPastePatchInfo *copyInfo = [documentOne.editor copy:documentOne.editor.focus.selectedPatches];

  // Confirm hierarchy in source document
  DELayer *lhOne = documentOne.modelController.composition.root.layerHierarchy.root;
  XCTAssertEqual(lhOne.sublayers.count, 2, @"Both group layers not found in source document.");
  // Note that the layers are stored in reverse order from how they look in the hierarchy above!
  XCTAssertEqual(
    lhOne.sublayers[0].sublayers.count, 1, @"First group layer should be the one with a child in source document.");
  XCTAssertEqual(
    lhOne.sublayers[1].sublayers.count, 0, @"Second group layer should be the empty one in source document.");

  // Load a second empty document to paste into.
  DTComposition compTwo = DTComposition();
  DETestEditor *documentTwo = [DETestEditor editorFromTestComposition:compTwo test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Select layer list and paste
  [documentTwo.editor setFocus:[DEEditorFocus layers]];
  XCTAssertTrue([documentTwo.editor canBePasted:copyInfo]);
  BOOL pasted = [documentTwo.editor paste:copyInfo
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];
  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  // Confirm hierarchy in destination document
  DELayer *lhTwo = documentTwo.modelController.composition.root.layerHierarchy.root;
  XCTAssertEqual(lhTwo.sublayers.count, 2, @"Both group layers not found in destination document.");
  // Note that the layers are stored in reverse order from how they look in the hierarchy above!
  XCTAssertEqual(lhTwo.sublayers[0].sublayers.count,
                 1,
                 @"First group layer should be the one with a child in destination document.");
  XCTAssertEqual(
    lhTwo.sublayers[1].sublayers.count, 0, @"Second group layer should be the empty one in destination document.");
}

- (void)testCopyingNestedComponentsDependencies
{
  const DEIdentifier c1Instance = DEIdentifierCreate();

  DTComposition c =
    DTComposition(751215)
      .mainComponent(
        DTBasicLayerComponent("C3", 160900, 643358).sublayer(DTRectangle(571182).size(DTSize(84.00, 84.00))))
      .mainComponent(DTBasicLayerComponent("C2", 787517, 523826)
                       .sublayer(DTRectangle(751265).position(DTAbsolute(49.00, 66.00)).size(DTSize(69.00, 52.00)))
                       .sublayer(DTLayerComponentInstance("C3", 214246)))
      .mainComponent(DTBasicLayerComponent("C1", 902951, 924446)
                       .sublayer(DTGroup(852126).position(DTAbsolute(40.00, 15.00)).size(DTSize(178.00, 16.00)))
                       .sublayer(DTLayerComponentInstance("C2", 167396)))
      .child(DTScreen(868573).child(DTLayerComponentInstance("C1", c1Instance).position(DTAbsolute(62.00, 151.00))));

  NSError *error = nil;

  DETestEditor *document = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Select and copy C1 instance
  [document.editor setFocus:[DEEditorFocus layerPatch:c1Instance]];

  DEPastePatchInfo *copyInfo = [document.editor copy:document.editor.focus.selectedPatches];

  DEPatchPasteboard *patchPasteboard = copyInfo.patchPasteboard;

  XCTAssertNotNil([patchPasteboard.documentComponents objectForKey:DEDocumentComponentPrototypeWithName(@"C1")],
                  @"Missing C1 in the dependencies");
  XCTAssertNotNil([patchPasteboard.documentComponents objectForKey:DEDocumentComponentPrototypeWithName(@"C2")],
                  @"Missing C2 in the dependencies");
  XCTAssertNotNil([patchPasteboard.documentComponents objectForKey:DEDocumentComponentPrototypeWithName(@"C3")],
                  @"Missing C3 in the dependencies");
}

- (void)testDuplicatingAComponentNoConflicts
{
  id preferences = OCMClassMock([DEPreferences class]);
  OCMStub([preferences promptOnComponentConflict]).andReturn(NO);

  const DEIdentifier mainComponentID = DEIdentifierCreate();
  const DEIdentifier mainMathPatchID = DEIdentifierCreate();
  const DEIdentifier instanceComponentID = DEIdentifierCreate();

  DTComposition c = DTComposition()
                      .mainComponent(DTMainComponent("Plus One", mainComponentID)
                                       .child(DTBuiltinPatch(Type::FLOAT, "+", "builtin.math.add", mainMathPatchID)))
                      .child(DTPatchComponentInstance("Plus One", instanceComponentID));

  NSError *error = nil;

  // Load first document with a document component and an instance.
  DETestEditor *document = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  XCTAssertEqual(1, document.modelController.composition.root.patchGraph.patches.count, @"There has to be 1 instance");
  XCTAssertEqual(
    1, document.modelController.composition.documentComponents.count, @"There has to be 1 document component");

  // Select and copy the instance.
  [document.editor setFocus:[DEEditorFocus graphPatches:@[ @(instanceComponentID) ]]];

  DEPastePatchInfo *copyInfo = [document.editor copy:document.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  // Paste the instance from the first document.
  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:document.editor.focus
                     resourceDestination:document.editor.modelController.resourceManager.cacheDirectoryURL];
  XCTAssertTrue([document.editor canBePasted:pasteInfo.patch]);

  BOOL pasted = [document.editor paste:pasteInfo.patch
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  XCTAssertEqual(2, document.modelController.composition.root.patchGraph.patches.count, @"There has to be 2 instances");
  XCTAssertEqual(
    1, document.modelController.composition.documentComponents.count, @"There has to be only 1 document component");

  [pb releaseGlobally];
}

#pragma mark - Ephemeral Patches

- (void)testCopyPasteEphemeralPatches
{
  const DEIdentifier groupID = DEIdentifierCreate();
  const DEIdentifier ephemeralID = DEIdentifierCreate();

  DTComposition c =
    DTComposition().child(DTGroup(groupID)
                            .size(DTSize(265., 272.))
                            .child(DTRectangle().position(DTRelative(0., 0.00)).size(DTSize(100., 100.)))
                            .child(DTGenericLayer(DEPatchPrototypePlaceholderLayer, ephemeralID)));
  NSError *error = nil;
  DETestEditor *documentOne = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto origComp = documentOne.editor.modelController.composition;
  XCTAssertEqual(
    3, origComp.root.patchGraph.patches.count, @"There has to be 3 instances including the ephemeral patch");

  auto ephemeralPatch = [origComp.root findPatchWithIdentifier:ephemeralID];
  XCTAssertNotNil(ephemeralPatch);

  XCTAssertTrue([ephemeralPatch isPatchEphemeral], @"This patch should be marked as ephemeral");

  // Select and copy the main group.
  [documentOne.editor setFocus:[DEEditorFocus layerPatch:groupID]];

  // Copy it.
  DEPastePatchInfo *copyInfo = [documentOne.editor copy:documentOne.editor.focus.selectedPatches];

  auto pb = [NSPasteboard pasteboardWithUniqueName];
  [copyInfo writeToPasteboard:pb];

  DTComposition compTwo = DTComposition();
  DETestEditor *documentTwo = [DETestEditor editorFromTestComposition:compTwo test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  XCTAssertEqual(0,
                 documentTwo.editor.modelController.composition.root.patchGraph.patches.count,
                 @"There should be no patches in this document");

  [documentTwo.editor setFocus:[DEEditorFocus layers]];

  // Paste the instance from the first document.
  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:documentTwo.editor.focus
                     resourceDestination:documentTwo.editor.modelController.resourceManager.cacheDirectoryURL];

  XCTAssertTrue([documentTwo.editor canBePasted:pasteInfo.patch]);

  BOOL pasted = [documentTwo.editor paste:pasteInfo.patch
    isDuplicating:NO
    insertInsideIfPossible:YES
    patchEditorDataApplicator:^DEPatchGraph *_Nonnull(DEPatchGraph *_Nonnull p) {
      return p;
    }
    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                         NSArray<DEPatchInstance *> *_Nonnull) {
      return im;
    }
    error:&error];

  XCTAssertTrue(pasted, @"Error pasting patches %@", error);

  auto copiedComp = documentTwo.editor.modelController.composition;

  XCTAssertEqual(
    2, copiedComp.root.patchGraph.patches.count, @"There has to be 2 instances, because ephemeral patch is excluded");

  const auto ephemeralPatches =
    [copiedComp.root.patchGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
      return object.isPatchEphemeral;
    }];

  XCTAssertEqual(0, ephemeralPatches);

  [pb releaseGlobally];
}

- (void)test_copyingAMaskedLayer_doesNotDuplicateIt
{
  DTComposition c = DTComposition(1000).child(DTGroup(101).child(DTRectangle(1).mask(DTRectangle(2))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPastePatchInfo *copyInfo = [testEditor.editor copy:@[ @1, @2 ]];

  NSSet<NSNumber *> *result =
    [copyInfo.patchPasteboard.graph.patches mapToSet:^id _Nullable(DEPatchInstance *_Nonnull instance) {
      return @(instance.identifier);
    }];

  NSMutableArray<NSNumber *> *allIdsInHierarchy = [NSMutableArray array];

  [copyInfo.patchPasteboard.hierarchy enumerateChildren:^(DELayer *_Nonnull child,
                                                          DELayer *_Nonnull parent,
                                                          DELayer *_Nullable maskedBy,
                                                          NSUInteger level,
                                                          BOOL *_Nonnull stop) {
    [allIdsInHierarchy addObject:@(child.identifier)];
  }];

  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@1, @2, nil];
  XCTAssertEqual(expected.count, allIdsInHierarchy.count);
  XCTAssertEqualObjects(expected, [NSSet setWithArray:allIdsInHierarchy]);
  XCTAssertEqualObjects(expected, result);
}

@end
