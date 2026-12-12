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

#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+Unlinking.h>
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

const DEIdentifier componentID = DEIdentifierCreate();

@interface CopyPasteConflictTests : XCTestCase
@end

@implementation CopyPasteConflictTests

- (void)testCopyingAComponentWithConflicts
{
  // The flow of this test is the following:
  //
  // Create two compositions with different versions of the same document component.
  // Copy-Paste one instance from one composition to another
  // conflicts arise and we resolve it by using the version of the existing composition
  //
  // Paste again, and conflicts should arise again, since versions are still different.
  // Resolve the conflict by taking the incoming component as the SOT
  // Now all instances should be the same as the ones in the first composition, no more conflicts.
  //
  // However this test keeps a version of the initial component of the second composition
  // Pasting that instance will arise conflicts again
  // Finally we resolve the conflict by unlinking, which creates two versions of the document component.

  id preferences = OCMClassMock([DEPreferences class]);
  OCMStub([preferences promptOnComponentConflict]).andReturn(YES);

  const DEIdentifier text1 = DEIdentifierCreate();
  const DEIdentifier rectangle = DEIdentifierCreate();
  const DEIdentifier testComponentInstance = DEIdentifierCreate();
  const DEIdentifier secondInstance = DEIdentifierCreate();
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

  // Create a second document, with a slightly modified version of the testComponent
  // one that is a bit smaller.
  dtTestComponent = dtTestComponent.size(DTSize(100., 100.));

  DTComposition compTwo =
    DTComposition()
      .mainComponent(dtTestComponent)
      .child(DTGroup(groupDoc2)
               .child(DTLayerComponentInstance("testComponent", secondInstance).position(DTAbsolute(0., 100.)))
               .size(DTSize(300., 300.)));

  DETestEditor *documentTwo = [DETestEditor editorFromTestComposition:compTwo test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchGraph *rootGraph = documentTwo.modelController.composition.root.patchGraph;

  NSUInteger componentInstances =
    [rootGraph.patches de_countObjectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
    }];

  XCTAssertTrue(componentInstances == 1, @"There should one instance of testComponent in documentTwo");

  // We keep a copy of this second instance that is 100x100 pixels.
  DEPastePatchInfo *secondPasteInfo = [documentTwo.editor copy:@[ @(secondInstance) ]];

  // Select the group
  [documentTwo.editor setFocus:[DEEditorFocus layerPatch:groupDoc2]];

  // Paste the instance from the first document.
  DEPasteInfo *pasteInfo =
    [DEPasteInfo pasteInfoFromPasteboard:pb
                               withFocus:documentTwo.editor.focus
                     resourceDestination:documentTwo.editor.modelController.resourceManager.cacheDirectoryURL];

  XCTAssertTrue([documentTwo.editor canBePasted:pasteInfo.patch]);

  // There are conflicts we resolve it by discard the incoming, and use the one we already have in documentTwo.
  [documentTwo recoverNextErrorBySelectingOption:AcceptExistingComponent];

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

  // The updated graph now should have two instances of testComponent
  rootGraph = documentTwo.modelController.composition.root.patchGraph;
  NSArray<DEPatchInstance *> *testComponentInstances =
    [rootGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
    }];

  XCTAssertEqual(2, testComponentInstances.count, @"There should be two instances of testComponent");

  // step into the renderer before querying it.
  [documentTwo evaluateAndWaitEditorUpdate:self];

  // Both instances have to be 100, 100 in size.
  for (DEPatchInstance *testInstance in testComponentInstances) {
    DREditingLayerInfo *layerInfo = [documentTwo layerInfoForEditingForLayerPatch:testInstance.identifier loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({100., 100.}, layerInfo.boundingRectInRoot.size));
  }

  // Now let's try to paste again, there still should be conflicts
  // This time we resolve it by discard the existing one and update to incoming.
  [documentTwo recoverNextErrorBySelectingOption:AcceptIncomingComponent];

  pasted = [documentTwo.editor paste:pasteInfo.patch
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

  // The updated graph now should have three instances of testComponent
  rootGraph = documentTwo.modelController.composition.root.patchGraph;
  testComponentInstances = [rootGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
    return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
  }];

  XCTAssertEqual(3, testComponentInstances.count, @"There should be two instances of testComponent");

  [documentTwo evaluateAndWaitEditorUpdate:self];

  // Now the three instances have to be 150, 150 in size.
  for (DEPatchInstance *testInstance in testComponentInstances) {
    DREditingLayerInfo *layerInfo = [documentTwo layerInfoForEditingForLayerPatch:testInstance.identifier loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({150., 150.}, layerInfo.boundingRectInRoot.size));
  }

  // Now use the second paste info to generate another conflict.
  // Resolve the conflict by Unlinking
  [documentTwo recoverNextErrorBySelectingOption:CreateNewComponent];

  pasted = [documentTwo.editor paste:secondPasteInfo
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

  [documentTwo evaluateAndWaitEditorUpdate:self];

  // The updated graph should still have three instances of testComponent
  rootGraph = documentTwo.modelController.composition.root.patchGraph;
  testComponentInstances = [rootGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
    return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")];
  }];

  DEPatchInstance *newPatchInstance = [rootGraph findPatchWithIdentifier:documentTwo.editor.focus.selectedPatch];
  XCTAssertFalse([newPatchInstance.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"testComponent")],
                 @"Newly pasted patch has been unlinked, so it should have a different prototype");

  // The tree instances of testComponent should remain at 150, 150 in size.
  for (DEPatchInstance *testInstance in testComponentInstances) {
    DREditingLayerInfo *layerInfo = [documentTwo layerInfoForEditingForLayerPatch:testInstance.identifier loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({150., 150.}, layerInfo.boundingRectInRoot.size));
  }

  // But the new unlinked instance should be 100, 100
  {
    DREditingLayerInfo *layerInfo = [documentTwo layerInfoForEditingForLayerPatch:newPatchInstance.identifier
                                                                        loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({100., 100.}, layerInfo.boundingRectInRoot.size));
  }

  // cleanup
  [pb releaseGlobally];
}

#pragma mark MakerFile tests
- (void)testCopyingToSystemMakerAndCreateNewComponent
{
  // The flow of this test is the following:
  //
  // Create two compositiont:
  // 1. The system-maker file that has a published component1 and parent comp
  // 2. A working file that has instances of the system's Component1
  //
  // In the working document, we unlink the system component, make a change
  // Then copy and paste the unlinked component back to the system-maker file
  // Check we get conflicts, and resolve by creating a new component

  id preferences = OCMClassMock([DEPreferences class]);
  OCMStub([preferences promptOnComponentConflict]).andReturn(YES);
  OCMStub([preferences enableConflictForSystemComponents]).andReturn(YES);

  NSError *error = nil;

  auto component1 = DTBasicLayerComponent("Component1");

  DETestEditor *document1 = [self _testEditorForSystemMakerDocumentWithMainComponent:component1 error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  [document1 evaluateAndWaitEditorUpdate:self];

  DEPatchInstance *parentCompInstance = [document1.modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Parent Comp")];
    }];

  NSArray<DEPatchInstance *> *componentInstances =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];

  // Check component counts
  {
    XCTAssertEqual(2,
                   document1.modelController.composition.documentComponents.count,
                   @"There should be two mains still, Component1 and Parent Comp");
    XCTAssertNotNil(parentCompInstance, @"Should be 1 instance of Parent Comp");
    XCTAssertEqual(1, componentInstances.count, @"Should be 1 instance of Component1");

    // Confirm the "Component 1" instances have original 100x100 size
    for (DEPatchInstance *instance in componentInstances) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
    }

    // Confirm the "Parent Comp" instances have original 100x100 size due to Auto layout
    DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:parentCompInstance.identifier
                                                                      loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
  }

  // Document 2 needs components from this system
  DETestEditor *document2 = [self _testEditorWithMainComponent:component1 error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Unlink component in document 2
  DEEditor *editor2 = document2.editor;
  DEModelController *modelController2 = document2.modelController;
  [editor2 unlinkPatch:componentID withPatchName:@"Component1"];
  [document2 evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(1, modelController2.composition.documentComponents.count, @"Only one component should be unlinked.");

  // Copy unlinked component to paste
  DEPatchInstance *unlinkedComponent = [modelController2.composition.root.patchGraph.patches firstObject];
  DEPastePatchInfo *pasteInfo = [document2.editor copy:@[ @(unlinkedComponent.identifier) ]];

  [document1.editor setFocus:[DEEditorFocus layers]];

  // Paste unlinked component into systemMaker file. If there are conflicts we resolve, resolve by creating a new component.
  [document1 recoverNextErrorBySelectingOption:CreateNewComponent];
  BOOL pasted = [document1.editor paste:pasteInfo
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

  [document1 evaluateAndWaitEditorUpdate:self];

  componentInstances =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];

  NSArray<DEPatchInstance *> *newCreatedComponent =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return ![object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Parent Comp")] &&
        ![object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];

  {
    // Check counts
    XCTAssertEqual(3,
                   document1.modelController.composition.documentComponents.count,
                   @"There should be 3 mains now, Component1, Parent Comp, and another Component1");
    XCTAssertEqual(1, componentInstances.count, @"There should be 1 instances of Component 1 after paste");
    XCTAssertEqual(1, newCreatedComponent.count, @"There should be 1 instance of the newly created component");

    // Confirm the new component instances has new size
    for (DEPatchInstance *instance in newCreatedComponent) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({100., 100.}, layerInfo.boundingRectInRoot.size));
    }

    // Confirm the "Component 1" instances have original size
    for (DEPatchInstance *instance in componentInstances) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
    }

    // Confirm the "Parent Comp" instances have original size
    DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:parentCompInstance.identifier
                                                                      loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
  }
}

- (void)testCopyingToSystemMakerAndAcceptCurrentComponent
{
  // The flow of this test is the following:
  //
  // Create two compositiont:
  // 1. The system-maker file that has a published component1 and parent comp
  // 2. A working file that has instances of the system's Component1
  //
  // In the working document, we unlink the system component, make a change
  // Then copy and paste the unlinked component back to the system-maker file
  // Check we get conflicts, and resolve using the current document's changes.
  // Check that the component instances are unchanged.

  id preferences = OCMClassMock([DEPreferences class]);
  OCMStub([preferences promptOnComponentConflict]).andReturn(YES);
  OCMStub([preferences enableConflictForSystemComponents]).andReturn(YES);

  NSError *error = nil;

  auto component1 = DTBasicLayerComponent("Component1");

  DETestEditor *document1 = [self _testEditorForSystemMakerDocumentWithMainComponent:component1 error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  [document1 evaluateAndWaitEditorUpdate:self];

  DEPatchInstance *parentCompInstance = [document1.modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *_Nonnull stop) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Parent Comp")];
    }];

  NSArray<DEPatchInstance *> *componentInstances =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];

  // Check initial values
  {
    // Confirm the component instances inside of the system-maker file has updated its size. It used to be 25x25, now its 100x100
    for (DEPatchInstance *instance in componentInstances) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
    }

    // Parent Comp should have the same size because it has layout enabled and AUTO size property, so will get layout of child.
    DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:parentCompInstance.identifier
                                                                      loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
  }

  // Document 2 needs components from this system
  DETestEditor *document2 = [self _testEditorWithMainComponent:component1 error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Unlink component in document 2
  DEEditor *editor2 = document2.editor;
  DEModelController *modelController2 = document2.modelController;
  [editor2 unlinkPatch:componentID withPatchName:@"Component1"];
  [document2 evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(1, modelController2.composition.documentComponents.count, @"Only one component should be unlinked.");

  // Copy unlinked component to paste
  DEPatchInstance *unlinkedComponent = [modelController2.composition.root.patchGraph.patches firstObject];
  DEPastePatchInfo *pasteInfo = [document2.editor copy:@[ @(unlinkedComponent.identifier) ]];
  [document1.editor setFocus:[DEEditorFocus layers]];

  // Paste unlinked component into systemMaker file. If there are conflicts we resolve, using the  current component.
  [document1 recoverNextErrorBySelectingOption:AcceptExistingComponent];
  BOOL pasted = [document1.editor paste:pasteInfo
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

  XCTAssertEqual(2,
                 document1.modelController.composition.documentComponents.count,
                 @"There should be two mains still, Component1 and Parent Comp");

  componentInstances =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];
  XCTAssertEqual(2, componentInstances.count, @"There should be two instances of Component 2 after paste");

  [document1 evaluateAndWaitEditorUpdate:self];
  {
    // Confirm the "Component 1" instances have updated size
    for (DEPatchInstance *instance in componentInstances) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
    }

    // Confirm the "Parent Comp" instance has updated size
    DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:parentCompInstance.identifier
                                                                      loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
  }
}

- (void)testCopyingToSystemMakerAndAcceptIncomingComponent
{
  // The flow of this test is the following:
  //
  // Create two compositiont:
  // 1. The system-maker file that has a published component1 and parent comp
  // 2. A working file that has instances of the system's Component1
  //
  // In the working document, we unlink the system component, make a change
  // Then copy and paste the unlinked component back to the system-maker file
  // Check we get conflicts, and resolve using the incoming changes.
  // Check that the changes are propagated to the other instances.

  id preferences = OCMClassMock([DEPreferences class]);
  OCMStub([preferences promptOnComponentConflict]).andReturn(YES);
  OCMStub([preferences enableConflictForSystemComponents]).andReturn(YES);

  NSError *error = nil;

  auto component1 = DTBasicLayerComponent("Component1");

  DETestEditor *document1 = [self _testEditorForSystemMakerDocumentWithMainComponent:component1 error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  [document1 evaluateAndWaitEditorUpdate:self];

  DEPatchInstance *parentCompInstance = [document1.modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *_Nonnull stop) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Parent Comp")];
    }];

  NSArray<DEPatchInstance *> *componentInstances =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];

  // Check initial values
  {
    // Confirm the component instances inside of the system-maker file has updated its size. It used to be 25x25, now its 100x100
    for (DEPatchInstance *instance in componentInstances) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
    }

    // Parent Comp should have the same size because it has layout enabled and AUTO size property, so will get layout of child.
    DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:parentCompInstance.identifier
                                                                      loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({25., 25.}, layerInfo.boundingRectInRoot.size));
  }

  // Document 2 needs components from this system
  DETestEditor *document2 = [self _testEditorWithMainComponent:component1 error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Unlink component in document 2
  DEEditor *editor2 = document2.editor;
  DEModelController *modelController2 = document2.modelController;
  [editor2 unlinkPatch:componentID withPatchName:@"Component1"];
  [document2 evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(1, modelController2.composition.documentComponents.count, @"Only one component should be unlinked.");

  // Copy unlinked component to paste
  DEPatchInstance *unlinkedComponent = [modelController2.composition.root.patchGraph.patches firstObject];
  DEPastePatchInfo *pasteInfo = [document2.editor copy:@[ @(unlinkedComponent.identifier) ]];
  [document1.editor setFocus:[DEEditorFocus layers]];

  // Paste unlinked component into systemMaker file. If there are conflicts we resolve, using the incoming component.
  [document1 recoverNextErrorBySelectingOption:AcceptIncomingComponent];
  BOOL pasted = [document1.editor paste:pasteInfo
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

  XCTAssertEqual(2,
                 document1.modelController.composition.documentComponents.count,
                 @"There should be two mains still, Component1 and Parent Comp");

  componentInstances =
    [document1.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull object) {
      return [object.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Component1")];
    }];
  XCTAssertEqual(2, componentInstances.count, @"There should be two instances of Component 2 after paste");

  [document1 evaluateAndWaitEditorUpdate:self];
  {
    // Confirm the "Component 1" instances have updated size
    for (DEPatchInstance *instance in componentInstances) {
      DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:instance.identifier loopIndex:0];
      XCTAssertTrue(CGSizeEqualToSize({100.00, 100.00}, layerInfo.boundingRectInRoot.size));
    }

    // Confirm the "Parent Comp" instance has updated size
    DREditingLayerInfo *layerInfo = [document1 layerInfoForEditingForLayerPatch:parentCompInstance.identifier
                                                                      loopIndex:0];
    XCTAssertTrue(CGSizeEqualToSize({100.00, 100.00}, layerInfo.boundingRectInRoot.size));
  }
}

#pragma mark - Sublayer paste tests
- (void)testCopyingSublayerContainerComponentToSystemMakerAndAcceptIncomingComponent
{
  // The flow of this test is the following:
  //
  // Create two compositiont:
  // 1. The system-maker file, with a sublayer container component with default input value of 100x100
  // 2. A working file that has instances of the system component with an input value of 200x200
  //
  // In the working document, we unlink the system component
  // Then copy and paste the unlinked component back to the system-maker file
  // Check we get conflicts, and resolve using the incoming changes.
  // Check that the size is updates to the incoming component inputs (size is 200x200) and the size propagated to the child layer.

  id preferences = OCMClassMock([DEPreferences class]);
  OCMStub([preferences promptOnComponentConflict]).andReturn(YES);
  OCMStub([preferences enableConflictForSystemComponents]).andReturn(YES);

  NSError *error = nil;

  const Value initialVirtualInputValue = Value(DimensionVec2Make({100., 100.}));
  const Value finalVirtualInputValue = Value(DimensionVec2Make({200., 200.}));
  DEValue *const initialInputValue = [DEValue valueWithDimensionVec2:initialVirtualInputValue];
  DEValue *const finalInputValue = [DEValue valueWithDimensionVec2:finalVirtualInputValue];
  const DEIdentifier rectInRootUnderComponentID = 1001;

  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponent")
                                       .sublayerContainer(DTSublayerContainer().virtualInput(
                                         {
                                           .name = "virtualSize",
                                           .tag = DELayerPortTag::Size,
                                           .type = DEValueType::DIMENSION_VEC2,
                                         },
                                         initialVirtualInputValue)))
                      .child(DTLayerComponentInstance("MyComponent").child(DTRectangle(rectInRootUnderComponentID)));

  auto document1 =
    [DETestEditor editorFromTestComposition:c
                                    systems:{}
                                   settings:DETestEditorSettings {.systemMakerIdentifier = @"com.diamond.tests"}
                                       test:self
                                      error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  [document1 evaluateAndWaitEditorUpdate:self];

  {
    // Confirm component and virtual sublayer created
    DEComponent *component = [document1.editor.modelController.composition componentByTestName:@"MyComponent"];
    XCTAssertNotNil(component, @"Couldn't find MyComponent");
    DEComponent *virtualSublayer =
      [document1.editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
    XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component for MyComponent");
    DEPortModel *virtualSublayerSizePort = [virtualSublayer findInputPortWithTag:DELayerPortTag::Size];

    XCTAssertNotNil(virtualSublayerSizePort, @"Couldn't find size port on virtualSublayer component for MyComponent.");
    // Assert sublayer is of size 100x100
    XCTAssertTrue([initialInputValue isEqualToDEValue:virtualSublayerSizePort.defaultValue]);

    // Child Rectangle of sublayer component should have size set by virtual sublayer
    DECanvasLayerModel *rectLayer = [document1 canvasLayerModelForIdentifier:rectInRootUnderComponentID];
    DEPortModel *sizePort = [rectLayer.patch findInputPortWithTag:DELayerPortTag::Size];
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePort.identifier,
                   @"Rectangle in root under component size port SHOULD have virtualPortID set.");
  }

  // Document 2 needs components from this system
  DTSystem s = DTSystem("com.diamond.tests")
                 .publicComponent(DTBasicLayerComponent("MyComponent")
                                    .sublayerContainer(DTSublayerContainer().virtualInput(
                                      {
                                        .name = "virtualSize",
                                        .tag = DELayerPortTag::Size,
                                        .type = DEValueType::DIMENSION_VEC2,
                                      },
                                      finalVirtualInputValue)));

  // Document 2 Composition
  DTComposition c2 = DTComposition().child(
    DTLayerComponentInstance("MyComponent", componentID).fromSystem("com.diamond.tests").child(DTRectangle()));

  auto document2 = [DETestEditor editorFromTestComposition:c2
                                                   systems:{s}
                                                  settings:DETestEditorSettings { }
                                                      test:self
                                                     error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Unlink component in document 2
  DEEditor *editor2 = document2.editor;
  DEModelController *modelController2 = document2.modelController;
  NSUInteger componentsBeforeUnlinking = modelController2.composition.documentComponents.count;
  [editor2 unlinkPatch:componentID withPatchName:@"MyComponent"];
  XCTAssertEqual(2,
                 modelController2.composition.documentComponents.count - componentsBeforeUnlinking,
                 @"2 components are unlinked: MyComponent, and the virtual sublayer");

  // Copy unlinked component to paste
  DEPatchInstance *unlinkedComponent = [modelController2.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return object.isComponent;
    }];
  XCTAssertNotNil(unlinkedComponent, @"unlinkedComponent should not be nil");
  DEPastePatchInfo *pasteInfo = [document2.editor copy:@[ @(unlinkedComponent.identifier) ]];
  [document1.editor setFocus:[DEEditorFocus layers]];

  // Paste unlinked component into systemMaker file. If there are conflicts we resolve, using the incoming component.
  [document1 recoverNextErrorBySelectingOption:AcceptIncomingComponent];
  BOOL pasted = [document1.editor paste:pasteInfo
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

  // 2 frames for virtual sublayer changes to take effect
  [document1 evaluateAndWaitEditorUpdate:self];
  [document1 evaluateAndWaitEditorUpdate:self];

  {
    // Child Rectangle of sublayer component has updated size
    DEComponent *component = [document1.editor.modelController.composition componentByTestName:@"MyComponent"];
    XCTAssertNotNil(component, @"Couldn't find MyComponent");
    DEComponent *virtualSublayer =
      [document1.editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
    XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component for MyComponent");
    DEPortModel *virtualSublayerSizePort = [virtualSublayer findInputPortWithTag:DELayerPortTag::Size];
    XCTAssertNotNil(virtualSublayerSizePort, @"Couldn't find size port on virtualSublayer component for MyComponent.");
    // Assert sublayer is of updated size 200x200
    XCTAssertTrue([finalInputValue isEqualToDEValue:virtualSublayerSizePort.defaultValue]);

    // Child Rectangle of sublayer component should have size set by virtual sublayer
    DECanvasLayerModel *rectLayer = [document1 canvasLayerModelForIdentifier:rectInRootUnderComponentID];
    DEPortModel *sizePort = [rectLayer.patch findInputPortWithTag:DELayerPortTag::Size];
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePort.identifier,
                   @"Rectangle in root under component size port SHOULD have virtualPortID set.");
  }
}

#pragma mark - Utilities

- (nullable DETestEditor *)_testEditorForSystemMakerDocumentWithMainComponent:(DTBasicLayerComponent)component
                                                                        error:(NSError **)error
{
  DTComposition composition1 = DTComposition()
                                 .mainComponent(component.size(DTSize(25.00, 25.00)))
                                 .mainComponent(DTBasicLayerComponent("Parent Comp")
                                                  .layout({.enable = true})
                                                  .size(DTSize(DTAuto(0), DTAuto(0)))
                                                  .sublayer(DTLayerComponentInstance("Component1")))
                                 .child(DTLayerComponentInstance("Component1"))
                                 .child(DTLayerComponentInstance("Parent Comp"));

  return [DETestEditor editorFromTestComposition:composition1
                                         systems:{}
                                        settings:DETestEditorSettings {.systemMakerIdentifier = @"com.diamond.tests"}
                                            test:self
                                           error:error];
}

- (nullable DETestEditor *)_testEditorWithMainComponent:(DTBasicLayerComponent)component error:(NSError **)error
{
  DTSystem s2 = DTSystem("com.diamond.tests").publicComponent(component.size(DTSize(100.00, 100.00)));

  // Document 2 Composition
  DTComposition composition2 =
    DTComposition().child(DTLayerComponentInstance("Component1", componentID).fromSystem("com.diamond.tests"));

  return [DETestEditor editorFromTestComposition:composition2
                                         systems:{s2}
                                        settings:DETestEditorSettings { }
                                            test:self
                                           error:error];
}

@end
