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

#include <array>

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <DEInsertionModel+ConnectionMutations.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+LocalComponents.h>
#import <EditorLib/DEPasteInfo.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Engine/builtins/ConvertPositionPatch.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPortModel+Classifications.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

@interface CreatingDocumentComponentsTests : XCTestCase
@end

@implementation CreatingDocumentComponentsTests

// MARK: Test 100-1
- (void)test_CreatingAComponent_outOfARectangle
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(
    DTScreen(2000).child(DTRectangle(3000).position(DTAbsolute(117.5, 263.5)).size(DTSize(140, 140))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  // 1. Select the Rectangle.
  [editor setFocus:[DEEditorFocus layerPatch:3000]];

  // E1: Component prefilled name should be "Rectangle".
  NSString *proposedName =
    [editor.modelController.composition proposedComponentNameWithSelection:editor.focus.selectedPatches
                                                               onContainer:1000];
  XCTAssertEqualObjects(@"Rectangle", proposedName, @"Proposed name does not match.");

  // 2., 3. & 4.
  // Group into component
  // Name it T1

  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"T1"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E2: Check that T1 is now selected.
  DEPatchInstance *instanceT1 =
    [editor.modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];

  XCTAssertNotNil(instanceT1, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceT1.name, @"T1", @"instance of T1 should be named T1");
  XCTAssertEqual(editor.focus.responder, DEEditorResponderLayers, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetPatch, @"Wrong focus target");

  // E4: Cannot be tested here.

  // E5: library now has T1, we need to search for that
  // First, get all the patch infos that match our search query.
  NSArray<DEPatchLibraryMain *> *matches =
    [testEditor.patchLibrary patchInfosForSearch:instanceT1.name
                                        withType:DEPatchTypeLayer
                                        platform:editor.modelController.device.platform
                                            port:nil
                                      showHidden:NO
                                 modelController:editor.modelController];

  XCTAssertEqual(matches.count, 1, @"Search results for T1 should have only 1 match");
  XCTAssertEqualObjects(instanceT1.name, matches.firstObject.libraryInfo.name, @"search result name doesn't match");
  XCTAssertEqualObjects(
    @"Document Components", matches.firstObject.libraryInfo.pickerSource, @"Source should be Document Components");

  // E3: Cannot check inspector, but we can check the values of T1.
  // E6: Check all connections, patches, inputs and bindings on T1
  // E7: Cannot check layer list, but we can check layer the hierarchy.

  DTComposition d = DTComposition(1000)
                      .mainComponent(DTBasicLayerComponent("T1").sublayer(DTRectangle().size(DTSize(140.00, 140.00))))
                      .child(DTScreen(2000).child(DTLayerComponentInstance("T1").position(DTAbsolute(117.50, 263.50))));

  // By checking against this DSL composition & the current values
  // we can verify completely E3,E6 and E7.
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // 8. Undo
  [editor.undoManager undo];

  // E8: Component goes away.
  // E9: Rectangle is back and is selected.
  // by checking the original DSL composition we can verify E8 and E9.
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  XCTAssertEqual(editor.focus.selectedPatch, 3000, @"Rectangle (3000) should be selected");

  // 9. Redo
  [editor.undoManager redo];

  // E11: Component is back same state as after step 4.
  // Check again the structure and the selection on (d) to validate E11
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  XCTAssertEqual(editor.focus.selectedPatch, instanceT1.identifier, @"T1 should be selected");

  // 10. Undo again.
  [editor.undoManager undo];

  // E12: Component is gone.
  XCTAssertTrue(editor.modelController.composition.documentComponents.count == 0,
                @"There should be no components in the composition");
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
}

// MARK: Test 100-2
- (void)test_CreatingAComponent_outOfAGroupWithTextAndImage_publishesTheRightPorts
{
  // 0. Create the initial data.
  DTComposition c = DTComposition().child(
    DTGroup(3000)
      .child(DTGenericLayer(DEPatchPrototypeImageLayer, 773312)
               .input("size", DimensionVec2Make({60., 60.}))
               .input("image", Value::Image(12)))
      .child(DTText(91041).text("This is some text"))
      .size(DTSize(243, 73))
      .layout({.enable = true, .alignment = DTAlign::LeftMiddle, .spacing = SpacingVec2Make(10, 0)}));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  // 1. Select the Group.
  [editor setFocus:[DEEditorFocus layerPatch:3000]];

  // 2. & 3. "Group into component" and name it T2
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"T2"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E1: The ports for this component are:
  XCTAssertTrue(editor.modelController.composition.documentComponents.count == 1,
                @"There should be one component (T2)");
  DEComponent *mainT2 = editor.modelController.composition.documentComponents.anyObject;

  XCTAssertTrue(mainT2.inputs.count == 4, @"T2 Component should have 4 Input ports.");

  // Check all the basic Inputs are published:
  DEPortModel *enablePort = [mainT2 findInputPortWithTag:DELayerPortTag::Enable];
  XCTAssertNotNil(enablePort, @"T2 does not have an enable port");

  DEPortModel *positionPort = [mainT2 findInputPortWithTag:DELayerPortTag::Position];
  XCTAssertNotNil(positionPort, @"T2 does not have a position port");

  DEPortModel *positionTypePort = [mainT2 findInputPortWithTag:DELayerPortTag::PositionType];
  XCTAssertNotNil(positionTypePort, @"T2 does not have a position type port");

  DEPortModel *anchorPort = [mainT2 findInputPortWithTag:DELayerPortTag::Anchor];
  XCTAssertNotNil(anchorPort, @"T2 does not have an anchor port");

  // 4. Undo
  [editor.undoManager undo];

  // E2: Component goes away, group comes back.
  XCTAssertTrue(editor.modelController.composition.documentComponents.count == 0, @"Component T2 should not exist.");
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // 5. Redo
  [editor.undoManager redo];

  // E3: Component comes back.
  XCTAssertTrue(editor.modelController.composition.documentComponents.count == 1, @"Component T2 should exist.");
}

// MARK: Test 100-3
- (void)test_creatingAComponent_outOfAnExistingComponent
{
  // 0. Create the initial data
  DTComposition c =
    DTComposition(75121)
      .mainComponent(
        DTBasicLayerComponent("C1", 15558, 10616).sublayer(DTRectangle(73025).size(DTSize(100.00, 100.00))))
      .child(DTScreen(86857).child(DTLayerComponentInstance("C1", 11478)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  // 1. Select the Component.
  [editor setFocus:[DEEditorFocus layerPatch:11478]];

  // E1: C1 is not available, T3 is available for component name.
  XCTAssertFalse([editor.modelController.composition componentNameIsAvailable:@"C1" patchType:DEPatchTypeLayer],
                 @"C1 is already taken");
  XCTAssertTrue([editor.modelController.composition componentNameIsAvailable:@"T3" patchType:DEPatchTypeLayer],
                @"T3 is available");

  // 2-5. Group into component named T3
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"T3"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E2. Component created (and instance selected).
  DTComposition d =
    DTComposition(75121)
      .mainComponent(
        DTBasicLayerComponent("C1", 15558, 10616).sublayer(DTRectangle(73025).size(DTSize(100.00, 100.00))))
      .mainComponent(DTBasicLayerComponent("T3").sublayer(DTLayerComponentInstance("C1")))
      .child(DTScreen(86857).child(DTLayerComponentInstance("T3")));

  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  DEPatchInstance *instanceT3 =
    [editor.modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];

  XCTAssertNotNil(instanceT3, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceT3.name, @"T3", @"instance of T3 should be named T3");

  XCTAssertEqual(editor.focus.responder, DEEditorResponderLayers, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetPatch, @"Wrong focus target");

  // 6. Undo
  [editor.undoManager undo];

  // E3: T3 goes away and C1 comes back, verified by checking original composition.
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  XCTAssertEqual(editor.focus.selectedPatch, 11478, @"C1 (11478) should be selected");

  // 7. Redo
  [editor.undoManager redo];

  // E4: Goes back to state before undo, verified by checking expected composition.
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  XCTAssertEqual(editor.focus.selectedPatch, instanceT3.identifier, @"T3 should be selected");
}

// MARK: Test 100-4
- (void)test_creatingComponents_ByPastingThemFromAnotherDocument
{
  DTComposition c =
    DTComposition(751215)
      .mainComponent(DTBasicLayerComponent("Pig Nose", 104857, 106173)
                       .sublayer(DTRectangle(140039).size(DTSize(20.00, 20.00)))
                       .sublayer(DTRectangle(155865).size(DTSize(20.00, 20.00))))
      .mainComponent(DTBasicLayerComponent("Pig Head", 109438, 109674)
                       .sublayer(DTLayerComponentInstance("Pig Eyes", 268950))
                       .sublayer(DTLayerComponentInstance("Pig Nose", 961977)))
      .mainComponent(
        DTBasicLayerComponent("Pig Eyes", 131679, 176944)
          .sublayer(DTGroup(811428)
                      .size(DTSize(39.00, 33.00))
                      .layout({
                        .enable = true,
                        .alignment = DTAlign::BottomRight,
                      })
                      .child(DTRectangle(142303).position(DTRelative(26.00, 19.00)).size(DTSize(13.00, 14.00))))
          .sublayer(DTGroup(133671)
                      .size(DTSize(39.00, 33.00))
                      .layout({
                        .enable = true,
                        .alignment = DTAlign::BottomLeft,
                      })
                      .child(DTRectangle(653167).position(DTRelative(0.00, 19.00)).size(DTSize(13.00, 14.00)))))
      .child(DTScreen(868573).child(DTLayerComponentInstance("Pig Head", 164000)));

  NSError *error = nil;
  DETestEditor *documentOne = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // 1. Select Pig Head Instance.
  [documentOne.editor setFocus:[DEEditorFocus layerPatch:164000]];

  // 2. Copy it.
  NSArray *patches = documentOne.editor.focus.selectedPatches;
  DEPastePatchInfo *pastePatchInfo = [documentOne.editor copy:patches];

  // 3. Create a new document
  DTComposition n = DTComposition(751215).child(DTScreen(868573));

  DETestEditor *newDocument = [DETestEditor editorFromTestComposition:n test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  [newDocument.editor setFocus:[DEEditorFocus layerPatch:868573]];

  // 4. Paste in the new document

  // Confirm it can be pasted
  XCTAssertTrue([newDocument.editor canBePasted:pastePatchInfo]);

  BOOL pasted = [newDocument.editor paste:pastePatchInfo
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

  XCTAssertTrue(pasted, @"Paste operation failed: %@", error);

  // Inserted patch is now the focused one.
  DEIdentifier insertedPatch = newDocument.editor.focus.selectedPatch;

  DTComposition d =
    DTComposition(751215)
      .mainComponent(DTBasicLayerComponent("Pig Nose")
                       .sublayer(DTRectangle().size(DTSize(20.00, 20.00)))
                       .sublayer(DTRectangle().size(DTSize(20.00, 20.00))))
      .mainComponent(DTBasicLayerComponent("Pig Head")
                       .sublayer(DTLayerComponentInstance("Pig Eyes"))
                       .sublayer(DTLayerComponentInstance("Pig Nose")))
      .mainComponent(DTBasicLayerComponent("Pig Eyes")
                       .sublayer(DTGroup()
                                   .size(DTSize(39.00, 33.00))
                                   .layout({
                                     .enable = true,
                                     .alignment = DTAlign::BottomRight,
                                   })
                                   .child(DTRectangle().position(DTRelative(26.00, 19.00)).size(DTSize(13.00, 14.00))))
                       .sublayer(DTGroup()
                                   .size(DTSize(39.00, 33.00))
                                   .layout({
                                     .enable = true,
                                     .alignment = DTAlign::BottomLeft,
                                   })
                                   .child(DTRectangle().position(DTRelative(0.00, 19.00)).size(DTSize(13.00, 14.00)))))
      .child(DTScreen(868573).child(DTLayerComponentInstance("Pig Head")));

  DEPatchInstance *pigHeadInstance =
    [newDocument.editor.modelController.composition.root findPatchWithIdentifier:insertedPatch];

  // E1: Pig Head is selected.
  XCTAssertTrue(newDocument.editor.focus.selectedPatch == pigHeadInstance.identifier);
  XCTAssertTrue([pigHeadInstance.prototype isEqualToString:DEDocumentComponentPrototypeWithName(@"Pig Head")]);

  // 5. Open Layer picker and type "Pig" in the search field.
  NSArray<DEPatchLibraryMain *> *matches =
    [newDocument.patchLibrary patchInfosForSearch:@"Pig"
                                         withType:DEPatchTypeLayer
                                         platform:newDocument.editor.modelController.device.platform
                                             port:nil
                                       showHidden:NO
                                  modelController:newDocument.editor.modelController];

  XCTAssertEqual(matches.count, 3, @"Search results for Pig should have 3 matches");
  XCTAssertEqualObjects(
    @"Document Components", matches.firstObject.libraryInfo.pickerSource, @"Source should be Document Components");

  // E4: Pig Head shows up
  XCTAssertTrue([matches any:^BOOL(DEPatchLibraryMain *obj) {
    return [obj.libraryInfo.name isEqualToString:@"Pig Head"];
  }]);

  // E5: Pig Eyes and Pig Nose, which are nested components show up too
  XCTAssertTrue([matches any:^BOOL(DEPatchLibraryMain *obj) {
    return [obj.libraryInfo.name isEqualToString:@"Pig Eyes"];
  }]);

  XCTAssertTrue([matches any:^BOOL(DEPatchLibraryMain *obj) {
    return [obj.libraryInfo.name isEqualToString:@"Pig Nose"];
  }]);

  // E2 & E6 The layer list inside the component has Pig Eyes and Pig Nose, it looks the same as the ones in the original document.
  XCTAssertTrue(
    d.equalsComposition(newDocument.editor.modelController.composition, newDocument.editor.modelController.portValues));
}

// MARK: Test 100-5
- (void)test_creatingComponentWithLayerAndPatches
{
  // 0. Create the initial data
  const DEIdentifier splitterA = 107606;
  const DEIdentifier splitterB = 733630;
  const DEIdentifier binding = 312344;
  const DEIdentifier rectangle = 484390;

  DTComposition c = DTComposition(751215)
                      .child(DTScreen(868573)
                               .layout({.enable = true, .alignment = DTAlign::Center})
                               .child(DTGroup(157081)
                                        .child(DTRectangle(rectangle).size(DTSize(99.00, 49.00)))
                                        .size(DTSize(202.00, 81.00))
                                        .layout({.enable = true, .alignment = DTAlign::Center})))
                      .child(DTBinding({.patch = rectangle, .tag = DELayerPortTag::Scale}, binding))
                      .child(DTSplitter(Type::FLOAT, "B", splitterB))
                      .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                                .to = {.patch = binding, .tag = DESplitterPortTagInput}})
                      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(4.0)))
                      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterB, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;

  // 1., 2., 3 & 4
  // Select on patch graph: splitterB and binding
  // Add to the selection in canvas: rectangle
  DEEditorFocus *focusForGrouping = [DEEditorFocus graphPatches:@[ @(splitterB), @(binding), @(rectangle) ]];
  [editor setFocus:focusForGrouping];

  // 5. Group into component named P1
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"P1"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E2: Check that T1 is now selected.
  DEComponentInstance *instanceP1 =
    [editor.modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];

  XCTAssertNotNil(instanceP1, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceP1.name, @"P1", @"instance of P1 should be named P1");

  XCTAssertEqual(editor.focus.responder, DEEditorResponderLayers, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetPatch, @"Wrong focus target");

  // 6. Open the patch picker
  NSArray<DEPatchLibraryMain *> *foundPatches =
    [testEditor.patchLibrary patchInfosForSearch:@"P1"
                                        withType:DEPatchTypeLayer
                                        platform:editor.modelController.device.platform
                                            port:nil
                                      showHidden:NO
                                 modelController:editor.modelController];
  // E3: Component P1 shows up in picker
  XCTAssertEqual(foundPatches.count, 1, @"Should have found one main patch named P1");

  DEPatchInstance *instanceBindingPatch;
  for (DEConnectionModel *connection in editor.modelController.composition.root.patchGraph.connections) {
    if (connection.toPatch == instanceP1.identifier) {
      instanceBindingPatch =
        [editor.modelController.composition.root.patchGraph findPatchWithIdentifier:connection.fromPatch];
    }
  }
  XCTAssertNotNil(instanceBindingPatch, @"Unable to find the binding patch ID going into the new instance.");

  DEComponent *mainP1 = editor.modelController.composition.documentComponents.anyObject;
  XCTAssertNotNil(mainP1, @"Didn't find the main component");
  XCTAssertEqual(mainP1.name, @"P1", @"Expected the name of the main component to be P1");

  DEPatchInstance *scaleGroupInput;
  for (DEPatchInstance *mainSubpatch in mainP1.patchGraph.patches) {
    if ([mainSubpatch.name isEqualToString:@"A"]) {
      // This is the group.input representing the "A" input port published because of the connection
      scaleGroupInput = mainSubpatch;
    }
  }
  XCTAssertNotNil(scaleGroupInput, @"Couldn't find group.input for the A input");
  XCTAssertEqualObjects(
    scaleGroupInput.prototype, DEPatchPrototypeGroupInput, @"Wrong prototype on the group.input for A");

  DTComposition d =
    DTComposition(751215)
      .child(DTBinding({.patch = instanceP1.identifier, .port = "A"}, instanceBindingPatch.identifier))
      .mainComponent(
        DTBasicLayerComponent("P1")
          .sublayer(DTRectangle(rectangle).size(DTSize(99.00, 49.00)))
          .child(DTBinding({.patch = rectangle, .tag = DELayerPortTag::Scale}, binding))
          .child(DTSplitter(Type::FLOAT, "B", splitterB))
          .connect({.from = {.patch = scaleGroupInput.identifier, .tag = DESplitterPortTagResult},
                    .to = {.patch = splitterB, .tag = DESplitterPortTagInput}})
          .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                    .to = {.patch = binding, .tag = DESplitterPortTagInput}})
          .input({.name = "A", .type = Type::FLOAT, .groupPatchID = scaleGroupInput.identifier}, (Value)1.0))
      .child(DTScreen(868573)
               .layout({.enable = true, .alignment = DTAlign::Center})
               .child(DTGroup(157081)
                        .child(DTLayerComponentInstance("P1", instanceP1.identifier))
                        .size(DTSize(202.00, 81.00))
                        .layout({.enable = true, .alignment = DTAlign::Center})))
      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(4.0)))
      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                .to = {.patch = instanceBindingPatch.identifier, .tag = DESplitterPortTagInput}});

  // E4, E5 checks the composition
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // 7. Inspect the instance
  [testEditor.editor editMainComponentAndPushOnStack:mainP1 observingInstance:instanceP1.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E5 has a picture of the patch graph which shows that the values of the instance are in the patches. We check
  // this by inspecting the instance and making sure the value 4.0 is making it into the rectangle layer's scale.
  // The value 4 comes from a splitter in the root which is connected to the instance.

  DECanvasLayerModel *rectangleLayer = [testEditor canvasLayerModelForIdentifier:rectangle];
  XCTAssertNotNil(rectangleLayer);
  {
    auto *const actualScaleValue = [testEditor valueFromProperty:rectangleLayer.scaleProperty];
    auto *const expectedScaleValue = [DEValue valueWithFloatVec3: {4., 4., 4.}];
    XCTAssertEqualObjects(actualScaleValue, expectedScaleValue, @"Scale of rectangle in instance should be 4");
  }

  // 8. Go back
  [testEditor.editor exitComponent];

  // 9. Undo
  [editor.undoManager undo];

  // E6: Back to the original composition
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // E7: Selection is restored
  XCTAssertEqualObjects(editor.focus, focusForGrouping, @"Focus should have been restored");

  // 10. Redo
  [editor.undoManager redo];

  // E8: The instance / main component come back
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // E9: The instance is selected
  XCTAssertEqual(editor.focus.selectedPatch, instanceP1.identifier, @"The instance should be selected again");
}

// This is like test 100-5 but modified to delete the main component
- (void)test_creatingComponentWithLayerAndPatchesThenDeleteTheMain
{
  // 0. Create the initial data
  const DEIdentifier splitterA = 107606;
  const DEIdentifier splitterB = 733630;
  const DEIdentifier binding = 312344;
  const DEIdentifier rectangle = 484390;

  DTComposition c = DTComposition(751215)
                      .child(DTScreen(868573)
                               .layout({.enable = true, .alignment = DTAlign::Center})
                               .child(DTGroup(157081)
                                        .child(DTRectangle(rectangle).size(DTSize(99.00, 49.00)))
                                        .size(DTSize(202.00, 81.00))
                                        .layout({.enable = true, .alignment = DTAlign::Center})))
                      .child(DTBinding({.patch = rectangle, .tag = DELayerPortTag::Scale}, binding))
                      .child(DTSplitter(Type::FLOAT, "B", splitterB))
                      .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                                .to = {.patch = binding, .tag = DESplitterPortTagInput}})
                      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(4.0)))
                      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterB, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;

  // 1., 2., 3 & 4
  // Select on patch graph: splitterB and binding
  // Add to the selection in canvas: rectangle
  DEEditorFocus *focusForGrouping = [DEEditorFocus graphPatches:@[ @(splitterB), @(binding), @(rectangle) ]];
  [editor setFocus:focusForGrouping];

  // 5. Group into component named P1
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"P1"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E2: Check that T1 is now selected.
  DEComponentInstance *instanceP1 =
    [editor.modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];

  XCTAssertNotNil(instanceP1, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceP1.name, @"P1", @"instance of P1 should be named P1");
  XCTAssertEqual(editor.focus.responder, DEEditorResponderLayers, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetPatch, @"Wrong focus target");

  // 6. Open the patch picker
  NSArray<DEPatchLibraryMain *> *foundPatches =
    [testEditor.patchLibrary patchInfosForSearch:@"P1"
                                        withType:DEPatchTypeLayer
                                        platform:editor.modelController.device.platform
                                            port:nil
                                      showHidden:NO
                                 modelController:editor.modelController];
  // E3: Component P1 shows up in picker
  XCTAssertEqual(foundPatches.count, 1, @"Should have found one main patch named P1");

  DEPatchInstance *instanceBindingPatch;
  for (DEConnectionModel *connection in editor.modelController.composition.root.patchGraph.connections) {
    if (connection.toPatch == instanceP1.identifier) {
      instanceBindingPatch =
        [editor.modelController.composition.root.patchGraph findPatchWithIdentifier:connection.fromPatch];
    }
  }
  XCTAssertNotNil(instanceBindingPatch, @"Unable to find the binding patch ID going into the new instance.");

  DEComponent *mainP1 = editor.modelController.composition.documentComponents.anyObject;
  XCTAssertNotNil(mainP1, @"Didn't find the main component");
  XCTAssertEqual(mainP1.name, @"P1", @"Expected the name of the main component to be P1");

  DEPatchInstance *scaleGroupInput;
  for (DEPatchInstance *main in mainP1.patchGraph.patches) {
    if ([main.name isEqualToString:@"A"]) {
      // This is the group.input representing the "A" input port published because of the connection
      scaleGroupInput = main;
    }
  }
  XCTAssertNotNil(scaleGroupInput, @"Couldn't find group.input for the A input");
  XCTAssertEqualObjects(
    scaleGroupInput.prototype, DEPatchPrototypeGroupInput, @"Wrong prototype on the group.input for A");

  DTComposition d =
    DTComposition(751215)
      .mainComponent(
        DTBasicLayerComponent("P1")
          .sublayer(DTRectangle(rectangle).size(DTSize(99.00, 49.00)))
          .child(DTBinding({.patch = rectangle, .tag = DELayerPortTag::Scale}, binding))
          .child(DTSplitter(Type::FLOAT, "B", splitterB))
          .connect({.from = {.patch = scaleGroupInput.identifier, .tag = DESplitterPortTagResult},
                    .to = {.patch = splitterB, .tag = DESplitterPortTagInput}})
          .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                    .to = {.patch = binding, .tag = DESplitterPortTagInput}})
          .input({.name = "A", .type = Type::FLOAT, .groupPatchID = scaleGroupInput.identifier}, (Value)1.0))
      .child(DTScreen(868573)
               .layout({.enable = true, .alignment = DTAlign::Center})
               .child(DTGroup(157081)
                        .child(DTLayerComponentInstance("P1", instanceP1.identifier))
                        .size(DTSize(202.00, 81.00))
                        .layout({.enable = true, .alignment = DTAlign::Center})))
      .child(DTBinding({.patch = instanceP1.identifier, .port = "A"}, instanceBindingPatch.identifier))
      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(4.0)))
      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                .to = {.patch = instanceBindingPatch.identifier, .tag = DESplitterPortTagInput}});

  // E4, E5 checks the composition
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // 7. Inspect the instance
  [testEditor.editor editMainComponentAndPushOnStack:mainP1 observingInstance:instanceP1.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E5 has a picture of the patch graph which shows that the values of the instance are in the patches. We check
  // this by inspecting the instance and making sure the value 4.0 is making it into the rectangle layer's scale.
  // The value 4 comes from a splitter in the root which is connected to the instance.
  DECanvasLayerModel *rectangleLayer = [testEditor canvasLayerModelForIdentifier:rectangle];
  XCTAssertNotNil(rectangleLayer);
  {
    auto *const actualScaleValue = [testEditor valueFromProperty:rectangleLayer.scaleProperty];
    auto *const expectedScaleValue = [DEValue valueWithFloatVec3: {4., 4., 4.}];
    XCTAssertEqualObjects(actualScaleValue, expectedScaleValue, @"Scale of rectangle in instance should be 4");
  }

  // 8. Go back
  [testEditor.editor exitComponent];

  // Delete the main component
  im =
    [[DEInsertionModel modelWithPatch:mainP1] insertionModelWithDeletedComponents:[NSSet setWithObject:mainP1.prototype]
                                                                            focus:[DEEditorFocus layers]];
  XCTAssertTrue([editor insertInsertionModel:im priorityRenderer:nil error:nil],
                @"Insertion model failed if it returned false");

  foundPatches = [testEditor.patchLibrary patchInfosForSearch:@"P1"
                                                     withType:DEPatchTypeLayer
                                                     platform:editor.modelController.device.platform
                                                         port:nil
                                                   showHidden:NO
                                              modelController:editor.modelController];
  // E: Component P1 no longer shows up in picker
  XCTAssertEqual(foundPatches.count, 0, @"Should have found no main patches named P1");

  // It will go back to *almost* the original composition, but the IDs of the ungrouped patches will be the IDs from the instance
  auto identifierRemap = DEIdentifierMapForCopyingMainComponentToInstance(instanceP1.identifier, mainP1.identifier);

  DTComposition e =
    DTComposition(751215)
      .child(
        DTScreen(868573)
          .layout({.enable = true, .alignment = DTAlign::Center})
          .child(
            DTGroup(157081)
              .child(
                DTGroup() // This group didn't exist in the original composition. It was created for the new component
                  .child(DTRectangle(identifierRemap(rectangle)).size(DTSize(99.00, 49.00))))
              .size(DTSize(202.00, 81.00))
              .layout({.enable = true, .alignment = DTAlign::Center})))
      .child(DTBinding({.patch = identifierRemap(rectangle), .tag = DELayerPortTag::Scale}, identifierRemap(binding)))
      .child(DTSplitter(Type::FLOAT, "B", identifierRemap(splitterB)))
      .connect({.from = {.patch = identifierRemap(splitterB), .tag = DESplitterPortTagResult},
                .to = {.patch = identifierRemap(binding), .tag = DESplitterPortTagInput}})
      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(4.0)))
      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                .to = {.patch = identifierRemap(splitterB), .tag = DESplitterPortTagInput}});

  XCTAssertTrue(e.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Go back to the original composition with undo
  [editor.undoManager undo];
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  [editor.undoManager undo];
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Redo all the way forward
  [editor.undoManager redo];
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  [editor.undoManager redo];
  XCTAssertTrue(e.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
}

// MARK: Test 100-6
- (void)test_creatingAPatchComponent_selectingPatchesWithOnlyOutputs
{
  // 0. Create the initial data
  const DEIdentifier splitterA = 107606;
  const DEIdentifier splitterB = 733630;
  const DEIdentifier splitterC = 154410;
  const DEIdentifier splitterD = 235434;

  DTComposition c = DTComposition(75121)
                      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(80.0)))
                      .child(DTSplitter(Type::FLOAT, "B", splitterB))
                      .child(DTSplitter(Type::FLOAT, "C", splitterC))
                      .child(DTSplitter(Type::FLOAT, "D", splitterD))
                      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterB, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterC, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = splitterC, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterD, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1-4. Select splitter A and B.
  [editor setFocus:[DEEditorFocus graphPatches:@[ @(splitterA), @(splitterB) ]]];

  // P2 is available for component name.
  XCTAssertTrue([editor.modelController.composition componentNameIsAvailable:@"P2" patchType:DEPatchTypeLayer],
                @"P2 is available");

  // 4. Group into component named P2
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"P2"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // 6. Open the patch picker
  NSArray<DEPatchLibraryMain *> *foundPatches =
    [testEditor.patchLibrary patchInfosForSearch:@"P2"
                                        withType:DEPatchTypeNormal
                                        platform:editor.modelController.device.platform
                                            port:nil
                                      showHidden:NO
                                 modelController:editor.modelController];
  // E3: Component P2 shows up in picker
  XCTAssertEqual(foundPatches.count, 1, @"Should have found one main patch named P2");

  DEPatchContainer *mainP2 = [editor.modelController.composition
    documentComponentWithPrototype:foundPatches.firstObject.libraryInfo.prototype ?: @""];
  XCTAssertNotNil(mainP2, @"The main patch wasn't found");
  XCTAssertEqualObjects(mainP2.name, @"P2", @"main of P2 should be named P2");
  // E4: Main component cannot contain layers
  XCTAssertEqual(mainP2.type, DEPatchTypeNormal, @"P2 main should not be a layer type");

  // E2: Instance is on the patch graph, connected to splitters C D
  DEPatchInstance *instanceP2 = [editor.modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.prototype isEqualToString:mainP2.prototype];
    }];
  XCTAssertNotNil(instanceP2, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceP2.name, @"P2", @"instance of P2 should be named P2");

  // The instance should be selected
  XCTAssertEqual(editor.focus.selectedPatch, instanceP2.identifier, @"Instance should be selected");
  XCTAssertEqual(editor.focus.responder, DEEditorResponderPatchEditor, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetPatch, @"Wrong focus target");

  // Splitter A and Splitter B got new IDs. We need to find them. The output connection should have resulted in a
  // new group output which was conveniently named C because it was connected to a patch named C
  DEPatchInstance *splitterAInMain =
    [mainP2.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.name isEqualToString:@"A"] && [obj.prototype isEqualToString:DEPatchPrototypeSplitter];
    }];
  XCTAssertNotNil(splitterAInMain, @"Patch wasn't found in the new main component");

  DEPatchInstance *splitterBInMain =
    [mainP2.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.name isEqualToString:@"B"] && [obj.prototype isEqualToString:DEPatchPrototypeSplitter];
    }];
  XCTAssertNotNil(splitterBInMain, @"Patch wasn't found in the new main component");

  DEPatchInstance *outputBInMain =
    [mainP2.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.name isEqualToString:@"B"] && [obj.prototype isEqualToString:DEPatchPrototypeGroupOutput];
    }];
  XCTAssertNotNil(outputBInMain, @"Patch wasn't found in the new main component");

  DTComposition d =
    DTComposition(75121)
      .mainComponent(DTMainComponent("P2")
                       .child(DTSplitter(Type::FLOAT, "A", splitterAInMain.identifier).input(Value(80.0)))
                       .child(DTSplitter(Type::FLOAT, "B", splitterBInMain.identifier))
                       .output((DTPort) {.name = "B", .type = Type::FLOAT, .groupPatchID = outputBInMain.identifier})
                       .connect({.from = {.patch = splitterAInMain.identifier, .tag = DESplitterPortTagResult},
                                 .to = {.patch = splitterBInMain.identifier, .tag = DESplitterPortTagInput}})
                       .connect({.from = {.patch = splitterBInMain.identifier, .tag = DESplitterPortTagResult},
                                 .to = {.patch = outputBInMain.identifier, .tag = DESplitterPortTagInput}}))
      .child(DTPatchComponentInstance("P2", instanceP2.identifier))
      .child(DTSplitter(Type::FLOAT, "C", splitterC))
      .child(DTSplitter(Type::FLOAT, "D", splitterD))
      .connect({.from = {.patch = instanceP2.identifier, .port = "B"},
                .to = {.patch = splitterC, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = splitterC, .tag = DESplitterPortTagResult},
                .to = {.patch = splitterD, .tag = DESplitterPortTagInput}});

  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // Step 7-8 and E6, E7 are about entering the component and trying to switch to Canvas, which aren't tested here

  // 9. Undo
  [editor.undoManager undo];

  // E9: P2 goes away and the original splitters come back. Verified by checking the original composition
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  // E10: The original splitters should be selected
  DEEditorFocus *selectedSplittersFocus = [DEEditorFocus graphPatches:@[ @(splitterA), @(splitterB) ]];
  XCTAssertEqualObjects(editor.focus, selectedSplittersFocus, @"Splitter A and Splitter B should be selected again");

  // 10. Redo
  [editor.undoManager redo];

  // E11 and E12: Goes back to state before undo, verified by checking expected composition.
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  XCTAssertEqual(editor.focus.selectedPatch, instanceP2.identifier, @"P2 instance should be selected");
}

// MARK: Test 100-7
- (void)test_creatingAPatchComponent_selectingPatchesWithOnlyInputs
{
  // 0. Create the initial data
  const DEIdentifier splitterA = 107606;
  const DEIdentifier splitterB = 733630;
  const DEIdentifier splitterC = 154410;
  const DEIdentifier splitterD = 235434;
  const DEFloat firstSplitterInputValue = 80.0;

  DTComposition c = DTComposition(75121)
                      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(firstSplitterInputValue)))
                      .child(DTSplitter(Type::FLOAT, "B", splitterB))
                      .child(DTSplitter(Type::FLOAT, "C", splitterC))
                      .child(DTSplitter(Type::FLOAT, "D", splitterD))
                      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterB, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterC, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = splitterC, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterD, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1-4. Select splitter C and D.
  [editor setFocus:[DEEditorFocus graphPatches:@[ @(splitterC), @(splitterD) ]]];

  // P3 is available for component name.
  XCTAssertTrue([editor.modelController.composition componentNameIsAvailable:@"P3" patchType:DEPatchTypeLayer],
                @"P3 is available");

  // 5. Group into component named P3
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"P3"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");
  [testEditor evaluateAndWaitEditorUpdate:self];

  // 6. Check the library for P3
  NSArray<DEPatchLibraryMain *> *foundPatches =
    [testEditor.patchLibrary patchInfosForSearch:@"P3"
                                        withType:DEPatchTypeNormal
                                        platform:editor.modelController.device.platform
                                            port:nil
                                      showHidden:NO
                                 modelController:editor.modelController];
  // E2: P3 component is in the library
  XCTAssertEqual(foundPatches.count, 1, @"Should have found one main patch named P3");

  DEPatchContainer *mainP3 = [editor.modelController.composition
    documentComponentWithPrototype:foundPatches.firstObject.libraryInfo.prototype ?: @""];
  XCTAssertNotNil(mainP3, @"The main patch wasn't found");
  XCTAssertEqualObjects(mainP3.name, @"P3", @"main of P3 should be named P3");
  // E4: Main component cannot have layers
  XCTAssertEqual(mainP3.type, DEPatchTypeNormal, @"P3 main should not be a layer type");

  // There is an instance too
  DEPatchInstance *instanceP3 = [editor.modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.prototype isEqualToString:mainP3.prototype];
    }];
  XCTAssertNotNil(instanceP3, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceP3.name, @"P3", @"instance of P3 should be named P3");

  // The instance should be selected
  XCTAssertEqual(editor.focus.selectedPatch, instanceP3.identifier, @"Instance should be selected");
  XCTAssertEqual(editor.focus.responder, DEEditorResponderPatchEditor, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetPatch, @"Wrong focus target");

  // Splitter A and Splitter B got new IDs. We need to find them. The output connection should have resulted in a
  // new group output which was conveniently named C because it was connected to a patch named C
  DEPatchInstance *splitterCInMain =
    [mainP3.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.name isEqualToString:@"C"] && [obj.prototype isEqualToString:DEPatchPrototypeSplitter];
    }];
  XCTAssertNotNil(splitterCInMain, @"Patch wasn't found in the new main component");

  DEPatchInstance *splitterDInMain =
    [mainP3.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.name isEqualToString:@"D"] && [obj.prototype isEqualToString:DEPatchPrototypeSplitter];
    }];
  XCTAssertNotNil(splitterDInMain, @"Patch wasn't found in the new main component");

  DEPatchInstance *inputBInMain =
    [mainP3.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return [obj.name isEqualToString:@"B"] && [obj.prototype isEqualToString:DEPatchPrototypeGroupInput];
    }];
  XCTAssertNotNil(inputBInMain, @"Patch wasn't found in the new main component");

  // E3, E5: The composition has an instance and the new main component is correct
  DTComposition d =
    DTComposition(75121)
      .mainComponent(DTMainComponent("P3")
                       .input((DTPort) {.name = "B", .type = Type::FLOAT, .groupPatchID = inputBInMain.identifier})
                       .child(DTSplitter(Type::FLOAT, "C", splitterCInMain.identifier))
                       .child(DTSplitter(Type::FLOAT, "D", splitterDInMain.identifier))
                       .connect({.from = {.patch = inputBInMain.identifier, .tag = DESplitterPortTagResult},
                                 .to = {.patch = splitterCInMain.identifier, .tag = DESplitterPortTagInput}})
                       .connect({.from = {.patch = splitterCInMain.identifier, .tag = DESplitterPortTagResult},
                                 .to = {.patch = splitterDInMain.identifier, .tag = DESplitterPortTagInput}}))
      .child(DTPatchComponentInstance("P3", instanceP3.identifier))
      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(firstSplitterInputValue)))
      .child(DTSplitter(Type::FLOAT, "B", splitterB))
      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                .to = {.patch = splitterB, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = splitterB, .tag = DESplitterPortTagResult},
                .to = {.patch = instanceP3.identifier, .port = "B"}});

  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // 7. Enter P3 instance
  [editor editMainComponentAndPushOnStack:mainP3 observingInstance:instanceP3.identifier];

  // Not applicable: E5 that the inspector is empty

  // make sure to evaluate after entering the component, so we can get the values from engine.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E6: The patch graph shows the values from the connections. Check this by checking the last splitter
  DEValue *valueOutSplitterD =
    [editor.modelController.portValuesManager readValueForPort:splitterDInMain.outputs.firstObject
                                                       ofPatch:splitterDInMain];
  XCTAssertEqualObjects(
    valueOutSplitterD, [DEValue valueWithFloat:firstSplitterInputValue], @"Value in component wasn't correct");

  // 8. Go back
  [editor exitComponent];

  // 9. Undo
  [editor.undoManager undo];

  // E9: P3 goes away and the original splitters come back. Verified by checking the original composition
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  // E10: The original splitters should be selected
  DEEditorFocus *selectedSplittersFocus = [DEEditorFocus graphPatches:@[ @(splitterC), @(splitterD) ]];
  XCTAssertEqualObjects(editor.focus, selectedSplittersFocus, @"Splitter A and Splitter B should be selected again");

  // 10. Redo
  [editor.undoManager redo];

  // E11 E12: Goes back to state before undo, verified by checking expected composition.
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
  XCTAssertEqual(editor.focus.selectedPatch, instanceP3.identifier, @"P3 instance should be selected");
}

// This test tries to create a component out of a layer that has output bindings connected.
// Unlike inputs that there can only be 1 unique binding, for outputs we can have multiple output bindings
// The important piece to check here is that all of them are still the same Output and when creating a component it should be like that.
- (void)test_creatingLayerComponentWithBindingOutputs
{
  const DEIdentifier videoLayerID = DEIdentifierCreate();
  constexpr uint PortNumber = 3;
  static constexpr std::array<DEIdentifier, PortNumber> splitterIDs = {107606, 107607, 107608};

  DTComposition c = DTComposition()
                      .child(DTGenericLayer(DEPatchPrototypeVideoLayer, videoLayerID))
                      .child(DTSplitter(Type::FLOAT, "A", splitterIDs[0]))
                      .child(DTSplitter(Type::FLOAT, "B", splitterIDs[1]))
                      .child(DTSplitter(Type::FLOAT, "C", splitterIDs[2]));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEInsertionModel *im = [editor rootInsertionModel];

  // 1. - Preparing the data:
  {
    DEBuiltinInstance *videoLayerInstance =
      [editor.modelController.composition.root findPatchWithIdentifier:videoLayerID];

    // 1.1 - Create the output bindings
    for (NSUInteger i = 0; i < PortNumber; i++) {
      im = [im addOutputBindingForLayerPort:videoLayerInstance.outputs.firstObject
                               onLayerPatch:videoLayerInstance
                           atInsertionPoint:CGPointZero
                                  withFocus:editor.focus];
    }

    NSArray<DEPatchInstance *> *outputBindings =
      [im.patch.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
        return obj.isLayerOutput;
      }];

    XCTAssertEqual(outputBindings.count, PortNumber);

    // 1.2 - Wire the outputs with the splitters.
    for (NSUInteger i = 0; i < PortNumber; i++) {
      DEPatchInstance *binding = outputBindings[i];
      DEBuiltinInstance *splitter = [editor.modelController.composition.root findPatchWithIdentifier:splitterIDs[i]];
      im = [im addConnectionToPort:[splitter firstVisibleInputPort].identifier
                          fromPort:[binding firstVisibleOutputPort].identifier];
    }

    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
              @"Insertion model failed if it returned false");
  }

  // 2. - Creating the component
  {
    im = [editor rootInsertionModel];

    // 2.1 - Select Video Layer
    [editor setFocus:[DEEditorFocus layerPatches:@[ @(videoLayerID) ]]];

    DEEditorConnectionManager *manager =
      [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

    im = [im createComponentWithName:@"Component"
                 withSelectedPatches:editor.focus.selectedPatches
                          portValues:editor.modelController.portValuesManager.staticPortValues
                              device:editor.modelController.device
                        patchLibrary:testEditor.patchLibrary
                   connectionManager:manager
                        bindingState:testEditor.bindingsState
                   rendererInspector:testEditor.rendererInspector
                          mainLookup:editor.modelController.mainLookup
                        patchLayouts:nil
            patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
              @"Insertion model failed if it returned false");
  }

  // 3. - Check the results.
  {
    NSArray<DEPatchLibraryMain *> *foundPatches =
      [testEditor.patchLibrary patchInfosForSearch:@"Component"
                                          withType:DEPatchTypeLayer
                                          platform:editor.modelController.device.platform
                                              port:nil
                                        showHidden:NO
                                   modelController:editor.modelController];

    // 3.1 - The component exists.
    DEPatchContainer *component = [editor.modelController.composition
      documentComponentWithPrototype:foundPatches.firstObject.libraryInfo.prototype ?: @""];
    XCTAssertNotNil(component, @"The component wasn't found");

    // 3.2 - There should only be 1 output
    XCTAssertEqual(component.outputs.count, 1);

    auto bindings =
      [editor.modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
        return obj.isLayerOutput;
      }];

    // 3.3 - The output bindings should still exist at the root level for the new component.
    XCTAssertEqual(bindings.count, PortNumber);
  }
}

/// This tests creates a component that has a patch with a reference to a layer not included in the selection.
/// the result should be that the component created must receive this outside layer as an input.
- (void)test_creatingLayerComponentWithOutsideLayerReference
{
  const DEIdentifier outerRectangle = DEIdentifierCreate();
  const DEIdentifier innerRectangle = DEIdentifierCreate();
  const DEIdentifier splitter = DEIdentifierCreate();
  const DEIdentifier binding = DEIdentifierCreate();
  const DEIdentifier interaction = DEIdentifierCreate();
  const DEIdentifier group = DEIdentifierCreate();

  DTComposition c =
    DTComposition()
      .child(DTRectangle(outerRectangle))
      .child(DTGroup(group).child(DTRectangle(innerRectangle)))
      .child(DTBinding({.patch = innerRectangle, .tag = DELayerPortTag::Scale}, binding))
      .child(DTSplitter(Type::FLOAT, "splitter", splitter))
      .child(
        DTBuiltinPatch(Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), interaction)
          .input("Layer", Value(Unstructured(outerRectangle)))) // Set the interaction patch to use the outer layer.
      .connect({.from = {.patch = interaction, .tag = DEInteractionPortTagDown},
                .to = {.patch = splitter, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = splitter, .tag = DESplitterPortTagResult},
                .to = {.patch = binding, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Select the group + all patches to create a component.
  DEEditorFocus *focusForGrouping = [DEEditorFocus graphPatches:@[ @(group), @(splitter), @(binding), @(interaction) ]];
  [editor setFocus:focusForGrouping];

  // Group into component named
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"component"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Check the component is now selected.
  DEComponentInstance *instanceComponent =
    [editor.modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];

  XCTAssertNotNil(instanceComponent, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceComponent.name, @"component");

  auto outsideLayerPort = [instanceComponent.inputs
    de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      return obj.isLayerID;
    }];
  XCTAssertNotNil(outsideLayerPort, @"there has to be 1 port for the outside layer");

  // Check the value of the port is the outer layer.
  DEValue *portValue = [testEditor valueForPort:outsideLayerPort ofPatch:instanceComponent];
  XCTAssertNotNil(portValue, @"there has to be 1 port for the outside layer");
  XCTAssertEqual(portValue.identifierValue, outerRectangle, @"The value of the port should be the outer layer");
}

/// This tests creates a component out of a group layer that contains several layers and patches related to those layers
/// the result should be that the component created must include everything needed to work correctly.
- (void)test_creatingLayerComponentWithSmartSelection
{
  using namespace diamond::engine;

  const DEIdentifier artboard = DEIdentifierCreate();
  const DEIdentifier rectangle = DEIdentifierCreate();
  const DEIdentifier textLayer = DEIdentifierCreate();
  const DEIdentifier group = DEIdentifierCreate();
  const DEIdentifier splitterInteraction = DEIdentifierCreate();
  const DEIdentifier splitterConvertPos = DEIdentifierCreate();
  const DEIdentifier bindingRectangle = DEIdentifierCreate();
  const DEIdentifier bindingTextLayer = DEIdentifierCreate();
  const DEIdentifier interaction = DEIdentifierCreate();
  const DEIdentifier convertPosition = DEIdentifierCreate();
  const DEIdentifier layerInfo = DEIdentifierCreate();

  DTComposition c =
    DTComposition()
      .child(DTScreen(artboard).child(DTGroup(group).child(DTText(textLayer)).child(DTRectangle(rectangle))))
      .child(DTBinding({.patch = rectangle, .tag = DELayerPortTag::Scale}, bindingRectangle))
      .child(DTBinding({.patch = textLayer, .tag = DELayerPortTag::Text}, bindingTextLayer))
      .child(DTSplitter(Type::FLOAT, "splitter", splitterInteraction))
      .child(DTSplitter(Type::VEC2, "splitter", splitterConvertPos))
      .child(DTBuiltinPatch(Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), interaction)
               .input("Layer", Value(Unstructured(rectangle))))
      .child(DTBuiltinPatch(Type::FLOAT, "Layer Info", diamond::fromNSString(DEPatchPrototypeLayerInfo), layerInfo)
               .input("Layer", Value(Unstructured(group))))
      .child(DTBuiltinPatch(Type::FLOAT, "Convert Position", "builtin.layer.convertPosition", convertPosition)
               .input(ConvertPositionPatch::Ports::FromParentLayerID, Value(Unstructured(textLayer)))
               .input(ConvertPositionPatch::Ports::ToParentLayerID, Value(Unstructured(artboard))))
      .connect({.from = {.patch = interaction, .tag = DEInteractionPortTagDown},
                .to = {.patch = splitterInteraction, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = splitterInteraction, .tag = DESplitterPortTagResult},
                .to = {.patch = bindingRectangle, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = convertPosition, .tag = ConvertPositionPatch::Ports::ConvertedPosition},
                .to = {.patch = splitterConvertPos, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = layerInfo, .tag = diamond::engine::LayerPorts::LayerInfoOutputPortTags::LayerSize},
                .to = {.patch = bindingTextLayer, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Just select the group.
  DEEditorFocus *focusForGrouping = [DEEditorFocus graphPatches:@[ @(group) ]];
  [editor setFocus:focusForGrouping];

  // Group into component named
  DEInsertionModel *im = [editor rootInsertionModel];

  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];

  im = [im createComponentWithName:@"mainGroup"
               withSelectedPatches:editor.focus.selectedPatches
                        portValues:editor.modelController.portValuesManager.staticPortValues
                            device:editor.modelController.device
                      patchLibrary:testEditor.patchLibrary
                 connectionManager:manager
                      bindingState:testEditor.bindingsState
                 rendererInspector:testEditor.rendererInspector
                        mainLookup:editor.modelController.mainLookup
                      patchLayouts:nil
          patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Check the component is now selected.
  DEComponentInstance *instanceComponent =
    [editor.modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];

  XCTAssertNotNil(instanceComponent, @"selected patch should exist on the current container (root)");
  XCTAssertEqualObjects(instanceComponent.name, @"mainGroup");

  auto outsideLayerPort = [instanceComponent.inputs
    de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      return obj.isLayerID;
    }];
  XCTAssertNotNil(outsideLayerPort, @"there has to be 1 port for the outside layer");

  auto scaleInputPort = [instanceComponent.inputs
    de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      return [obj.name isEqualToString:@"Scale"];
    }];
  XCTAssertNotNil(scaleInputPort, @"there has to be 1 port for the scale binding");

  // There has to be two outputs too
  XCTAssertEqual(instanceComponent.outputs.count, 2);

  // Now let's check inside the component if we have an Interaction, Layer Info and Convert Position Patch
  DEComponent *mainGroup =
    [editor.modelController.composition documentComponentWithPrototype:instanceComponent.prototype];

  auto allInteractionPatches = [mainGroup.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
    return [obj.prototype isEqualToString:DEPatchPrototypeInteraction];
  }];
  XCTAssertEqual(allInteractionPatches.count, 1);

  auto allLayerInfoPatches = [mainGroup.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
    return [obj.prototype isEqualToString:DEPatchPrototypeLayerInfo];
  }];
  XCTAssertEqual(allLayerInfoPatches.count, 1);

  auto allConvertPosPatches = [mainGroup.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
    return [obj.prototype isEqualToString:@"builtin.layer.convertPosition"];
  }];
  XCTAssertEqual(allConvertPosPatches.count, 1);
}

@end
