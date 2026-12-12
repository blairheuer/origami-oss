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

#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchAndValuesModel.h>

using namespace diamond::engine;

@interface DeletingDocumentComponentMainTests : XCTestCase
@end

@implementation DeletingDocumentComponentMainTests

// MARK: Test 108-2
- (void)test_deletingAMainComponent_withInstancesInAnArtboard_andInOtherComponents
{
  // 0. Create the initial data. The main components are Egg and Pan (with Eggs inside it).
  // The root's screen has a Pan instance and a single Egg instance as well
  DTComposition initialComposition =
    DTComposition(100)
      .mainComponent(
        DTBasicLayerComponent("Pan", 200, 201)
          .sublayer(
            DTGroup(202)
              .size(DTSize(192.00, 192.00))
              .child(DTLayerComponentInstance("Egg", 23111).transform({.scale = 4}).position(DTAbsolute(91.00, 78.00)))
              .child(DTLayerComponentInstance("Egg", 23222).position(DTAbsolute(23.45, 26.85)))
              .child(DTRectangle(203).position(DTAbsolute(8.00, 11.00)).size(DTSize(175.00, 169.00)))
              .child(DTRectangle(204).size(DTSize(192.00, 192.00))))
          .sublayer(DTRectangle(205).size(DTSize(125.00, 20.00))))
      .mainComponent(
        DTBasicLayerComponent("Egg", 300, 301)
          .sublayer(DTRectangle(302).position(DTAbsolute(28.00, 27.00)).size(DTSize(29.00, 30.00)))
          .sublayer(DTRectangle(303).size(DTSize(56.00, 60.00)))
          // Here we are publishing an input which is bound internally to one component (the z component) of a layer's Rotation port
          // HACK: We tagged this "scale" even though it is rotation, so that we can write to this using the scale tag on each instance
          .input({.name = "ZRotation", .tag = DELayerPortTag::Scale}, Value(0)) // Name this "ZRotation"
          .connect({
            .from = {.patch = 300, .port = "ZRotation"},
            .to = {.patch = 301, .port = "Rotation", .componentIndex = 2},
          }))
      .child(DTScreen(101)
               .child(DTLayerComponentInstance("Egg", 130).transform({.scale = 44}).position(DTAbsolute(5, 10)))
               .child(DTLayerComponentInstance("Pan", 120).position(DTAbsolute(31.50, 285.00))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:initialComposition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. Select the Eggs main component
  DECanvasStateModel *eggCanvasStateModel = [editor.modelController.composition findCanvasState:300];
  XCTAssertNotNil(eggCanvasStateModel, @"Couldn't find canvasStateModel for main component");

  DEEditorFocus *eggMainFocus = [DEEditorFocus canvasState:eggCanvasStateModel.stateID
                                                   patchID:eggCanvasStateModel.patchID];
  editor.focus = eggMainFocus;

  // E1 and E2 deal with the blue selection rectangles showing up in Canvas, which we can't test here

  // Test that the Egg component is in the library
  NSArray<DEPatchLibraryMain *> *foundPatches =
    [testEditor.patchLibrary patchInfosForSearch:@"Egg"
                                        withType:DEPatchTypeLayer
                                        platform:editor.modelController.device.platform
                                            port:nil
                                      showHidden:NO
                                 modelController:editor.modelController];
  XCTAssertEqual(foundPatches.count, 1, @"Search for Egg main component should have found one match");

  // 2. Delete the egg main component
  DEPatchContainer *eggMainComponent = [editor.modelController.composition componentByTestName:@"Egg"];
  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:eggMainComponent]
    insertionModelWithDeletedComponents:[NSSet setWithObject:eggMainComponent.prototype]
                                  focus:[DEEditorFocus layers]];

  XCTAssertTrue([editor insertInsertionModel:im priorityRenderer:nil error:nil],
                @"Insertion model failed if it returned false");

  // Everywhere that there was an egg component we now replace with the actual layers of the egg, which was ungrouped
  DTComposition ungrouped =
    DTComposition(100)
      .mainComponent(
        DTBasicLayerComponent("Pan", 200, 201)
          .sublayer(DTGroup(202)
                      .size(DTSize(192.00, 192.00))
                      .child(DTGroup() // Old Egg 23111
                               .transform({.rotation = 4})
                               .position(DTAbsolute(91.00, 78.00))
                               .child(DTRectangle().position(DTAbsolute(28.00, 27.00)).size(DTSize(29.00, 30.00)))
                               .child(DTRectangle().size(DTSize(56.00, 60.00))))
                      .child(DTGroup() // Old Egg 23222
                               .position(DTAbsolute(23.45, 26.85))
                               .child(DTRectangle().position(DTAbsolute(28.00, 27.00)).size(DTSize(29.00, 30.00)))
                               .child(DTRectangle().size(DTSize(56.00, 60.00))))
                      .child(DTRectangle(203).position(DTAbsolute(8.00, 11.00)).size(DTSize(175.00, 169.00)))
                      .child(DTRectangle(204).size(DTSize(192.00, 192.00))))
          .sublayer(DTRectangle(205).size(DTSize(125.00, 20.00))))
      .child(DTScreen(101)
               .child(DTGroup() // Old Egg 130
                        .position(DTAbsolute(5, 10))
                        .transform({.rotation = 44})
                        .child(DTRectangle().position(DTAbsolute(28.00, 27.00)).size(DTSize(29.00, 30.00)))
                        .child(DTRectangle().size(DTSize(56.00, 60.00))))
               .child(DTLayerComponentInstance("Pan", 120).position(DTAbsolute(31.50, 285.00))));

  // E3 is to check that the Egg main component no longer shows in Canvas. We can kind of check this by seeing that it has no CanvasState
  XCTAssertNil([editor.modelController.composition findCanvasState:300],
               @"The Egg main component should no longer have a CanvasState");

  // Also check that the Egg main component is no longer in the patch library
  foundPatches = [testEditor.patchLibrary patchInfosForSearch:@"Egg"
                                                     withType:DEPatchTypeLayer
                                                     platform:editor.modelController.device.platform
                                                         port:nil
                                                   showHidden:NO
                                              modelController:editor.modelController];
  XCTAssertEqual(foundPatches.count, 0, @"Search for Egg main component should have found zero matches");

  // Checking the composition equality checks E4, E5, E7, E8, E9
  XCTAssertTrue(ungrouped.equalsComposition(editor.modelController.composition,
                                            editor.modelController.portValuesManager.staticPortValues));

  // Check that the editorFocus is no longer pointing at the main component
  XCTAssertNotEqualObjects(editor.focus, eggMainFocus, @"The focus should no longer be on the deleted main component");

  // 4. Undo
  [editor.undoManager undo];

  // E10 The main component's CanvasState comes back. It isn't re-selected, because we don't change currentContainer for undo and you can't select outside of currentContainer
  XCTAssertNotNil([editor.modelController.composition findCanvasState:300],
                  @"The Egg main component should have a CanvasState again");
  XCTAssertNotEqualObjects(editor.focus, eggMainFocus, @"The focus should no longer be on the deleted main component");

  // The main component is back in the library
  foundPatches = [testEditor.patchLibrary patchInfosForSearch:@"Egg"
                                                     withType:DEPatchTypeLayer
                                                     platform:editor.modelController.device.platform
                                                         port:nil
                                                   showHidden:NO
                                              modelController:editor.modelController];
  XCTAssertEqual(foundPatches.count, 1, @"Search for Egg main component should have found one match");

  // E11, E12, E13, the composition uses egg instances again
  XCTAssertTrue(initialComposition.equalsComposition(editor.modelController.composition,
                                                     editor.modelController.portValuesManager.staticPortValues));

  // 6. Redo
  [editor.undoManager redo];

  // Check the things that we checked when we originally deleted the main component. E14, E15, E16
  XCTAssertNil([editor.modelController.composition findCanvasState:300],
               @"The Egg main component should no longer have a CanvasState");
  XCTAssertTrue(ungrouped.equalsComposition(editor.modelController.composition,
                                            editor.modelController.portValuesManager.staticPortValues));
  XCTAssertNotEqualObjects(editor.focus, eggMainFocus, @"The focus should no longer be on the deleted main component");

  // Also check that the Egg main component is no longer in the patch library
  foundPatches = [testEditor.patchLibrary patchInfosForSearch:@"Egg"
                                                     withType:DEPatchTypeLayer
                                                     platform:editor.modelController.device.platform
                                                         port:nil
                                                   showHidden:NO
                                              modelController:editor.modelController];
  XCTAssertEqual(foundPatches.count, 0, @"Search for Egg main component should have found zero matches");
}

@end
