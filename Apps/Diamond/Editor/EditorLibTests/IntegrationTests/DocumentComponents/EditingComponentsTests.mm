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

#import <ComponentInfoLib/DEComponentPopoverMutationController.h>
#import <ComponentInfoLib/DEEditableComponentWrapper.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+AfterDeletion.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DREditingLayerInfo.h>

using namespace diamond::engine;

@interface EditingComponentsTests : XCTestCase
@end

@implementation EditingComponentsTests

// MARK: Test 101-6
- (void)test_insertingAConnectionInsideAComponent_propagatesTheChanges
{
  // The real test changes color, but here we change size so we can use
  // the renderer information to confirm it more easily.
  const CGSize initialSize = {50., 50.};
  const CGSize updatedSize = {75., 75.};

  const DEIdentifier mainID = 415820;
  const DEIdentifier bomb1 = 139334;
  const DEIdentifier bomb2 = 543706;
  const DEIdentifier bomb3 = 926294;
  const DEIdentifier bomb4 = 138980;

  const DEIdentifier bombRect = 772875;
  const DEIdentifier splitterID = 843924;
  const DEIdentifier bindingID = 287347;

  const auto bombMap1 = DEIdentifierMapForCopyingMainComponentToInstance(bomb1, mainID);
  const auto bombMap2 = DEIdentifierMapForCopyingMainComponentToInstance(bomb2, mainID);
  const auto bombMap3 = DEIdentifierMapForCopyingMainComponentToInstance(bomb3, mainID);
  const auto bombMap4 = DEIdentifierMapForCopyingMainComponentToInstance(bomb4, mainID);

  // 0. Create Initial data.
  DTComposition c = DTComposition(751215)
                      .mainComponent(DTBasicLayerComponent("Bomb", mainID, 771635)
                                       .size(DTSize(100., 100.))
                                       .sublayer(DTRectangle(bombRect).position(DTAbsolute(0., 0.)))
                                       .child(DTBinding({.patch = bombRect, .port = "Size"}, bindingID)
                                                .input((FloatVec2) {initialSize.width, initialSize.height}))
                                       .child(DTSplitter(Type::VEC2, "Custom Size", splitterID)
                                                .input((FloatVec2) {updatedSize.width, updatedSize.height})))
                      .child(DTScreen(868573)
                               .child(DTLayerComponentInstance("Bomb", bomb1).position(DTAbsolute(0., 0.)))
                               .child(DTLayerComponentInstance("Bomb", bomb2).position(DTAbsolute(0., 100.)))
                               .child(DTLayerComponentInstance("Bomb", bomb3).position(DTAbsolute(0., 200.)))
                               .child(DTLayerComponentInstance("Bomb", bomb4).position(DTAbsolute(0., 300.))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  BOOL (^equalSizeForLayer)(CGSize, DEIdentifier) = ^BOOL(CGSize size, DEIdentifier identifier) {
    DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
    const CGSize layerSize = layerInfo.boundingRectInRoot.size;
    BOOL isEqual = CGSizeEqualToSize(size, layerSize);
    if (!isEqual) {
      NSLog(@"%@ differs from %@", NSStringFromSize(size), NSStringFromSize(layerSize));
    }
    return isEqual;
  };

  // 1. There are four instances of bomb
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Confirm that they are all the same initial size because they are unchanged.
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap1(bombRect)));
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap2(bombRect)));
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap3(bombRect)));
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap4(bombRect)));

  DEPatchContainer *mainBombComponent = [editor.modelController.composition componentByTestName:@"Bomb"];

  // 2. Enter main
  [testEditor.editor editMainComponentAndPushOnStack:mainBombComponent observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // 3. Does not exist in actual test.

  // 4. Add connection from custom size splitter to size binding.
  DEPatchInstance *splitter = [testEditor.currentContainer findPatchWithIdentifier:splitterID];
  XCTAssertNotNil(splitter, @"Could not find the splitter patch.");
  DEPatchInstance *binding = [testEditor.currentContainer findPatchWithIdentifier:bindingID];
  XCTAssertNotNil(binding, @"Could not find the binding patch.");

  DEConnectionModel *connection = [[DEConnectionModel alloc] initWithFromPort:splitter.firstOutputPortID
                                                                    fromPatch:splitter.identifier
                                                                       toPort:binding.firstInputPortID
                                                                      toPatch:binding.identifier];

  auto *newCurrent = [testEditor.currentContainer modelByAddingConnection:connection];
  DEInsertionModel *im = [editor.currentContainerInsertionModel insertionModelWithPatch:newCurrent];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // 5. Go back.
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E1:
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap1(bombRect)));
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap2(bombRect)));
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap3(bombRect)));
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap4(bombRect)));

  // E2: Does not exist in actual test.

  // 5 (repeated in actual test). Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E3. Bombs go back to original size.
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap1(bombRect)));
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap2(bombRect)));
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap3(bombRect)));
  XCTAssertTrue(equalSizeForLayer(initialSize, bombMap4(bombRect)));

  // 6. Redo
  [editor.modelController.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E4. Bombs go back to updated size.
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap1(bombRect)));
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap2(bombRect)));
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap3(bombRect)));
  XCTAssertTrue(equalSizeForLayer(updatedSize, bombMap4(bombRect)));
}

// MARK: Test 101-11
- (void)test_deletingTheInputPortOfAComponent_propagatesTheChanges_andDeletesExisting_Bindings
{
  const DEIdentifier mainID = 415820;
  const DEIdentifier candle1 = 139334;
  const DEIdentifier candle2 = 543706;
  const DEIdentifier candle3 = 926294;
  const DEIdentifier candle4 = 138980;

  const DEIdentifier flameRect = 772875;

  const auto candleMap1 = DEIdentifierMapForCopyingMainComponentToInstance(candle1, mainID);
  const auto candleMap2 = DEIdentifierMapForCopyingMainComponentToInstance(candle2, mainID);
  const auto candleMap3 = DEIdentifierMapForCopyingMainComponentToInstance(candle3, mainID);
  const auto candleMap4 = DEIdentifierMapForCopyingMainComponentToInstance(candle4, mainID);

  // 0. Create Initial data.
  DTComposition c =
    DTComposition(751215)
      .mainComponent(
        DTBasicLayerComponent("Candle", 415820, 771635)
          .sublayer(DTRectangle(flameRect).position(DTAbsolute(18.00, 0.00)).size(DTSize(16.00, 34.00)))
          .sublayer(DTRectangle(181109).position(DTAbsolute(0.00, 34.00)).size(DTSize(49.00, 120.00)))
          .size(DTSize(49.00, 154.00))
          .input({.name = "Scale", .tag = DELayerPortTag::Scale, .type = Type::FLOAT}, (Value)1.0)
          .child(DTBinding({.patch = flameRect, .port = "Scale"}, 500))
          .connect({.from = {.patch = 415820, .port = "Scale"}, .to = {.patch = 500, .tag = DESplitterPortTagInput}}))
      .child(DTScreen(868573)
               .child(DTLayerComponentInstance("Candle", candle1).position(DTAbsolute(282.00, 149.00)))
               .child(DTLayerComponentInstance("Candle", candle2).position(DTAbsolute(201.00, 149.00)))
               .child(DTLayerComponentInstance("Candle", candle3).position(DTAbsolute(123.00, 149.00)))
               .child(DTLayerComponentInstance("Candle", candle4).position(DTAbsolute(44.00, 149.00))))
      .child(DTBinding({.patch = candle1, .port = "Scale"}, 100).input(Value(1.0)))
      .child(DTBinding({.patch = candle2, .port = "Scale"}, 200).input(Value(0.5)))
      .child(DTBinding({.patch = candle3, .port = "Scale"}, 300).input(Value(2.0)))
      .child(DTBinding({.patch = candle4, .port = "Scale"}, 400).input(Value(3.0)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1 There are four instances of candle
  // We'll check it visually to see they all have different "flames".

  // step into the renderer before querying it.
  [testEditor evaluateAndWaitEditorUpdate:self];

  BOOL (^equalRectForLayer)(CGRect, DEIdentifier) = ^BOOL(CGRect rect, DEIdentifier identifier) {
    DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
    BOOL isEqual = CGRectEqualToRect(rect, layerInfo.boundingRectInRoot);
    if (!isEqual) {
      NSLog(@"%@ differs from %@", NSStringFromRect(rect), NSStringFromRect(layerInfo.boundingRectInRoot));
    }
    return isEqual;
  };

  // In this case our flame is the size based on scale {16, 34} with scales:
  // 1, 0.5, 2, 3
  const CGRect initialBoundingRects[] = {
    {{300, 149}, {16, 34}}, {{223, 157.5}, {8, 17}}, {{133, 132}, {32, 68}}, {{46, 115}, {48, 102}}};

  XCTAssertTrue(equalRectForLayer(initialBoundingRects[0], candleMap1(flameRect)));
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[1], candleMap2(flameRect)));
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[2], candleMap3(flameRect)));
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[3], candleMap4(flameRect)));

  DEPatchContainer *mainCandleComponent = [editor.modelController.composition componentByTestName:@"Candle"];

  // 2. Enter candle 2
  [testEditor.editor editMainComponentAndPushOnStack:mainCandleComponent observingInstance:candle2];

  // make sure to evaluate after entering the component, so we can get the values from engine.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // 3 select the input port.
  DEPatchInstance *purplePatch =
    [testEditor.currentContainer findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch) {
      return (subpatch.isGroupInput && [subpatch.name isEqualToString:@"Scale"]);
    }];

  XCTAssertNotNil(purplePatch, @"Error, couldn't find the purple patch");

  [editor setFocus:[DEEditorFocus graphPatch:purplePatch.identifier]];

  // 4. Delete the patch
  NSSet<NSNumber *> *deletedPatchIDsSet = nil;
  auto *newCurrent = [testEditor.currentContainer modelByDeletingPatchesWithIdentifiers:editor.focus.selectedPatches
                                                                  outDeletedIdentifiers:&deletedPatchIDsSet];

  DEEditorFocus *focusAfterDelete = [editor.focus findFocusAfterDeletingPatches:deletedPatchIDsSet.allObjects
                                                             inCurrentContainer:testEditor.currentContainer];
  DEInsertionModel *im = [[editor.currentContainerInsertionModel insertionModelWithPatch:newCurrent]
    insertionModelWithFocus:focusAfterDelete];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Focus should be the input port of the binding in the patch graph.
  XCTAssertEqual(editor.focus.responder, DEEditorResponderPatchEditor, @"Wrong focus responder");
  XCTAssertEqual(editor.focus.target, DEEditorFocusTargetInputPortDot, @"Wrong focus target");

  // 5. Go back.
  [testEditor.editor exitComponent];

  // evaluate again after changing the currentContainer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E1 Skipped.

  // E2. All candles look the same.

  // Size of candle 2 was {8, 17} and Y pos 157.5
  // since we inspected that instance, the end value for all candles should be that.
  const CGRect finalBoundingRects[] = {
    {{304, 157.5}, {8, 17}},
    {{223, 157.5}, {8, 17}},
    {{145, 157.5}, {8, 17}},
    {{66, 157.5}, {8, 17}},
  };

  XCTAssertTrue(equalRectForLayer(finalBoundingRects[0], candleMap1(flameRect)));
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[1], candleMap2(flameRect)));
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[2], candleMap3(flameRect)));
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[3], candleMap4(flameRect)));

  DTComposition d =
    DTComposition(751215)
      .mainComponent(DTBasicLayerComponent("Candle", 415820, 771635)
                       .sublayer(DTRectangle(flameRect).position(DTAbsolute(18.00, 0.00)).size(DTSize(16.00, 34.00)))
                       .sublayer(DTRectangle(181109).position(DTAbsolute(0.00, 34.00)).size(DTSize(49.00, 120.00)))
                       .size(DTSize(49.00, 154.00))
                       .child(DTBinding({.patch = flameRect, .port = "Scale"}, 500)))
      .child(DTScreen(868573)
               .child(DTLayerComponentInstance("Candle", candle1).position(DTAbsolute(282.00, 149.00)))
               .child(DTLayerComponentInstance("Candle", candle2).position(DTAbsolute(201.00, 149.00)))
               .child(DTLayerComponentInstance("Candle", candle3).position(DTAbsolute(123.00, 149.00)))
               .child(DTLayerComponentInstance("Candle", candle4).position(DTAbsolute(44.00, 149.00))));

  // 8. Select candle 3
  [editor setFocus:[DEEditorFocus layerPatch:candle3]];

  // E2 the bindings have disappeared
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // E3 no Scale port
  XCTAssertTrue([testEditor.currentContainer findPatchWithIdentifier:candle3].inputs.count == 4);

  // 9. Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E4. candle 3 remains selected.
  XCTAssertEqual(editor.focus.selectedPatch, candle3, @"candle3 should be selected");

  // E5. Flames get different sizes again.
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[0], candleMap1(flameRect)));
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[1], candleMap2(flameRect)));
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[2], candleMap3(flameRect)));
  XCTAssertTrue(equalRectForLayer(initialBoundingRects[3], candleMap4(flameRect)));

  // E6 & E7 Bindings come back, Scale port is back
  XCTAssertTrue([testEditor.currentContainer findPatchWithIdentifier:candle3].inputs.count == 5);
  XCTAssertTrue(c.equalsComposition(editor.modelController.composition, editor.modelController.portValues));

  // 10. Redo
  [editor.modelController.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E9. Candle 3 remains selected
  XCTAssertEqual(editor.focus.selectedPatch, candle3, @"candle3 should be selected");

  // E10. Flames get the same size again.
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[0], candleMap1(flameRect)));
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[1], candleMap2(flameRect)));
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[2], candleMap3(flameRect)));
  XCTAssertTrue(equalRectForLayer(finalBoundingRects[3], candleMap4(flameRect)));

  // E11 Bindings are gone.
  XCTAssertTrue(d.equalsComposition(editor.modelController.composition, editor.modelController.portValues));
}

// MARK: Test 101-16
- (void)test_renamingThePortOfALayerComponent_updatesBindingsInThePatchGraph
{
  DEIdentifier mainID = 129252;
  DEIdentifier C16_1 = 107606;
  DEIdentifier C16_2 = 733630;
  DEIdentifier C16_3 = 154410;
  DEIdentifier bindedRect = 235434;
  DEIdentifier thirdRect = 105674;

  DEIdentifier bindingID1 = 4001;
  DEIdentifier bindingID2 = 4021;

  const auto c16Map1 = DEIdentifierMapForCopyingMainComponentToInstance(C16_1, mainID);
  const auto c16Map2 = DEIdentifierMapForCopyingMainComponentToInstance(C16_2, mainID);
  const auto c16Map3 = DEIdentifierMapForCopyingMainComponentToInstance(C16_3, mainID);

  DTComposition c =
    DTComposition(751215)
      .mainComponent(
        DTBasicLayerComponent("C16", mainID, 132170)
          .sublayer(DTRectangle(219386).position(DTRelative(0.00, 0.00)).size(DTSize(76.00, DTGrow(90.00))))
          .sublayer(DTRectangle(bindedRect).position(DTRelative(0.00, 90.00)).size(DTSize(76.00, 20.00)))
          .sublayer(
            DTRectangle(thirdRect).position(DTRelative(0.00, 110.00)).size(DTSize(DTGrow(76.00), DTGrow(90.00))))
          .size(DTSize(76.0, 200.))
          .layout({.enable = true})
          .input({.name = "Number", .tag = 5001, .type = Type::FLOAT}, Value(20))
          .connect({
            .from = {.patch = mainID, .port = "Number"},
            .to = {.patch = bindedRect, .port = "Size", .componentIndex = 1},
          }))
      .child(DTScreen(868573)
               .child(DTLayerComponentInstance("C16", C16_1).position(DTAbsolute(219.00, 352.00)))
               .child(DTLayerComponentInstance("C16", C16_2).position(DTAbsolute(79.00, 352.00)))
               .child(DTLayerComponentInstance("C16", C16_3).position(DTAbsolute(79.00, 114.00))))
      .child(DTSplitter(Type::FLOAT, "", 3333).input(Value(80.0)))
      .child(DTBinding({.patch = C16_2, .port = "Number"}, bindingID1))
      .child(DTBinding({.patch = C16_3, .port = "Number"}, bindingID2).input(Value(100.0)))
      .connect({.from = {.patch = 3333, .tag = DESplitterPortTagResult},
                .to = {.patch = bindingID1, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  /*
   Visually there are 3 rectangles, Rect1 and Rect3 have GROW in height
   and binded is the rect which Height is connected to the input of the component.

   +------+
   |      |
   |Rect1 |
   |      |
   +------+
   |binded|
   +------+
   |      |
   |Rect3 |
   |      |
   +------+

   To verify the visual values from renderer we're going to query the size of Rect3 in this test.
   */

  // step into the renderer before querying it.
  [testEditor evaluateAndWaitEditorUpdate:self];

  BOOL (^equalSizeForLayer)(CGSize, DEIdentifier) = ^BOOL(CGSize size, DEIdentifier identifier) {
    DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
    BOOL isEqual = CGSizeEqualToSize(size, layerInfo.boundingRectInRoot.size);
    if (!isEqual) {
      NSLog(@"%@ differs from %@", NSStringFromSize(size), NSStringFromSize(layerInfo.boundingRectInRoot.size));
    }
    return isEqual;
  };

  // In this case our rect3 height would be given by the height of binded rect, width should stay the same:
  const CGSize initialSizes[] = {
    {76, 90},
    {76, 60},
    {76, 50},
  };

  // 1. There are 3 instances of C16
  XCTAssertTrue(equalSizeForLayer(initialSizes[0], c16Map1(thirdRect)));
  XCTAssertTrue(equalSizeForLayer(initialSizes[1], c16Map2(thirdRect)));
  XCTAssertTrue(equalSizeForLayer(initialSizes[2], c16Map3(thirdRect)));

  NSString *const strNumber = @"Number";
  NSString *const strSeparator = @"Separator";

  // 2. Reveal the patch graph and find the binding patches
  {
    // We need to make sure the binding patches input port are named "Number" at this point.
    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    XCTAssertEqualObjects([bindingPatch1 valuePortForBindingPatchOrCombiner].name, strNumber);
    XCTAssertEqualObjects([bindingPatch2 valuePortForBindingPatchOrCombiner].name, strNumber);
  }

  DEComponent *patchModelMain = [editor.modelController.composition componentByTestName:@"C16"];
  XCTAssertNotNil(patchModelMain, @"main component was not found");

  // 3. Enter one of the instances
  [testEditor.editor editMainComponentAndPushOnStack:patchModelMain observingInstance:C16_1];

  auto mutationController = [[DEComponentPopoverMutationController alloc] initWithComponent:patchModelMain
                                                                                     editor:editor];

  DEPortModel *numberPort = patchModelMain.inputs.lastObject;

  // Confirm the last input in the component is also named "Number"
  XCTAssertEqualObjects(numberPort.name, strNumber);

  // 5. Rename the input port from Numner to Separator
  [mutationController mutatePort:numberPort byUpdatingName:strSeparator];

  DEInsertionModel *im = [mutationController.currentComponent insertionModelFromCurrentComponent];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // 6. Go back.
  [testEditor.editor exitComponent];

  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    // There shouldn't be any renderer changes after this mutation.
    XCTAssertTrue(equalSizeForLayer(initialSizes[0], c16Map1(thirdRect)));
    XCTAssertTrue(equalSizeForLayer(initialSizes[1], c16Map2(thirdRect)));
    XCTAssertTrue(equalSizeForLayer(initialSizes[2], c16Map3(thirdRect)));

    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // E1. In the patch graph the ports in bindings have been renamed to Separator.
    XCTAssertEqualObjects([bindingPatch1 valuePortForBindingPatchOrCombiner].name, strSeparator);
    XCTAssertEqualObjects([bindingPatch2 valuePortForBindingPatchOrCombiner].name, strSeparator);

    // Confirm the instances input are also being renamed to Separator
    DEPatchInstance *instanceC16_1 = [editor.modelController.composition.root findPatchWithIdentifier:C16_1];
    XCTAssertEqualObjects(instanceC16_1.inputs.lastObject.name, strSeparator);

    DEPatchInstance *instanceC16_2 = [editor.modelController.composition.root findPatchWithIdentifier:C16_2];
    XCTAssertEqualObjects(instanceC16_2.inputs.lastObject.name, strSeparator);

    DEPatchInstance *instanceC16_3 = [editor.modelController.composition.root findPatchWithIdentifier:C16_3];
    XCTAssertEqualObjects(instanceC16_3.inputs.lastObject.name, strSeparator);

    // Connection from splitter (3333) should be preserved to binding patch 1
    DEConnectionModel *connection = [editor.modelController.composition.root
      findConnectionToInputPort:[bindingPatch1 valuePortForBindingPatchOrCombiner].identifier];
    XCTAssertNotNil(connection, @"Connection missing");
    XCTAssertTrue(connection.fromPatch == 3333, @"Connection does not come from splitter (3333)");
  }

  // 7. Undo
  [editor.undoManager undo];

  {
    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // E2. The old name, "Number" comes back in the bindings.
    XCTAssertEqualObjects([bindingPatch1 valuePortForBindingPatchOrCombiner].name, strNumber);
    XCTAssertEqualObjects([bindingPatch2 valuePortForBindingPatchOrCombiner].name, strNumber);

    DEPatchInstance *instanceC16_1 = [editor.modelController.composition.root findPatchWithIdentifier:C16_1];
    XCTAssertEqualObjects(instanceC16_1.inputs.lastObject.name, strNumber);
  }

  // 8. Redo
  [editor.undoManager redo];

  {
    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // E3. The bindings get renamed back to "Separator"
    XCTAssertEqualObjects([bindingPatch1 valuePortForBindingPatchOrCombiner].name, strSeparator);
    XCTAssertEqualObjects([bindingPatch2 valuePortForBindingPatchOrCombiner].name, strSeparator);

    DEPatchInstance *instanceC16_1 = [editor.modelController.composition.root findPatchWithIdentifier:C16_1];
    XCTAssertEqualObjects(instanceC16_1.inputs.lastObject.name, strSeparator);
  }
}

// MARK: Test 101-17
- (void)test_ChangingTheTypeOfAPort_updatesTheInspector_AndBindingsInThePatchGraphPatch
{
  DEIdentifier mainID = 927679;

  DEIdentifier C17_1 = 107606;
  DEIdentifier C17_2 = 733630;
  DEIdentifier textLayerID = 305512;

  DEIdentifier bindingID1 = 4001;
  DEIdentifier bindingID2 = 4021;

  DTComposition c = DTComposition(751215)
                      .mainComponent(DTBasicLayerComponent("C17", mainID, 116264)
                                       .sublayer(DTText(textLayerID).size(DTSize(DTGrow(201.00), 45.00)))
                                       .size(DTSize(201, 206.))
                                       .layout({.enable = true})
                                       .input({.name = "Text", .tag = 5001, .type = Type::STRING}, Value("Text"))
                                       .connect({
                                         .from = {.patch = mainID, .port = "Text"},
                                         .to = {.patch = textLayerID, .port = "Text"},
                                       }))
                      .child(DTScreen(868573)
                               .child(DTLayerComponentInstance("C17", C17_1).position(DTAbsolute(93.00, 59.00)))
                               .child(DTLayerComponentInstance("C17", C17_2).position(DTAbsolute(97.00, 307.00))))
                      .child(DTSplitter(Type::STRING, "", 3333).input(Value("El texto")))
                      .child(DTBinding({.patch = C17_1, .port = "Text"}, bindingID1))
                      .child(DTBinding({.patch = C17_2, .port = "Text"}, bindingID2).input(Value("es bueno")))
                      .connect({.from = {.patch = 3333, .tag = DESplitterPortTagResult},
                                .to = {.patch = bindingID1, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DEPatchContainer *c17MainPatch = [editor.modelController.composition componentByTestName:@"C17"];
  XCTAssertNotNil(c17MainPatch, @"Main component not found");

  BOOL (^verifyTextLayerValueForInstance)(DEValue *, DEIdentifier) = ^BOOL(DEValue *value, DEIdentifier instance) {
    [testEditor.editor editMainComponentAndPushOnStack:c17MainPatch observingInstance:instance];
    [testEditor evaluateAndWaitEditorUpdate:self];
    auto textLayer = [testEditor canvasLayerModelForIdentifier:textLayerID];
    DEValue *val = [testEditor valueFromProperty:textLayer.textProperty];
    BOOL isEqual = [val isEqualToDEValue:value];
    if (!isEqual) {
      NSLog(@"%@ differs from %@", val, value);
    }
    [testEditor.editor exitComponent];
    return isEqual;
  };

  {
    // Confirm the text shown for instance 1 is "El texto" and for instance 2 "es bueno"
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"El texto"], C17_1));
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"es bueno"], C17_2));

    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // Confirm both bindings have type String (Text)
    XCTAssertEqual([bindingPatch1 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::STRING);
    XCTAssertEqual([bindingPatch2 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::STRING);
  }

  DEComponent *patchModelMain = [editor.modelController.composition componentByTestName:@"C17"];
  XCTAssertNotNil(patchModelMain, @"main component was not found");

  // 3. Select component info,
  auto mutationController = [[DEComponentPopoverMutationController alloc] initWithComponent:patchModelMain
                                                                                     editor:editor];

  // 4. Select the Text port and change the type to Boolean.
  DEPortModel *textPort = [patchModelMain findInputPortWithTag:5001];

  [mutationController mutatePort:textPort byUpdatingType:[DETypeInfo typeInfoWithType:DEValueType::BOOLEAN]];

  DEInsertionModel *im = [mutationController.currentComponent insertionModelFromCurrentComponent];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  {
    // E1: In Canvas, both instances display "1"
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"1"], C17_1));
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"1"], C17_2));

    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // E3: In the Patch Graph, the existing bindings have changed to Boolean too.
    XCTAssertEqual([bindingPatch1 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::BOOLEAN);
    XCTAssertEqual([bindingPatch2 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::BOOLEAN);

    DEPatchContainer *mainComponent = [editor.modelController.composition componentByTestName:@"C17"];

    DEPatchInstance *inputTextPatch =
      [mainComponent findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch) {
        return (subpatch.isGroupInput && [subpatch.name isEqualToString:@"Text"]);
      }];

    // E4: The "Text" port has changed to Boolean.
    XCTAssertEqual([inputTextPatch findOutputPortWithTag:DESplitterPortTagResult].typeInfo.type, DEValueType::BOOLEAN);
  }

  // 7. Undo
  [editor.undoManager undo];

  {
    // E5: Both Instances in Canvas go back to displaying text "El texto" and "es bueno"
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"El texto"], C17_1));
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"es bueno"], C17_2));

    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // E7: The bindings in the Patch Graph are text too
    XCTAssertEqual([bindingPatch1 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::STRING);
    XCTAssertEqual([bindingPatch2 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::STRING);

    DEPatchContainer *mainComponent = [editor.modelController.composition componentByTestName:@"C17"];

    DEPatchInstance *inputTextPatch =
      [mainComponent findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch) {
        return (subpatch.isGroupInput && [subpatch.name isEqualToString:@"Text"]);
      }];

    // E8: Inside the Component, the "Text" port is back to text
    XCTAssertEqual([inputTextPatch findOutputPortWithTag:DESplitterPortTagResult].typeInfo.type, DEValueType::STRING);
  }

  // 8. Redo
  [editor.undoManager redo];

  {
    // E9: In Canvas, both instances display "1"
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"1"], C17_1));
    XCTAssertTrue(verifyTextLayerValueForInstance([DEValue valueWithString:@"1"], C17_2));

    DEPatchInstance *bindingPatch1 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID1];
    DEPatchInstance *bindingPatch2 = [editor.modelController.composition.root findPatchWithIdentifier:bindingID2];

    // E11: In the Patch Graph, the existing bindings have changed go back to being Booleans
    XCTAssertEqual([bindingPatch1 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::BOOLEAN);
    XCTAssertEqual([bindingPatch2 valuePortForBindingPatchOrCombiner].typeInfo.type, DEValueType::BOOLEAN);

    DEPatchContainer *mainComponent = [editor.modelController.composition componentByTestName:@"C17"];

    DEPatchInstance *inputTextPatch =
      [mainComponent findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch) {
        return (subpatch.isGroupInput && [subpatch.name isEqualToString:@"Text"]);
      }];

    // E12: Inside the Component the "Text" port goes back to being Boolean.
    XCTAssertEqual([inputTextPatch findOutputPortWithTag:DESplitterPortTagResult].typeInfo.type, DEValueType::BOOLEAN);
  }
}

- (void)test_deletingAMainComponent_showsWarningIfInstances_AndNoWarningIfNoInstances
{
  // 0. Create the initial data
  DTComposition c =
    DTComposition(3693538842474157723u)
      .mainComponent(
        DTBasicLayerComponent("Rectangles 2", 2108663438827846141u, 6073650586816075945u)
          .sublayer(DTRectangle(814459672052208765u).position(DTAbsolute(299.00, 0.00)))
          .sublayer(DTRectangle(12844395885593359360u).position(DTAbsolute(0.00, 195.00)).size(DTSize(138.00, 363.00))))
      .mainComponent(
        DTBasicLayerComponent("Rectangles 1", 6723775962121126380u, 3765130011158920881u)
          .sublayer(DTRectangle(2327182731383445947u).position(DTAbsolute(325.00, 0.00)))
          .sublayer(DTRectangle(14217615425471450402u).position(DTAbsolute(0.00, 25.00)).size(DTSize(221.00, 144.00))))
      .child(
        DTScreen(9631409802988670373u)
          .child(DTLayerComponentInstance("Rectangles 2", 13207031167180244498u).position(DTAbsolute(535.00, 300.00)))
          .child(DTLayerComponentInstance("Rectangles 2", 13423383963366861084u).position(DTAbsolute(69.00, 41.00))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DEComponent *rectangles1 = [editor.modelController.composition componentByTestName:@"Rectangles 1"];
  XCTAssertNotNil(rectangles1, @"Rectangles 1 component not found");

  DEComponent *rectangles2 = [editor.modelController.composition componentByTestName:@"Rectangles 2"];
  XCTAssertNotNil(rectangles2, @"Rectangles 2 component not found");

  const auto *const instanceCounts = [editor.modelController.composition
    countInstancesOfMainComponents:[NSSet setWithObjects:rectangles1, rectangles2, nil]];

  XCTAssertEqual(0,
                 instanceCounts[rectangles1.prototype].unsignedIntegerValue,
                 @"Rectangles 1 has incorrect instance count; should be 0.");
  XCTAssertEqual(2,
                 instanceCounts[rectangles2.prototype].unsignedIntegerValue,
                 @"Rectangles 2 has incorrect instance count; should be 2.");
}

- (void)test_renameAMainComponent_updatesItsInstances
{
  DEIdentifier i0 = DIdentifierCreate();
  DEIdentifier i1 = DIdentifierCreate();
  DEIdentifier i2 = DIdentifierCreate();
  DEIdentifier i3 = DIdentifierCreate();
  DEIdentifier i4 = DIdentifierCreate();
  DEIdentifier i5 = DIdentifierCreate();
  DEIdentifier i6 = DIdentifierCreate();
  DEIdentifier i7 = DIdentifierCreate();
  DEIdentifier i8 = DIdentifierCreate();
  DEIdentifier i9 = DIdentifierCreate();

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("OtherComponent")
                       .sublayer(DTLayerComponentInstance("TestComponent", i0))
                       .sublayer(DTRectangle().size(DTSize(110.00, 121.00))))
      .mainComponent(DTBasicLayerComponent("TestComponent").sublayer(DTRectangle().size(DTSize(198.00, 177.00))))
      .child(DTScreen()
               .child(DTLayerComponentInstance("OtherComponent", i1).position(DTAbsolute(232.00, 540.00)))
               .child(DTLayerComponentInstance("TestComponent", i2).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i3).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i4).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i5).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i6).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i7).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i8).position(DTAbsolute(45.00, 172.00)))
               .child(DTLayerComponentInstance("TestComponent", i9).position(DTAbsolute(45.00, 172.00))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DEInsertionModel *current = editor.currentContainerInsertionModel;

  // We need to prepare our data, by default we cannot create instances already renamed so we need to first rename them.
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i1];
    layer = [layer modelByChangingName:@"TestComponent"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i2];
    layer = [layer modelByChangingName:@"TestComponent Copy 2"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i3];
    layer = [layer modelByChangingName:@"TestComponent Copy"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i5];
    layer = [layer modelByChangingName:@"testcomponent"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i6];
    layer = [layer modelByChangingName:@"Big TestComponent"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i7];
    layer = [layer modelByChangingName:@"Button"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i8];
    layer = [layer modelByChangingName:@"TestComponent Copy 3x"];
    current = [current modelByUpdatingSubpatch:layer];
  }
  {
    DEPatchInstance *layer = [editor.modelController.composition.root findPatchWithIdentifier:i9];
    layer = [layer modelByChangingName:@"ABC TestComponent Copy 4"];
    current = [current modelByUpdatingSubpatch:layer];
  }

  [editor insertInsertionModel:current];

  /**

At the end this is what we want to have:

   Mains:
   + TestComponent (com.testcomponent)
   + OtherComponent (com.othercomponent)
      - TestComponent (com.testcomponent)

   Prototype:
   - TestComponent (com.othercomponent)
   - TestComponent Copy 2 (com.testcomponent)
   - TestComponent Copy (com.testcomponent)
   - TestComponent (com.testcomponent)
   - testcomponent (com.testcomponent)
   - Big TestComponent (com.testcomponent)
   - Button (com.testcomponent)
   - TestComponent Copy 3x (com.testcomponent)
   - ABC TestComponent Copy 4 (com.testcomponent)
   */

  DEComponent *testComponent = [editor.modelController.composition componentByTestName:@"TestComponent"];
  XCTAssertNotNil(testComponent, @"TestComponent component not found");

  // This is equivalent to the Patch Editor Popover
  auto mutationController = [[DEComponentPopoverMutationController alloc] initWithComponent:testComponent
                                                                                     editor:editor];

  // From there we change the name
  [mutationController mutateByUpdatingName:@"NewComponent"];

  DEInsertionModel *im = [mutationController.currentComponent insertionModelFromCurrentComponent];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Now we should have all the instances renamed.

  DEPatchInstance *instance1 = [editor.modelController.composition.root findPatchWithIdentifier:i1];
  XCTAssertNotNil(instance1, @"Could not find instance");
  // This should stay unchanged because it's not actually an instance of the renamed component even when the name was the same.
  XCTAssertEqualObjects(instance1.name, @"TestComponent");

  DEPatchInstance *instance2 = [editor.modelController.composition.root findPatchWithIdentifier:i2];
  XCTAssertNotNil(instance2, @"Could not find instance");
  XCTAssertEqualObjects(instance2.name, @"NewComponent Copy 2");

  DEPatchInstance *instance3 = [editor.modelController.composition.root findPatchWithIdentifier:i3];
  XCTAssertNotNil(instance3, @"Could not find instance");
  XCTAssertEqualObjects(instance3.name, @"NewComponent Copy");

  DEPatchInstance *instance4 = [editor.modelController.composition.root findPatchWithIdentifier:i4];
  XCTAssertNotNil(instance4, @"Could not find instance");
  XCTAssertEqualObjects(instance4.name, @"NewComponent");

  DEPatchInstance *instance5 = [editor.modelController.composition.root findPatchWithIdentifier:i5];
  XCTAssertNotNil(instance5, @"Could not find instance");
  XCTAssertEqualObjects(instance5.name, @"testcomponent");

  DEPatchInstance *instance6 = [editor.modelController.composition.root findPatchWithIdentifier:i6];
  XCTAssertNotNil(instance6, @"Could not find instance");
  XCTAssertEqualObjects(instance6.name, @"Big TestComponent");

  DEPatchInstance *instance7 = [editor.modelController.composition.root findPatchWithIdentifier:i7];
  XCTAssertNotNil(instance7, @"Could not find instance");
  XCTAssertEqualObjects(instance7.name, @"Button");

  DEPatchInstance *instance8 = [editor.modelController.composition.root findPatchWithIdentifier:i8];
  XCTAssertNotNil(instance8, @"Could not find instance");
  // Shouldn't be renamed because the x at the end
  XCTAssertEqualObjects(instance8.name, @"TestComponent Copy 3x");

  DEPatchInstance *instance9 = [editor.modelController.composition.root findPatchWithIdentifier:i9];
  XCTAssertNotNil(instance9, @"Could not find instance");
  // Shouldn't be renamed because the ABC at the beginning
  XCTAssertEqualObjects(instance9.name, @"ABC TestComponent Copy 4");

  DEComponent *otherComponent = [editor.modelController.composition componentByTestName:@"OtherComponent"];
  XCTAssertNotNil(otherComponent, @"OtherComponent component not found");

  DEPatchInstance *instance0 = [otherComponent findPatchWithIdentifier:i0];
  XCTAssertNotNil(instance0, @"Could not find instance");
  XCTAssertEqualObjects(instance0.name, @"NewComponent");
}

@end
