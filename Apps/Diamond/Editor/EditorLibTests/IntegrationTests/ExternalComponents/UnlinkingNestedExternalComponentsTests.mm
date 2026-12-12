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

#import <EditorLib/DEEditor+Mutations.h>
#import <EditorLib/DEInsertionModel+Unlinking.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEnumerator+DAdditions.h>
#import <diamond/foundation/types.h>

@interface UnlinkingNestedExternalComponentsTests : XCTestCase

@end

@implementation UnlinkingNestedExternalComponentsTests

- (void)test_unlinkNestedExternalComponents
{
  /*
   We have a system with published component A, which holds component B, which holds component C. A->B->C
   In the document, we insert component A.
   We confirm that we can enter all the external components, down to C,
   Can unlink from C, and that unlinks its parent components A and B.
   We confirm there are 3 new document components, and still one inserted patch (unlinked A).
   We confirm we can enter all the unlinked components, down to unlinked C.
   */
  const DEIdentifier aID = DEIdentifierCreate();

  auto componentC = DTBasicLayerComponent("C").sublayer(DTRectangle());

  auto componentB = DTBasicLayerComponent("B").sublayer(DTLayerComponentInstance("C").fromSystem("com.diamond.tests"));
  componentB.addChildComponent(componentC);

  auto componentA = DTBasicLayerComponent("A").sublayer(DTLayerComponentInstance("B").fromSystem("com.diamond.tests"));
  componentA.addChildComponent(componentB);

  DTSystem s = DTSystem("com.diamond.tests").publicComponent(componentA);

  DTComposition c = DTComposition().child(DTLayerComponentInstance("A", aID).fromSystem("com.diamond.tests"));

  NSError *error = nil;

  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:DETestEditorSettings { }
                                                                test:self
                                                               error:&error];

  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = testEditor.modelController;

  // At this point we have 0 document components
  XCTAssertEqual(0, modelController.composition.documentComponents.count);
  // And 1 External Component
  XCTAssertEqual(1, modelController.composition.externalComponents.count);

  // Find A
  DEPatchInstance *compA = [modelController.composition.root findPatchWithIdentifier:aID];
  DEExternalComponent *mainA = [editor findExternalComponentInCurrentPatchStackWithPrototype:compA.prototype];
  XCTAssertNotNil(mainA, @"Since this is the top level component, it should be found in cachedExternal components");

  // Enter component A
  [editor editMainComponentAndPushOnStack:mainA.container.component observingInstance:compA.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(editor.currentContainer.identifier, mainA.container.component.identifier);

  // Find B
  NSString *const bPrototype = @"com.diamond.tests.B";
  DEPatchInstance *compB = [editor.currentContainer.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:bPrototype];
    }];
  DEExternalComponent *mainB = [editor findExternalComponentInCurrentPatchStackWithPrototype:compB.prototype];
  XCTAssertNotNil(mainB, @"Should find mainB in backStack");

  // Enter component B
  [editor editMainComponentAndPushOnStack:mainB.container.component observingInstance:compB.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(editor.currentContainer.identifier, mainB.container.component.identifier);

  // Find C
  NSString *const cPrototype = @"com.diamond.tests.C";
  DEPatchInstance *compC = [editor.currentContainer.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:cPrototype];
    }];
  DEExternalComponent *mainC = [editor findExternalComponentInCurrentPatchStackWithPrototype:compC.prototype];
  XCTAssertNotNil(mainC, @"Should find mainC in backStack");

  // Enter component C
  [editor editMainComponentAndPushOnStack:mainC.container.component observingInstance:compC.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(editor.currentContainer.identifier, mainC.container.component.identifier);

  // unlink from within component C
  [editor unlinkPatch:compC.identifier withPatchName:@"C copy"];
  NSDictionary<NSString *, DEComponent *> *unlinkedPatches = modelController.composition.legacyDocumentComponents;
  XCTAssertEqual(3, unlinkedPatches.count, @"Three component should be unlinked.");
  XCTAssertEqual(1,
                 modelController.composition.root.patchGraph.patches.count,
                 @"Should only have 1 layer inserted - should be unlinked component A.");

  // confirm patches are unlinked from original
  DEComponent *unlinkedCompA = [unlinkedPatches.allValues
    de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.editorData.unlinkedPrototype isEqualToString:compA.prototype];
    }];
  DEComponent *unlinkedCompB = [unlinkedPatches.allValues
    de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.editorData.unlinkedPrototype isEqualToString:compB.prototype];
    }];
  DEComponent *unlinkedCompC = [unlinkedPatches.allValues
    de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.editorData.unlinkedPrototype isEqualToString:compC.prototype];
    }];
  XCTAssertNotNil(unlinkedCompA);
  XCTAssertNotNil(unlinkedCompB);
  XCTAssertNotNil(unlinkedCompC);

  // confirm currentContainer is unlinked component C
  XCTAssertEqual(editor.currentContainer.prototype, unlinkedCompC.prototype);

  // navigate to root
  [editor editMainComponentAndPushOnStack:modelController.composition.root observingInstance:DEIdentifierInvalid];
  XCTAssertEqual(editor.currentContainer.identifier, modelController.composition.root.identifier);

  // Re-enter unlinked components A->B->C copy
  DEPatchInstance *instanceA = [modelController.composition.root.patchGraph.patches firstObject];
  // enter unlinked A component
  [editor editMainComponentAndPushOnStack:unlinkedCompA observingInstance:instanceA.identifier];
  XCTAssertEqual(editor.currentContainer.identifier, unlinkedCompA.identifier);
  // enter unlinked B component
  DEPatchInstance *instanceB =
    [[editor.currentContainer findAllInstancesOfPrototypeInGraph:unlinkedCompB.prototype] firstObject];
  [editor editMainComponentAndPushOnStack:unlinkedCompB observingInstance:instanceB.identifier];
  XCTAssertEqual(editor.currentContainer.identifier, unlinkedCompB.identifier);
  // enter unlinked C component
  DEPatchInstance *instanceC =
    [[editor.currentContainer findAllInstancesOfPrototypeInGraph:unlinkedCompC.prototype] firstObject];
  [editor editMainComponentAndPushOnStack:unlinkedCompC observingInstance:instanceC.identifier];
  XCTAssertEqual(editor.currentContainer.identifier, unlinkedCompC.identifier);
}

- (void)test_checkContainerAfterUnlinkingNestedExternalComponents
{
  /*
   We have a system with published component A, which holds component B, which holds component C. A->B->C
   In the document, we have a document component MyComponent which includes component A.

   We are going to enter, and unlink components one step at a time using different methods to unlink.
   First we enter myComponent, then enter A.
   Unlink A and check the currentContainer is unlinked A.
   Enter B, from there unlink C.
   Should unlink B and C, and currentContainer should be unlinked B.
   */
  const DEIdentifier aID = DEIdentifierCreate();
  const DEIdentifier myComponentID = DEIdentifierCreate();

  auto componentC = DTBasicLayerComponent("C").sublayer(DTRectangle());

  auto componentB = DTBasicLayerComponent("B").sublayer(DTLayerComponentInstance("C").fromSystem("com.diamond.tests"));
  componentB.addChildComponent(componentC);

  auto componentA = DTBasicLayerComponent("A").sublayer(DTLayerComponentInstance("B").fromSystem("com.diamond.tests"));
  componentA.addChildComponent(componentB);

  DTSystem s = DTSystem("com.diamond.tests").publicComponent(componentA);

  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponent")
                                       .sublayer(DTLayerComponentInstance("A", aID).fromSystem("com.diamond.tests")))
                      .child(DTLayerComponentInstance("MyComponent", myComponentID));

  NSError *error = nil;

  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:DETestEditorSettings { }
                                                                test:self
                                                               error:&error];

  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = testEditor.modelController;

  // At this point we have 1 document components
  XCTAssertEqual(1, modelController.composition.documentComponents.count);
  // And 1 External Component
  XCTAssertEqual(1, modelController.composition.externalComponents.count);

  // Find MyComponent
  DEPatchInstance *myComponent = [modelController.composition.root findPatchWithIdentifier:myComponentID];
  DEPatchContainer *myComponentMain =
    [modelController.composition documentComponentWithPrototype:myComponent.prototype];
  XCTAssertNotNil(myComponentMain, @"Component should be found in document components");

  // Enter MyComponent Instance
  [editor editMainComponentAndPushOnStack:myComponentMain observingInstance:myComponentID];
  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(editor.currentContainer.identifier, myComponentMain.identifier);

  // Find A
  NSString *const aPrototype = @"com.diamond.tests.A";
  DEPatchInstance *compA = [editor.currentContainer.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:aPrototype];
    }];
  DEExternalComponent *mainA = [editor findExternalComponentInCurrentPatchStackWithPrototype:compA.prototype];
  XCTAssertNotNil(mainA, @"Since this is the top level component, it should be found in cachedExternal components");

  // Enter component A
  [editor editMainComponentAndPushOnStack:mainA.container.component observingInstance:compA.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(editor.currentContainer.identifier, mainA.container.component.identifier);

  // Now that our currentContainer is A, we want to unlink A.
  NSUInteger componentsBeforeUnlinking = modelController.composition.documentComponents.count;
  [editor unlinkPatch:compA.identifier withPatchName:@"A copy"];
  XCTAssertEqual(1,
                 modelController.composition.documentComponents.count - componentsBeforeUnlinking,
                 @"Only one component is unlinked`");
  // confirm patches are unlinked from original
  DEComponent *unlinkedCompA = [modelController.composition.documentComponents.objectEnumerator
    de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object) {
      return [object.editorData.unlinkedPrototype isEqualToString:compA.prototype];
    }];
  XCTAssertNotNil(unlinkedCompA);
  // confirm currentContainer is unlinked component A
  XCTAssertEqual(editor.currentContainer.prototype, unlinkedCompA.prototype);

  // Find B
  NSString *const bPrototype = @"com.diamond.tests.B";
  DEPatchInstance *compB = [editor.currentContainer.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:bPrototype];
    }];
  DEExternalComponent *mainB = [editor findExternalComponentInCurrentPatchStackWithPrototype:compB.prototype];
  XCTAssertNotNil(mainB, @"Should find mainB in backStack");

  // Enter component B
  [editor editMainComponentAndPushOnStack:mainB.container.component observingInstance:compB.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqual(editor.currentContainer.identifier, mainB.container.component.identifier);

  // Find C
  NSString *const cPrototype = @"com.diamond.tests.C";
  DEPatchInstance *compC = [editor.currentContainer.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.prototype isEqualToString:cPrototype];
    }];
  DEExternalComponent *mainC = [editor findExternalComponentInCurrentPatchStackWithPrototype:compC.prototype];
  XCTAssertNotNil(mainC, @"Should find mainC in backStack");

  // Instead of entering C, unlink C. Which can be done in UI by right-click menu and unlinking patch.
  componentsBeforeUnlinking = modelController.composition.documentComponents.count;
  [editor unlinkPatch:compC.identifier withPatchName:@"C copy"];
  XCTAssertEqual(2,
                 modelController.composition.documentComponents.count - componentsBeforeUnlinking,
                 @"Two components are unlinked: B and C");
  XCTAssertEqual(1,
                 modelController.composition.root.patchGraph.patches.count,
                 @"Should only have 1 layer inserted - should be unlinked component A.");

  // confirm patches are unlinked from original
  DEComponent *unlinkedCompB = [modelController.composition.documentComponents.objectEnumerator
    de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object) {
      return [object.editorData.unlinkedPrototype isEqualToString:compB.prototype];
    }];
  DEComponent *unlinkedCompC = [modelController.composition.documentComponents.objectEnumerator
    de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object) {
      return [object.editorData.unlinkedPrototype isEqualToString:compC.prototype];
    }];
  XCTAssertNotNil(unlinkedCompB);
  XCTAssertNotNil(unlinkedCompC);

  // confirm currentContainer is unlinked component B, since that we decided not to enter C
  XCTAssertEqual(editor.currentContainer.prototype, unlinkedCompB.prototype);
}

@end
