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

#import <optional>

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DECanvasPropertyValues.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+Query.h>
#import <EditorLib/DEPortModel+Layout.h>
#import <EditorLib/DESpacingAutocompletePortController.h>
#import <EditorTestInfra/DEPortBindingsState+TestUtils.h>
#import <EditorTestInfra/DERendererTestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorUtils/DEUndoManager.h>
#import <Inspector/DEInspectorAutocompleteController.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayerLayoutContextUtils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Renderer/DREditingLayerInfo.h>

@interface ChangingLayoutAttributesTests : XCTestCase

@end

using namespace diamond::engine;

@implementation ChangingLayoutAttributesTests

// MARK: Utilities

static BOOL _equalPositionForLayer(DETestEditor *const testEditor, const CGPoint &pos, const DEIdentifier identifier)
{
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
  BOOL isEqual = (diamond::math::FloatsEqual(layerInfo.position.x, pos.x) &&
                  diamond::math::FloatsEqual(layerInfo.position.y, pos.y));
  if (!isEqual) {
    NSLog(@"%@ differs from {%.2f, %.2f}", NSStringFromPoint(pos), layerInfo.position.x, layerInfo.position.y);
  }
  return isEqual;
}

static BOOL
_equalBoundingRectForLayer(DETestEditor *const testEditor, const CGRect &rect, const DEIdentifier identifier)
{
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
  BOOL isEqual = CGRectEqualToRect(rect, layerInfo.boundingRectInRoot);
  if (!isEqual) {
    NSLog(@"%@ differs from %@", NSStringFromRect(rect), NSStringFromRect(layerInfo.boundingRectInRoot));
  }
  return isEqual;
}

// MARK: Test 204-1
- (void)test_ChangingThePositionTypePortOfALayer_fromRelative_toAbsolute
{
  /*

   Here's visually the setup we have:

   +-----------------------------------------+
   |                                         |
   |                                         |
   |                                         |
   |                            +------------+
   |         +----+             |            |
   |         |    |             |            |
   |         |    +-------------+            |
   |         |    |             |            |
   |         |    |             | Change Me! |
   |         |    +-------------+   (12299)  |
   |         +----+             |            |
   |                            |            |
   |                            +------------+
   |                                         |
   |                                         |
   |                                         |
   |                                         |
   +-----------------------------------------+

   */
  const DEIdentifier mainLayer = 12299;

  DTComposition c = DTComposition(75121).child(
    DTScreen(93455).child(DTGroup(41473)
                            .position(DTAbsolute(89.00, 263.00))
                            .size(DTSize(197.00, 141.00))
                            .layout({
                              .enable = true,
                              .direction = FlexDirection::ROW,
                              .alignment = DTAlign::RightMiddle,
                            })
                            .child(DTRectangle(73175).size(DTSize(27.00, 65.00)))
                            .child(DTRectangle(33063).position(DTRelative(66.00, 57.00)).size(DTSize(58.00, 27.00)))
                            .child(DTRectangle(mainLayer) // Change Me!
                                     .position(DTRelative(124.00, 34.00))
                                     .size(DTSize(73.00, 73.00))
                                     .anchor({1.0, 1.0}))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:mainLayer];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  DECanvasProperty *positionTypeProperty = changeMeLayer.positionTypeProperty;
  XCTAssertNotNil(positionTypeProperty, @"Couldn't find position type");

  DEValue *initialValue = [testEditor valueFromProperty:positionTypeProperty];
  XCTAssertTrue(static_cast<PositionType>(initialValue.integerValue) == PositionType::RELATIVE,
                @"initial position type is not relative");

  // We need to inject the previous position first.
  DEValue *startingPosition = [DEValue valueWithFloatVec3:{-100, -15, 0}];
  [editor.modelController.portValuesManager writeValue:startingPosition
                                               forPort:changeMeLayer.positionProperty.layerPort.identifier];

  // Make sure to update the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // But visually the position should still be the same.
  // Given the parent group has Horizontal direction and the alignment is right-middle
  // The position for Change Me! layer should be:
  //
  // On X, visually is pinned all to the right, therefore the X derives from: parent group X + parent group width - layer width
  // X = (89 + 197) - 73 => 213
  //
  // On Y, visually is in the middle, therefore Y derives from half of parent group height - layer height plus parent group Y
  // Y = (141 - 73)/2 + 263 => 297
  const CGRect initialRect = CGRect {{213, 297}, {73, 73}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRect, mainLayer));

  // 2. Change position type from relative to absolute.
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithInteger:static_cast<DEInteger>(PositionType::ABSOLUTE)]
       forPort:positionTypeProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E1. The mainLayer becomes absolute positioned with position -100, -15
  DEValue *absolutePosition = [testEditor valueFromProperty:changeMeLayer.positionProperty];
  XCTAssertEqualObjects(startingPosition, absolutePosition, @"Position doesn't match.");

  DEValue *finalValue = [testEditor valueFromProperty:positionTypeProperty];
  XCTAssertTrue(static_cast<PositionType>(finalValue.integerValue) == PositionType::ABSOLUTE,
                @"changed position type is not absolute");

  DEValue *anchorValue = [testEditor valueFromProperty:changeMeLayer.anchorProperty];
  DEValue *expectedAnchor = [DEValue valueWithFloatVec2:{1., 1.}];
  XCTAssertEqualObjects(anchorValue, expectedAnchor, @"Anchor should be bottom right");

  /* Visually it should look like this:

   +-----------------------------------------+
   |                                         |
   |                                         |
   |                                         |
   |                                         |
   |                      +----+             |
   |                      |    |             |
   |                      |    +-------------+
   |    +------------+    |    |             |
   |    |            |    |    |   (33063)   |
   |    |            |    |    +-------------+
   |    |            |    +----+             |
   |    |            |    (73175)            |
   |    | Change Me! |                       |
   |    |  (12299)   |                       |
   |    |            |                       |
   |    |            |                       |
   |    +------------+                       |
   +-----------------------------------------+

   X = parent.x + layer.x + (anchor.x * (parent.width - layer.width))
   X = 89 + -100 + (1 * (197 - 73))
   X = 113

   Y = parent.y + layer.y + (anchor.y * (parent.height - layer.height))
   Y = 263 + -15 + (1 * (141 - 73))
   Y = 316
   */

  const CGRect finalRect = CGRect {{113, 316}, {73, 73}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalRect, mainLayer));

  // We can also confirm the other two layers are now rearranged, because layout is now ignoring Change Me! layer.

  // The relative position should be:
  // X = parent.width - layer.width
  // X = 197 - 58
  //
  // Y = (parent.height - layer.height) / 2
  // Y = (141 - 27) / 2
  XCTAssertTrue(_equalPositionForLayer(testEditor, {139., 57.}, 33063));

  // The relative position should be:
  // X = rect33063.x - layer.width
  // X = 139 - 27
  //
  // Y = (parent.height - layer.height) / 2
  // Y =  (141 - 65) / 2
  XCTAssertTrue(_equalPositionForLayer(testEditor, {112., 38.}, 73175));

  // E2 Inspector shows anchor point
  DEPortModel *anchorPort = changeMeLayer.anchorProperty.layerPort;

  BOOL (^isAnchorPortVisible)() = ^BOOL() {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(changeMeLayer.patch),
                                                  testEditor.currentContainer,
                                                  editor.modelController.portValuesManager,
                                                  editor.modelController.mainLookup);
    DEPortBindingModel *binding =
      [testEditor.bindingsState bindingForLayerPort:positionTypeProperty.layerPort.identifier
                                            onPatch:changeMeLayer.identifier];

    return [anchorPort isVisibleWithLayoutSystem:layoutContext.layoutEnabledOnParent
                          onRootLayerInComponent:layoutContext.onRootLayerInComponent
                            absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem
                                           bound:binding != nil];
  };
  XCTAssertTrue(isAnchorPortVisible(), @"anchor port should be visible");

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E4. Visually goes back.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRect, mainLayer));

    // E5. port type is relative
    DEValue *portTypeVal = [testEditor valueFromProperty:positionTypeProperty];
    XCTAssertTrue(static_cast<PositionType>(portTypeVal.integerValue) == PositionType::RELATIVE);
    // E6. Anchor is not shown
    XCTAssertFalse(isAnchorPortVisible(), @"anchor port should not be visible");
  }

  // 4. Redo.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E7.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalRect, mainLayer));
    // E8.
    DEValue *portTypeVal = [testEditor valueFromProperty:positionTypeProperty];
    XCTAssertTrue(static_cast<PositionType>(portTypeVal.integerValue) == PositionType::ABSOLUTE);
    XCTAssertTrue(isAnchorPortVisible(), @"anchor port should be visible");
  }
}

// MARK: Test 204-2
- (void)test_ChangingThePositionTypePortOfALayer_fromAbsolute_toRelative
{
  /*
   Here's visually the setup we have:

   +-----------------------------------------+
   |                                         |
   |  +------------+                         |
   |  |            |                         |
   |  |            |                         |
   |  |            |                         |
   |  | Change Me! |      +----+             |
   |  |            |      |    +-------------+
   |  |            |      |    |             |
   |  |            |      |    |             |
   |  |            |      |    +-------------+
   |  +------------+      |    |             |
   |                      +----+             |
   |                                         |
   |                                         |
   |                                         |
   |                                         |
   |                                         |
   +-----------------------------------------+

   */
  const DEIdentifier mainLayer = 12299;

  DTComposition c = DTComposition(75121).child(
    DTScreen(93455).child(DTGroup(41473)
                            .position(DTAbsolute(89.00, 263.00))
                            .size(DTSize(197.00, 141.00))
                            .layout({
                              .enable = true,
                              .direction = FlexDirection::ROW,
                              .alignment = DTAlign::RightMiddle,
                            })
                            .child(DTRectangle(73175).size(DTSize(27.00, 65.00)))
                            .child(DTRectangle(33063).position(DTRelative(66.00, 57.00)).size(DTSize(58.00, 27.00)))
                            .child(DTRectangle(mainLayer) // Change Me!
                                     .position(DTAbsolute(-100, -15.00))
                                     .size(DTSize(73.00, 73.00))
                                     .anchor({1.0, 0.5}))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:mainLayer];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  DECanvasProperty *positionTypeProperty = changeMeLayer.positionTypeProperty;
  XCTAssertNotNil(positionTypeProperty, @"Couldn't find position type");

  DEValue *initialValue = [testEditor valueFromProperty:positionTypeProperty];
  XCTAssertTrue(static_cast<PositionType>(initialValue.integerValue) == PositionType::ABSOLUTE,
                @"initial position type is not absolute");

  [testEditor evaluateAndWaitEditorUpdate:self];

  // X = parent.x + layer.x + (anchor.x * (parent.width - layer.width))
  // X = 89 + -100 + (1 * (197 - 73))
  // X = 113
  //
  // Y = parent.y + layer.y + (anchor.y * (parent.height - layer.height))
  // Y = 263 + -15 + (.5 * (141 - 73))
  // Y = 282

  const CGRect initialRect = CGRect {{113, 282}, {73, 73}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRect, mainLayer));

  // 2. Change position type from absolute to relative.
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithInteger:static_cast<DEInteger>(PositionType::RELATIVE)]
       forPort:positionTypeProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  /*

   E1: The mainLayer becomes relative and moves all to the left:
   +-----------------------------------------+
   |                                         |
   |                                         |
   |                                         |
   |                            +------------+
   |         +----+             |            |
   |         |    |             |            |
   |         |    +-------------+            |
   |         |    |             |            |
   |         |    |             | Change Me! |
   |         |    +-------------+            |
   |         +----+             |            |
   |                            |            |
   |                            +------------+
   |                                         |
   |                                         |
   |                                         |
   |                                         |
   +-----------------------------------------+

   On X, visually is pinned all to the right, therefore the X derives from: parent group X + parent group width - layer width
   X = (89 + 197) - 73 => 213

   On Y, visually is in the middle, therefore Y derives from half of parent group height - layer height plus parent group Y
   Y = (141 - 73)/2 + 263 => 297
   */

  const CGRect finalRect = CGRect {{213, 297}, {73, 73}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalRect, mainLayer));

  // We can also confirm the other two layers are now rearranged, because Change Me! layer pushed the other.

  // The relative position should be:
  // X = parent.width - layer.width - changeMe.width
  // X = 197 - 58 - 73
  //
  // Y = (parent.height - layer.height) / 2
  // Y = (141 - 27) / 2
  XCTAssertTrue(_equalPositionForLayer(testEditor, {66., 57.}, 33063));

  // The relative position should be:
  // X = rect33063.x - layer.width
  // X = 66 - 27
  //
  // Y = (parent.height - layer.height) / 2
  // Y =  (141 - 65) / 2
  XCTAssertTrue(_equalPositionForLayer(testEditor, {39., 38.}, 73175));

  DEValue *finalValue = [testEditor valueFromProperty:positionTypeProperty];
  XCTAssertTrue(static_cast<PositionType>(finalValue.integerValue) == PositionType::RELATIVE,
                @"changed position type is not relative");

  BOOL (^isPortVisible)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(changeMeLayer.patch),
                                                  testEditor.currentContainer,
                                                  testEditor.modelController.portValuesManager,
                                                  testEditor.modelController.mainLookup);
    DEPortBindingModel *binding =
      [testEditor.bindingsState bindingForLayerPort:positionTypeProperty.layerPort.identifier
                                            onPatch:changeMeLayer.identifier];

    return [port isVisibleWithLayoutSystem:layoutContext.layoutEnabledOnParent
                    onRootLayerInComponent:layoutContext.onRootLayerInComponent
                      absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem
                                     bound:binding != nil];
  };

  BOOL (^isPortEditable)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(changeMeLayer.patch),
                                                  testEditor.currentContainer,
                                                  testEditor.modelController.portValuesManager,
                                                  testEditor.modelController.mainLookup);
    return [port isEditableWithLayoutSystem:layoutContext.layoutEnabledOnParent
                       absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem];
  };

  // E2: Inspector hides anchor port and position shows Auto, Auto, 0

  XCTAssertFalse(isPortVisible(changeMeLayer.anchorProperty.layerPort), @"anchor should be hidden");
  // When position port is not editable, inspector will display Auto, Auto, 0
  XCTAssertFalse(isPortEditable(changeMeLayer.positionProperty.layerPort), @"position should not be editable");

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E4. Visually goes back.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRect, mainLayer));
    // E5. port type is relative
    DEValue *portTypeVal = [testEditor valueFromProperty:positionTypeProperty];
    XCTAssertTrue(static_cast<PositionType>(portTypeVal.integerValue) == PositionType::ABSOLUTE);
    // E6. Anchor should be shown
    XCTAssertTrue(isPortVisible(changeMeLayer.anchorProperty.layerPort), @"anchor port should be visible");
    XCTAssertTrue(isPortEditable(changeMeLayer.positionProperty.layerPort), @"position port should be editable");
  }

  // 4. Redo.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E7.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalRect, mainLayer));
    // E8.
    DEValue *portTypeVal = [testEditor valueFromProperty:positionTypeProperty];
    XCTAssertTrue(static_cast<PositionType>(portTypeVal.integerValue) == PositionType::RELATIVE);
    XCTAssertFalse(isPortVisible(changeMeLayer.anchorProperty.layerPort), @"anchor port should not be visible");
    XCTAssertFalse(isPortEditable(changeMeLayer.positionProperty.layerPort), @"position port should not be editable");
  }
}

// MARK: Test 204-3
- (void)test_ChangingTheDirectionOfAGroup_toVertical
{
  const DEIdentifier rect1 = 144192;
  const DEIdentifier rect2 = 522467;
  const DEIdentifier rect3 = 385630;
  const DEIdentifier changeMe = 314506;

  DTComposition c = DTComposition(751215).child(
    DTScreen(382322)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(changeMe)
               .position(DTRelative(112.50, 258.50))
               .size(DTSize(150.00, 150.00))
               .layout({.enable = true, .direction = FlexDirection::ROW, .alignment = DTAlign::Center})
               .child(DTRectangle(rect1).size(DTSize(50.00, 50.00)))
               .child(DTRectangle(rect2).size(DTSize(50.00, 50.00)))
               .child(DTRectangle(rect3).size(DTSize(50.00, 50.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. Select the change me! layer.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:changeMe];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  auto directionProperty = changeMeLayer.layoutDirectionProperty;
  DEValue *initialValue = [testEditor valueFromProperty:directionProperty];
  XCTAssertTrue(static_cast<FlexDirection>(initialValue.integerValue) == FlexDirection::ROW,
                @"initial layout direction type is not Horizontal");

  // 2. Change direction from horizontal to vertical.
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithInteger:static_cast<DEInteger>(FlexDirection::COLUMN)]
       forPort:directionProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E1 & E2: Group layout becomes vertical:
  // In vertical layout
  // Y position moves by 50 (0, 50, 100)
  // And X position stays the same for the three rectangles (50)
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 0.}, rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 50.}, rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 100.}, rect3));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::COLUMN,
                  @"initial layout direction type is not Vertical");
  }

  // 4. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E3: The group goes back to horizontal layout.
  // In horizontal layout
  // Y position stays the same for the three rectangles (50)
  // And X position moves by 50 (0, 50, 100)
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, {0., 50.}, rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 50.}, rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, {100., 50.}, rect3));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::ROW,
                  @"initial layout direction type is not Horizontal");
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E7: Vertical layout is applied again.
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 0.}, rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 50.}, rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, {50., 100.}, rect3));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::COLUMN,
                  @"initial layout direction type is not Vertical");
  }
}

// MARK: Test 204-4
- (void)test_ChangingTheDirectionOfAnArtboard_toHorizontal
{
  const DEIdentifier rect1 = 144192;
  const DEIdentifier rect2 = 522467;
  const DEIdentifier rect3 = 385630;
  const DEIdentifier artboardID = 396583;

  DTComposition c = DTComposition(75121).child(
    DTScreen(artboardID)
      .layout({.enable = true, .alignment = DTAlign::Center, .direction = FlexDirection::COLUMN})
      .child(DTRectangle(rect1).size(DTSize(51.00, 51.00)))
      .child(DTRectangle(rect2).size(DTSize(51.00, 51.00)))
      .child(DTRectangle(rect3).size(DTSize(51.00, 51.00))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. Select the change me! layer.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:artboardID];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  auto directionProperty = changeMeLayer.layoutDirectionProperty;
  DEValue *initialValue = [testEditor valueFromProperty:directionProperty];
  XCTAssertTrue(static_cast<FlexDirection>(initialValue.integerValue) == FlexDirection::COLUMN,
                @"initial layout direction type is not Vertical");

  const CGPoint verticalPositions[] = {
    {162.0, 257.0},
    {162.0, 308.0},
    {162.0, 359.0},
  };

  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[2], rect3));
  }

  // 2. Change the direction from vertical to horizontal.
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithInteger:static_cast<DEInteger>(FlexDirection::ROW)]
       forPort:directionProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  const CGPoint horizontalPositions[] = {
    {111.0, 308.0},
    {162.0, 308.0},
    {213.0, 308.0},
  };

  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, horizontalPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, horizontalPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, horizontalPositions[2], rect3));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::ROW,
                  @"Layout direction should be Horizontal");
  }

  // Undo resets the layout to vertical.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[2], rect3));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::COLUMN,
                  @"Layout direction should be Vertical");
  }

  // Redo sets layout again to horizontal.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, horizontalPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, horizontalPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, horizontalPositions[2], rect3));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::ROW,
                  @"Layout direction should be Horizontal");
  }
}

// MARK: Test 204-5
- (void)test_ChangingTheDirectionOfAGroup_toGrid
{
  const DEIdentifier rect1 = 144192;
  const DEIdentifier rect2 = 522467;
  const DEIdentifier rect3 = 385630;
  const DEIdentifier rect4 = 121387;
  const DEIdentifier rect5 = 105767;
  const DEIdentifier rect6 = 114927;
  const DEIdentifier changeMe = 314506;

  DTComposition c =
    DTComposition(751215).child(DTScreen(382322).child(DTGroup(changeMe)
                                                         .position(DTRelative(87.50, 233.50))
                                                         .size(DTSize(200.00, 200.00))
                                                         .layout({.enable = true,
                                                                  .alignment = DTAlign::Center,
                                                                  .direction = FlexDirection::COLUMN,
                                                                  .padding = FloatVec4 {25.00, 25.00, 25.00, 25.00}})
                                                         .child(DTRectangle(rect1).size(DTSize(50.00, 50.00)))
                                                         .child(DTRectangle(rect2).size(DTSize(50.00, 50.00)))
                                                         .child(DTRectangle(rect3).size(DTSize(50.00, 50.00)))
                                                         .child(DTRectangle(rect4).size(DTSize(50.00, 50.00)))
                                                         .child(DTRectangle(rect5).size(DTSize(50.00, 50.00)))
                                                         .child(DTRectangle(rect6).size(DTSize(50.00, 50.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;
  XCTAssertNil(error, @"error %@", error.description);

  // 1. Select the change me! layer.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:changeMe];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  auto directionProperty = changeMeLayer.layoutDirectionProperty;
  DEValue *initialValue = [testEditor valueFromProperty:directionProperty];
  XCTAssertTrue(static_cast<FlexDirection>(initialValue.integerValue) == FlexDirection::COLUMN,
                @"initial layout direction type is not Vertical");

  /*
   Visually vertical direction:
            +---+
            |   |
   +--------+---+--------+
   |        |   |        |
   |        +---+        |
   |        |   |        |
   |        +---+        |
   |        |   |        |
   |        +---+        |
   |        |   |        |
   +--------+---+--------+
            |   |
            +---+
   */
  const CGPoint verticalPositions[] = {
    {75.0, -50.0},
    {75.0, 0.0},
    {75.0, 50.0},
    {75.0, 100.0},
    {75.0, 150.0},
    {75.0, 200.0},
  };

  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[2], rect3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[3], rect4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[4], rect5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[5], rect6));
  }

  // 2. Change the direction from vertical (default) to grid.
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithInteger:static_cast<DEInteger>(FlexDirection::GRID)]
       forPort:directionProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  /*
   Visually grid direction (and 25 padding):
   +---------------------+
   |                     |
   |   +---++---++---+   |
   |   |   ||   ||   |   |
   |   +---++---++---+   |
   |   |   ||   ||   |   |
   |   +---++---++---+   |
   |                     |
   +---------------------+
   */
  const CGPoint gridPositions[] = {
    {25.0, 50.0},
    {75.0, 50.0},
    {125.0, 50.0},
    {25.0, 100.0},
    {75.0, 100.0},
    {125.0, 100.0},
  };

  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[2], rect3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[3], rect4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[4], rect5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[5], rect6));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::GRID,
                  @"Layout direction type is not Grid");
  }

  // Undo resets the layout to vertical.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[2], rect3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[3], rect4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[4], rect5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, verticalPositions[5], rect6));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::COLUMN,
                  @"Layout direction type is not Vertical");
  }

  // Redo brings back the Grid layout.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[0], rect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[1], rect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[2], rect3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[3], rect4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[4], rect5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, gridPositions[5], rect6));
    DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
    XCTAssertTrue(static_cast<FlexDirection>(directionValue.integerValue) == FlexDirection::GRID,
                  @"Layout direction type is not Grid");
  }
}

// MARK: Test 204-6
- (void)test_ChangingAlignmentOfAGroup
{
  const DEIdentifier rectID = 144192;
  const DEIdentifier changeMe = 314506;

  DTComposition c =
    DTComposition(751215).child(DTScreen(757554).child(DTGroup(changeMe)
                                                         .position(DTAbsolute(37.50, 183.50))
                                                         .layout({.enable = true, .alignment = DTAlign::Center})
                                                         .child(DTRectangle(rectID).size(DTSize(75.00, 75.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. Select the change me! group.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:changeMe];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  // E1: Alignment is center.
  auto alignmentProperty = changeMeLayer.layoutAlignmentProperty;
  DEValue *initialValue = [testEditor valueFromProperty:alignmentProperty];
  XCTAssertTrue((initialValue.floatVec2Value == DEFloatVec2 {0.5, 0.5}), @"initial alignment should be center");

  // E2: The rectangle is centered.
  XCTAssertTrue(_equalPositionForLayer(testEditor, {112.5, 112.5}, rectID));

  // 2. Change the alignment to top left
  // Make sure to wrap an undo group for each of this writes, or the undo manager will coalesce this changes.
  // These undo groups are the ones used by the Inspector Anchor Point Row.
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {0., 0.}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E3: The rectangle is at the top left
  XCTAssertTrue(_equalPositionForLayer(testEditor, {0., 0.}, rectID));

  // 3. Change the alignment to top center
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {0.5, 0.}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E4: The rectangle is at the top center
  XCTAssertTrue(_equalPositionForLayer(testEditor, {112.5, 0.}, rectID));

  // 4. Change the alignment to top right
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {1., 0.}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E5: The rectangle is at the top right
  XCTAssertTrue(_equalPositionForLayer(testEditor, {225, 0.}, rectID));

  // 5. Change the alignment to center right
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {1., 0.5}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E6: The rectangle is at the center right
  XCTAssertTrue(_equalPositionForLayer(testEditor, {225, 112.5}, rectID));

  // 6. Change the alignment to bottom right
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {1., 1.}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E7: The rectangle is at the bottom right
  XCTAssertTrue(_equalPositionForLayer(testEditor, {225, 225}, rectID));

  // 7. Change the alignment to bottom center
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {.5, 1.}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E8: The rectangle is at the bottom center
  XCTAssertTrue(_equalPositionForLayer(testEditor, {112.5, 225}, rectID));

  // 8. Change the alignment to bottom left
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {0., 1.}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E9: The rectangle is at the bottom left
  XCTAssertTrue(_equalPositionForLayer(testEditor, {0., 225}, rectID));

  // 9. Change the alignment to center left
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {0., .5}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E10: The rectangle is at the center left
  XCTAssertTrue(_equalPositionForLayer(testEditor, {0., 112.5}, rectID));

  // 10. Change the alignment to center
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec2:DEFloatVec2 {0.5, 0.5}]
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E11: The rectangle is at the center
  XCTAssertTrue(_equalPositionForLayer(testEditor, {112.5, 112.5}, rectID));

  const CGPoint orderedPositions[] = {
    {112.5, 112.5},
    {0.0, 0.0},
    {112.5, 0.0},
    {225., 0.0},
    {225.0, 112.5},
    {225.0, 225.0},
    {112.5, 225.0},
    {0.0, 225.0},
    {0.0, 112.5},
  };

  // Undo all the steps and on each step confirm the position is correct in order.
  for (NSInteger i = 8; i >= 0; i--) {
    [editor.undoManager undo];
    [testEditor evaluateAndWaitEditorUpdate:self];
    XCTAssertTrue(_equalPositionForLayer(testEditor, orderedPositions[i], rectID));
  }

  // Now redo all the steps, and on each step confirm the position is correct in order.
  for (NSUInteger i = 0; i <= 8; i++) {
    XCTAssertTrue(_equalPositionForLayer(testEditor, orderedPositions[i], rectID));
    [editor.undoManager redo];
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  // After all undos and redos the rectangle is centered.
  XCTAssertTrue(_equalPositionForLayer(testEditor, {112.5, 112.5}, rectID));
}

- (void)testSpacingForComponent:(NSString *)component
                 initialPositions:(const CGPoint[])initialPositions
              fixedSpacingApplied:(CGFloat)fixedSpacing
    fixedSpacingExpectedPositions:(const CGPoint[])fixedSpacingExpectedPositions
   evenlySpacingExpectedPositions:(const CGPoint[])evenlySpacingExpectedPositions
  betweenSpacingExpectedPositions:(const CGPoint[])betweenSpacingExpectedPositions
{
  BOOL verticalSpacing = YES;
  CGSize groupSize = CGSizeMake(89., 339.);
  FlexDirection direction = FlexDirection::COLUMN;
  if ([component isEqualToString:@"X"]) {
    verticalSpacing = NO;
    // If size is horizontal, switch the width and height.
    groupSize = CGSizeMake(339., 89.);
    direction = FlexDirection::ROW;
  }

  const DEIdentifier topGroup = 144192;
  const DEIdentifier topRect1 = 153150;
  const DEIdentifier topRect2 = 640109;
  const DEIdentifier topRect3 = 100499;

  const DEIdentifier middleGroup = 314506;
  const DEIdentifier middleRect1 = 155546;
  const DEIdentifier middleRect2 = 126118;
  const DEIdentifier middleRect3 = 122794;

  const DEIdentifier bottomGroup = 408363;
  const DEIdentifier bottomRect1 = 168451;
  const DEIdentifier bottomRect2 = 933755;
  const DEIdentifier bottomRect3 = 188291;

  DTComposition c = DTComposition(751215).child(
    DTScreen(731444)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(
        DTGroup(topGroup)
          .size(DTSize(groupSize.width, groupSize.height))
          .layout(
            {.enable = true, .direction = direction, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 0)})
          .child(DTRectangle(topRect1).size(DTSize(45.00, 45.00)))
          .child(DTRectangle(topRect2).size(DTSize(45.00, 45.00)))
          .child(DTRectangle(topRect3).size(DTSize(45.00, 45.00))))
      .child(
        DTGroup(middleGroup)
          .size(DTSize(groupSize.width, groupSize.height))
          .layout(
            {.enable = true, .direction = direction, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 0)})
          .child(DTRectangle(middleRect1).size(DTSize(45.00, 45.00)))
          .child(DTRectangle(middleRect2).size(DTSize(45.00, 45.00)))
          .child(DTRectangle(middleRect3).size(DTSize(45.00, 45.00))))
      .child(
        DTGroup(bottomGroup)
          .size(DTSize(groupSize.width, groupSize.height))
          .layout(
            {.enable = true, .direction = direction, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 0)})
          .child(DTRectangle(bottomRect1).size(DTSize(45.00, 45.00)))
          .child(DTRectangle(bottomRect2).size(DTSize(45.00, 45.00)))
          .child(DTRectangle(bottomRect3).size(DTSize(45.00, 45.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. There are 3 identical groups
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[0], topRect1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[1], topRect2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[2], topRect3));

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[0], middleRect1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[1], middleRect2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[2], middleRect3));

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[0], bottomRect1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[1], bottomRect2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[2], bottomRect3));

  // 2. Select Top group
  [editor setFocus:[DEEditorFocus layerPatch:topGroup]];
  DECanvasLayerModel *topGroupLayer = [testEditor canvasLayerModelForIdentifier:topGroup];
  XCTAssertNotNil(topGroupLayer, @"Couldn't find topGroupLayer");

  // E1:  Spacing component is 0
  auto spacingPropertyForTopGroup = topGroupLayer.layoutSpacingProperty;
  DEValue *initialValue = [testEditor valueFromProperty:spacingPropertyForTopGroup];
  auto initialSpacingComponent = verticalSpacing ? initialValue.spacingVec2Value.y : initialValue.spacingVec2Value.x;
  XCTAssertTrue((initialSpacingComponent == SpacingMake(0)), @"initial spacing %@ should be 0", component);

  // E2: Autocomplete shows options for Evenly and Between.
  DESpacingAutocompletePortController *portController = [DESpacingAutocompletePortController new];
  std::vector<DEInspectorAutocompleteOption> autocompleteOptions = [portController autocompleteOptionsForLayer:YES
                                                                                                      inLayout:YES
                                                                                                  supportsAuto:NO];
  XCTAssertTrue(autocompleteOptions.size() == 2);
  XCTAssertTrue([@"Evenly" isEqualToString:autocompleteOptions[0].title]);
  XCTAssertTrue([@"Between" isEqualToString:autocompleteOptions[1].title]);

  // 4. Set the spacing to fixed.
  NSArray<NSString *> *labels = [DEValueFormatter labelTextsForTypeInfo:spacingPropertyForTopGroup.layerPort.typeInfo];

  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:fixedSpacing]
                                             component:[labels indexOfObject:component]
                                               forPort:spacingPropertyForTopGroup.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E3: Fixed spacing is applied
  XCTAssertTrue(_equalPositionForLayer(testEditor, fixedSpacingExpectedPositions[0], topRect1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, fixedSpacingExpectedPositions[1], topRect2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, fixedSpacingExpectedPositions[2], topRect3));

  // 5. Select middle group
  [editor setFocus:[DEEditorFocus layerPatch:middleGroup]];
  DECanvasLayerModel *middleGroupLayer = [testEditor canvasLayerModelForIdentifier:middleGroup];
  XCTAssertNotNil(middleGroupLayer, @"Couldn't find middleGroupLayer");
  auto spacingPropertyForMiddleGroup = middleGroupLayer.layoutSpacingProperty;

  id mockDelegate = OCMProtocolMock(@protocol(DEInspectorAutocompleteControllerDelegate));
  DEInspectorAutocompleteController<NSView *> *autocompleteController =
    [DEInspectorAutocompleteController controllerWithOwner:nil
                                       autocompleteOptions:autocompleteOptions
                                                  delegate:mockDelegate];
  // 6. In the inspector for Spacing type "ev"
  std::optional<DEInspectorAutocompleteOption> op =
    [autocompleteController bestMatchingAutocompleteOptionWithTextPrefix:@"ev"];

  // E4: Autocomplete shows Evenly selected.
  XCTAssertTrue(op.has_value());
  XCTAssertTrue([@"Evenly" isEqualToString:op.value().title]);

  // 7. Set Spacing component to Evenly
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithSpacing:Spacing(SpacingType::AROUND, 0)]
                                             component:[labels indexOfObject:component]
                                               forPort:spacingPropertyForMiddleGroup.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E5: Spacing of Evenly is applied
  XCTAssertTrue(_equalPositionForLayer(testEditor, evenlySpacingExpectedPositions[0], middleRect1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, evenlySpacingExpectedPositions[1], middleRect2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, evenlySpacingExpectedPositions[2], middleRect3));

  // 8. Select bottom group
  [editor setFocus:[DEEditorFocus layerPatch:bottomGroup]];
  DECanvasLayerModel *bottomGroupLayer = [testEditor canvasLayerModelForIdentifier:bottomGroup];
  XCTAssertNotNil(bottomGroupLayer, @"Couldn't find bottomGroupLayer");
  auto spacingPropertyForBottomGroup = bottomGroupLayer.layoutSpacingProperty;

  // 9. In the inspector for Spacing  type "ev"
  std::optional<DEInspectorAutocompleteOption> op2 =
    [autocompleteController bestMatchingAutocompleteOptionWithTextPrefix:@"b"];

  // E6: Autocomplete shows Between selected.
  XCTAssertTrue(op2.has_value());
  XCTAssertTrue([@"Between" isEqualToString:op2.value().title]);

  // 10. Set Spacing component to Between
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithSpacing:Spacing(SpacingType::BETWEEN, 0)]
                                             component:[labels indexOfObject:component]
                                               forPort:spacingPropertyForBottomGroup.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // E7: Horizontal spacing of Between is applied
  XCTAssertTrue(_equalPositionForLayer(testEditor, betweenSpacingExpectedPositions[0], bottomRect1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, betweenSpacingExpectedPositions[1], bottomRect2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, betweenSpacingExpectedPositions[2], bottomRect3));

  // 11. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E8. In Canvas bottom group goes back to 0 spacing.
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[0], bottomRect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[1], bottomRect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[2], bottomRect3));

    // E9: Inspector field of Spacing component goes to 0.
    DEValue *spacingValue = [testEditor valueFromProperty:spacingPropertyForBottomGroup];
    auto spacingComponent = verticalSpacing ? spacingValue.spacingVec2Value.y : spacingValue.spacingVec2Value.x;
    XCTAssertTrue((spacingComponent == SpacingMake(0)));

    // E10: The bottom group is selected.
    XCTAssertEqual(editor.focus.selectedPatch, bottomGroup);
  }

  // 12. Undo again
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E11. In Canvas middle group goes back to 0 spacing.
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[0], middleRect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[1], middleRect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[2], middleRect3));

    // E12: Inspector field of Spacing component goes to 0.
    DEValue *spacingValue = [testEditor valueFromProperty:spacingPropertyForMiddleGroup];
    auto spacingComponent = verticalSpacing ? spacingValue.spacingVec2Value.y : spacingValue.spacingVec2Value.x;
    XCTAssertTrue((spacingComponent == SpacingMake(0)));

    // E13: The middle group is selected.
    XCTAssertEqual(editor.focus.selectedPatch, middleGroup);
  }

  // 13. Undo again
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E14. In Canvas top group goes back to 0 spacing.
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[0], topRect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[1], topRect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[2], topRect3));

    // E15: Inspector field of Spacing component goes to 0.
    DEValue *spacingValue = [testEditor valueFromProperty:spacingPropertyForTopGroup];
    auto spacingComponent = verticalSpacing ? spacingValue.spacingVec2Value.y : spacingValue.spacingVec2Value.x;
    XCTAssertTrue((spacingComponent == SpacingMake(0)));

    // E16: The top group is selected.
    XCTAssertEqual(editor.focus.selectedPatch, topGroup);
  }

  // 14. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E17. In Canvas top group goes back to fixed spacing.
    XCTAssertTrue(_equalPositionForLayer(testEditor, fixedSpacingExpectedPositions[0], topRect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, fixedSpacingExpectedPositions[1], topRect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, fixedSpacingExpectedPositions[2], topRect3));

    // E18: Inspector field of Spacing component goes to fixed.
    DEValue *spacingValue = [testEditor valueFromProperty:spacingPropertyForTopGroup];
    auto spacingComponent = verticalSpacing ? spacingValue.spacingVec2Value.y : spacingValue.spacingVec2Value.x;
    XCTAssertTrue((spacingComponent == SpacingMake(fixedSpacing)));

    // E19: The middle group is selected.
    XCTAssertEqual(editor.focus.selectedPatch, middleGroup);
  }

  // 15. Redo again
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E20. In Canvas middle group goes back to evenly spacing.
    XCTAssertTrue(_equalPositionForLayer(testEditor, evenlySpacingExpectedPositions[0], middleRect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, evenlySpacingExpectedPositions[1], middleRect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, evenlySpacingExpectedPositions[2], middleRect3));

    // E21: Inspector field of Spacing component goes to evenly.
    DEValue *spacingValue = [testEditor valueFromProperty:spacingPropertyForMiddleGroup];
    auto spacingComponent = verticalSpacing ? spacingValue.spacingVec2Value.y : spacingValue.spacingVec2Value.x;
    XCTAssertTrue((spacingComponent == Spacing(SpacingType::AROUND, 0)));

    // E22: The bottom group is selected.
    XCTAssertEqual(editor.focus.selectedPatch, bottomGroup);
  }

  // 16. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E23. In Canvas bottom group goes back to between spacing.
    XCTAssertTrue(_equalPositionForLayer(testEditor, betweenSpacingExpectedPositions[0], bottomRect1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, betweenSpacingExpectedPositions[1], bottomRect2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, betweenSpacingExpectedPositions[2], bottomRect3));

    // E24: Inspector field of Spacing component goes to 0.
    DEValue *spacingValue = [testEditor valueFromProperty:spacingPropertyForBottomGroup];
    auto spacingComponent = verticalSpacing ? spacingValue.spacingVec2Value.y : spacingValue.spacingVec2Value.x;
    XCTAssertTrue((spacingComponent == Spacing(SpacingType::BETWEEN, 0)));

    // E25: The bottom group is selected.
    XCTAssertEqual(editor.focus.selectedPatch, bottomGroup);
  }
}

// MARK: Test 204-7
- (void)test_ChangingHorizontalSpacingOfAGroup
{
  const CGPoint initialPositions[] = {
    {102., 22.},
    {147., 22.},
    {192., 22.},
  };

  const CGPoint fixedPositions[] = {
    {82., 22.},
    {147., 22.},
    {212., 22.},
  };

  const CGPoint evenlyPositions[] = {
    {51., 22.},
    {147., 22.},
    {243., 22.},
  };

  const CGPoint betweenPositions[] = {
    {0., 22.},
    {147., 22.},
    {294., 22.},
  };

  [self testSpacingForComponent:@"X"
                   initialPositions:initialPositions
                fixedSpacingApplied:20.
      fixedSpacingExpectedPositions:fixedPositions
     evenlySpacingExpectedPositions:evenlyPositions
    betweenSpacingExpectedPositions:betweenPositions];
}

// MARK: Test 204-8
- (void)test_ChangingVerticalSpacingOfAGroup
{
  const CGPoint initialPositions[] = {
    {22., 102.},
    {22., 147.},
    {22., 192.},
  };

  const CGPoint fixedPositions[] = {
    {22., 72.},
    {22., 147.},
    {22., 222.},
  };

  const CGPoint evenlyPositions[] = {
    {22., 51.},
    {22., 147.},
    {22., 243.},
  };

  const CGPoint betweenPositions[] = {
    {22., 0.},
    {22., 147.},
    {22., 294.},
  };

  [self testSpacingForComponent:@"Y"
                   initialPositions:initialPositions
                fixedSpacingApplied:30.
      fixedSpacingExpectedPositions:fixedPositions
     evenlySpacingExpectedPositions:evenlyPositions
    betweenSpacingExpectedPositions:betweenPositions];
}

// MARK: Test 204-9
- (void)test_ChangingThePaddingOfAGroup
{
  const DEIdentifier changeMe = 130031;
  const DEIdentifier mainLayer = 101729;
  const CGPoint start = CGPointMake(72., 78);
  const CGSize baseSize = CGSizeMake(230., 230.);

  DTComposition c = DTComposition(751215).child(
    DTScreen(868573).child(DTGroup(changeMe)
                             .position(DTAbsolute(start.x, start.y))
                             .size(DTSize(baseSize.width, baseSize.height))
                             .layout({.enable = true, .padding = FloatVec4 {0., 0., 0., 0.}})
                             .child(DTGroup(mainLayer).size(DTSize(DTGrow(0.0), DTGrow(0.0))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. Select the change me! group.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:changeMe];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  auto paddingProperty = changeMeLayer.layoutPaddingProperty;
  DEValue *initialValue = [testEditor valueFromProperty:paddingProperty];
  XCTAssertTrue((initialValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 0.}), @"initial padding is 0,0,0,0");

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {start, baseSize}, mainLayer));

  NSArray<NSString *> *labels = [DEValueFormatter labelTextsForTypeInfo:paddingProperty.layerPort.typeInfo];

  // 3. Set the field labeled "T" to 10
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:10.]
                                             component:[labels indexOfObject:@"T"]
                                               forPort:paddingProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // 4. Set the field labeled "R" to 20
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:20.]
                                             component:[labels indexOfObject:@"R"]
                                               forPort:paddingProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // 5. Set the field labeled "B" to 30
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:30.]
                                             component:[labels indexOfObject:@"B"]
                                               forPort:paddingProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // 6. Set the field labeled "L" to 40
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:40.]
                                             component:[labels indexOfObject:@"L"]
                                               forPort:paddingProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  [testEditor evaluateAndWaitEditorUpdate:self];

  /*
   E1. After applying padding of (10, 20, 30, 40) on the parent group
   Visually it has to be:

   +----------10-------+
   |    +------------+ |
   |    |            | |
   | 40 |            | |
   |    |            |20
   |    |            | |
   |    |            | |
   |    +------------+ |
   |                   |
   |          30       |
   +-------------------+

   X = X + LEFT ; (72 + 40)
   Y = Y + TOP ; (78 + 10)
   W = W - (LEFT + RIGHT) ; 230 - 60
   H = H - (TOP + LEFT) ; 230 - 40
   */

  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x + 40., start.y + 10.}, {baseSize.width - 60, baseSize.height - 40}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 20., 30., 40.}));
  }

  // 7. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E2. The left padding goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x, start.y + 10.}, {baseSize.width - 20, baseSize.height - 40}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 20., 30., 0.}));
  }

  // 8. Undo again.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E3. The bottom padding goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x, start.y + 10.}, {baseSize.width - 20, baseSize.height - 10}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 20., 0., 0.}));
  }

  // 9. Undo again.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E4. The right padding goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x, start.y + 10.}, {baseSize.width, baseSize.height - 10}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 0., 0., 0.}));
  }

  // 10. Undo again.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E5. The top padding goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {start, baseSize}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 0.}));
  }

  // 11. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E6. The top padding goes back to 10
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x, start.y + 10.}, {baseSize.width, baseSize.height - 10}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 0., 0., 0.}));
  }

  // 12. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E7. The right padding goes back to 20
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x, start.y + 10.}, {baseSize.width - 20, baseSize.height - 10}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 20., 0., 0.}));
  }

  // 13. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E8. The bottom padding goes back to 30
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x, start.y + 10.}, {baseSize.width - 20, baseSize.height - 40}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 20., 30., 0.}));
  }

  // 14. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E9. The left padding goes back to 40
  {
    XCTAssertTrue(_equalBoundingRectForLayer(
      testEditor, CGRect {{start.x + 40., start.y + 10.}, {baseSize.width - 60, baseSize.height - 40}}, mainLayer));
    DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
    XCTAssertTrue((paddingValue.floatVec4Value == DEFloatVec4 {10., 20., 30., 40.}));
  }
}

// MARK: Test 204-10
- (void)test_ChangingTheMarginOfAGroup
{
  const DEIdentifier topLayer = 355113;
  const DEIdentifier rightLayer = 399601;
  const DEIdentifier bottomLayer = 718882;
  const DEIdentifier leftLayer = 144960;

  DTComposition c = DTComposition(751215).child(
    DTScreen(868573).child(DTGroup(140269)
                             .size(DTSize(260.00, 260.00))
                             .layout({.enable = true, .direction = FlexDirection::GRID})
                             .child(DTGroup(528715)
                                      .size(DTSize(130.00, 130.00))
                                      .layout({.enable = true, .alignment = DTAlign::TopRight})
                                      .child(DTGroup(topLayer)
                                               .position(DTRelative(0, 0))
                                               .size(DTSize(50.00, 30.00))
                                               .layout({.enable = true})
                                               .input("Margin", FloatVec4 {0, 0, 0, 0})))
                             .child(DTGroup(150005)
                                      .position(DTRelative(130.00, 0.00))
                                      .size(DTSize(130.00, 130.00))
                                      .layout({.enable = true, .alignment = DTAlign::BottomRight})
                                      .child(DTGroup(rightLayer)
                                               .position(DTRelative(0, 0))
                                               .size(DTSize(60.00, 30.00))
                                               .layout({.enable = true})
                                               .input("Margin", FloatVec4 {0, 0, 0, 0})))
                             .child(DTGroup(228679)
                                      .position(DTRelative(0.00, 130.00))
                                      .size(DTSize(130.00, 130.00))
                                      .layout({.enable = true})
                                      .child(DTGroup(leftLayer)
                                               .position(DTRelative(0, 0))
                                               .size(DTSize(50.00, 40.00))
                                               .layout({.enable = true})
                                               .input("Margin", FloatVec4 {0, 0, 0, 0})))
                             .child(DTGroup(123418)
                                      .position(DTRelative(0, 0))
                                      .size(DTSize(130.00, 130.00))
                                      .layout({.enable = true, .alignment = DTAlign::BottomLeft})
                                      .child(DTGroup(bottomLayer)
                                               .position(DTRelative(0, 0))
                                               .size(DTSize(60.00, 40.00))
                                               .layout({.enable = true})
                                               .input("Margin", FloatVec4 {0, 0, 0, 0})))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 0.}, {50., 30.}}, topLayer));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{200., 100.}, {60., 30.}}, rightLayer));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{0., 130.}, {50., 40.}}, leftLayer));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));

  // 1. Select the top group.
  DECanvasLayerModel *topGroup = [testEditor canvasLayerModelForIdentifier:topLayer];
  XCTAssertNotNil(topGroup, @"Couldn't find top group");
  auto topMarginProperty = topGroup.layoutMarginProperty;

  NSArray<NSString *> *labels = [DEValueFormatter labelTextsForTypeInfo:topMarginProperty.layerPort.typeInfo];

  // 3. Set the field labeled "T" to 100
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:100.]
                                             component:[labels indexOfObject:@"T"]
                                               forPort:topMarginProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // 4. Select the right group.
  DECanvasLayerModel *rightGroup = [testEditor canvasLayerModelForIdentifier:rightLayer];
  XCTAssertNotNil(rightGroup, @"Couldn't find right group");
  auto rightMarginProperty = rightGroup.layoutMarginProperty;

  // 5. Set the field labeled "R" to 70
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:70.]
                                             component:[labels indexOfObject:@"R"]
                                               forPort:rightMarginProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // 6. Select the right group.
  DECanvasLayerModel *leftGroup = [testEditor canvasLayerModelForIdentifier:leftLayer];
  XCTAssertNotNil(leftGroup, @"Couldn't find left group");
  auto leftMarginProperty = leftGroup.layoutMarginProperty;

  // 7. Set the field labeled "L" to 80
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:80.]
                                             component:[labels indexOfObject:@"L"]
                                               forPort:leftMarginProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // 8. Select the bottom group.
  DECanvasLayerModel *bottomGroup = [testEditor canvasLayerModelForIdentifier:bottomLayer];
  XCTAssertNotNil(bottomGroup, @"Couldn't find bottom group");
  auto bottomMarginProperty = bottomGroup.layoutMarginProperty;

  // 9. Set the field labeled "B" to 90
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:90.]
                                             component:[labels indexOfObject:@"B"]
                                               forPort:bottomMarginProperty.layerPort.identifier];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // E1. After applying margin on all 4 groups these are the new positions
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 100.}, {60., 30.}}, rightLayer));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 130.}, {50., 40.}}, leftLayer));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 130.}, {60., 40.}}, bottomLayer));

  // 10. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E2. Bottom margin goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:bottomMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 0.}));
  }

  // 11. Undo again.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E3. Left margin goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{0., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:leftMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 0.}));
  }

  // 12. Undo again.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E4. Right margin goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{200., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{0., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:rightMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 0.}));
  }

  // 13. Undo again.
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E5. Top margin goes back to 0
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 0.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{200., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{0., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:topMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 0.}));
  }

  // 14. Redo.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E6. Top margin goes back to 100
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{200., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{0., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:topMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {100., 0., 0., 0.}));
  }

  // 15. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E7. Right margin goes back to 70
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{0., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:rightMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 70., 0., 0.}));
  }

  // 16. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E8. Left margin goes back to 80
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 220.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:leftMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 0., 0., 80.}));
  }

  // 17. Redo again.
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E9. Bottom margin goes back to 90
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 100.}, {50., 30.}}, topLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 100.}, {60., 30.}}, rightLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{80., 130.}, {50., 40.}}, leftLayer));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, CGRect {{130., 130.}, {60., 40.}}, bottomLayer));
    DEValue *marginValue = [testEditor valueFromProperty:bottomMarginProperty];
    XCTAssertTrue((marginValue.floatVec4Value == DEFloatVec4 {0., 0., 90., 0.}));
  }
}

// MARK: Test 204-11
- (void)test_ChangingTheCapheightAndBaselineOfAGroup
{
  const DEIdentifier changeMe = 314506;
  const DEIdentifier textLayerID = 270185;
  const DEIdentifier secondaryTextLayerID = 592969;
  const DEIdentifier rect1 = 567278;
  const DEIdentifier rect2 = 470834;
  const DEIdentifier rect3 = 109858;
  const DEIdentifier rect4 = 152880;
  const DEIdentifier rect5 = 670309;

  DTComposition c = DTComposition(751215).child(
    DTScreen(348882)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(changeMe)
               .input(DELayerPortTag::LayoutWithCapHeightBaseline, false)
               .size(DTSize(265.00, 272.00))
               .layout({.enable = true, .alignment = DTAlign::TopCenter})
               .child(DTRectangle(rect1).position(DTRelative(0.00, 0.00)).size(DTSize(DTGrow(265.00), 30.00)))
               .child(DTText(textLayerID).text("This is Auto/Auto").attributes(R"([
                                   {
                                   "backgroundColor": {
                                   "W": 1,
                                   "X": 1,
                                   "Y": 0.149131,
                                   "Z": 0
                                   },
                                   "characterSpacing": -10000,
                                   "decorator": "None",
                                   "font": "System-Bold",
                                   "fontSize": 14,
                                   "lineHeight": 0,
                                   "paragraphSpacing": 0,
                                   "range": {
                                   "length": 17,
                                   "location": 0
                                   },
                                   "strokeColor": {
                                   "W": 1,
                                   "X": 0,
                                   "Y": 0,
                                   "Z": 0
                                   },
                                   "strokeWidth": 0,
                                   "textColor": {
                                   "W": 1,
                                   "X": 1,
                                   "Y": 1,
                                   "Z": 1
                                   },
                                   "transform": "None"
                                   }
                                   ])"))
               .child(DTRectangle(rect2).position(DTRelative(0.00, 47.00)).size(DTSize(DTGrow(265.00), 33.00)))
               .child(DTText(secondaryTextLayerID)
                        .position(DTRelative(0.00, 80.00))
                        .size(DTSize(DTGrow(265.00), DTGrow(72.50)))
                        .text("THIS IS GROW/GROW")
                        .attributes(R"([
                                   {
                                   "backgroundColor": {
                                   "W": 1,
                                   "X": 1,
                                   "Y": 0.729412,
                                   "Z": 0
                                   },
                                   "characterSpacing": -10000,
                                   "decorator": "None",
                                   "font": "System-Regular",
                                   "fontSize": 14,
                                   "lineHeight": 0,
                                   "paragraphSpacing": 0,
                                   "range": {
                                   "length": 17,
                                   "location": 0
                                   },
                                   "strokeColor": {
                                   "W": 1,
                                   "X": 0,
                                   "Y": 0,
                                   "Z": 0
                                   },
                                   "strokeWidth": 0,
                                   "textColor": {
                                   "W": 1,
                                   "X": 1,
                                   "Y": 1,
                                   "Z": 1
                                   },
                                   "transform": "None"
                                   }
                                   ])"))
               .child(DTRectangle(rect3).position(DTRelative(0.00, 152.50)).size(DTSize(DTGrow(265.00), DTGrow(72.50))))
               .child(DTRectangle(rect4).position(DTRelative(57.50, 225.00)).size(DTSize(150.00, 23.00)))
               .child(DTRectangle(rect5).position(DTRelative(0.00, 248.00)).size(DTSize(DTGrow(265.00), 24.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  const CGRect initialRects[] = {
    {{55., 197.5}, {265., 30.}},
    {{55., 244.5}, {265., 33.}},
    {{55., 350.}, {265., 72.5}},
    {{112.5, 422.5}, {150., 23.}},
    {{55., 445.5}, {265., 24.}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[0], rect1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[1], rect2));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[2], rect3));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[3], rect4));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[4], rect5));

  // 1. Select the change me! layer.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:changeMe];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");

  auto capHeightBaselineProperty = changeMeLayer.layoutWithCapHeightBaselineProperty;
  DEValue *initialValue = [testEditor valueFromProperty:capHeightBaselineProperty];
  XCTAssertFalse(initialValue.boolValue, @"initial capheight & baseline should be disabled");

  // 2 & 3. Change Capheight & Baseline from false to true.
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                               forPort:capHeightBaselineProperty.layerPort.identifier];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // E1: Canvas new positions
  const CGRect capRects[] = {
    {{55., 197.5}, {265., 30.}},
    {{55., 237.3642578125}, {265., 33.}},
    {{55., 346.43212890625}, {265., 76.06787109375}},
    {{112.5, 422.5}, {150., 23.}},
    {{55., 445.5}, {265., 24.}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[0], rect1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[1], rect2));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[2], rect3));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[3], rect4));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[4], rect5));

  // 4. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E2: Canvas positions goes back to initial
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[0], rect1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[1], rect2));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[2], rect3));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[3], rect4));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRects[4], rect5));
    DEValue *capValue = [testEditor valueFromProperty:capHeightBaselineProperty];
    XCTAssertFalse(capValue.boolValue);
  }

  // 5. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // E3: Canvas positions are updated to the new.
  {
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[0], rect1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[1], rect2));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[2], rect3));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[3], rect4));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, capRects[4], rect5));
    DEValue *capValue = [testEditor valueFromProperty:capHeightBaselineProperty];
    XCTAssertTrue(capValue.boolValue);
  }
}

// MARK: Test 204-12
- (void)test_SkipLayout_WithNoDefaultProperties
{
  /**
   Initial setup:

   +---106 ----+
   +-----------+---------------+
   |              28           |
   |    54     +------+        |
   |  +----+   |58x40 |        |
   |  | 47 |   |      |        |
   |25|  x |   +------+        |
   |  | 87 |                   |
   |  |    |                   |
   |  +----+                   |
   |                           |
   |                           |
   |                           |
   |                           |
   |                           |
   +---------------------------+
   */

  // E1: Apply Smart Layout to a layer with default values
  const DEIdentifier changeMe = 10830;
  const DEIdentifier rect1 = 10107;
  const DEIdentifier rect2 = 54239;

  DTComposition c = DTComposition(75121).child(
    DTScreen(86857).child(DTGroup(changeMe)
                            .size(DTSize(270.0, 270.0))
                            .child(DTRectangle(rect1).position(DTAbsolute(25.0, 54.0)).size(DTSize(47.0, 87.0)))
                            .child(DTRectangle(rect2).position(DTAbsolute(106.0, 28.0)).size(DTSize(58.0, 40.0)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // 1. Select the change me! group.
  DECanvasLayerModel *changeMeLayer = [testEditor canvasLayerModelForIdentifier:changeMe];
  DECanvasLayerModel *rect1Layer = [testEditor canvasLayerModelForIdentifier:rect1];
  DECanvasLayerModel *rect2Layer = [testEditor canvasLayerModelForIdentifier:rect2];
  XCTAssertNotNil(changeMeLayer, @"Couldn't find change me layer");
  XCTAssertNotNil(rect1Layer, @"Couldn't find rect1 layer");
  XCTAssertNotNil(rect2Layer, @"Couldn't find rect2 layer");

  // Some commonly used variables:
  DEValue *trueValue = [DEValue valueWithBool:true];
  DEValue *verticalDirectionValue = [DEValue valueWithInteger:static_cast<DEInteger>(FlexDirection::COLUMN)];
  DEValue *gridDirectionValue = [DEValue valueWithInteger:static_cast<DEInteger>(FlexDirection::GRID)];
  DEValue *topLeftAlignmentValue = [DEValue valueWithFloatVec2:DEFloatVec2 {0., 0.}];
  DEValue *bottomCenterAlignmentValue = [DEValue valueWithFloatVec2:DEFloatVec2 {.5, 1.}];
  DEValue *zeroSpacingValue = [DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({0., 0.})];
  DEValue *zeroPaddingValue = [DEValue valueWithFloatVec4:DEFloatVec4({0., 0., 0., 0.})];
  auto layoutEnabledProperty = changeMeLayer.layoutEnabledProperty;
  auto directionProperty = changeMeLayer.layoutDirectionProperty;
  auto alignmentProperty = changeMeLayer.layoutAlignmentProperty;
  auto spacingProperty = changeMeLayer.layoutSpacingProperty;
  auto paddingProperty = changeMeLayer.layoutPaddingProperty;
  auto positionProperty = changeMeLayer.positionTypeProperty;

  // 2. Assert initial values.
  DEValue *layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  DEValue *directionValue = [testEditor valueFromProperty:directionProperty];
  DEValue *alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  DEValue *spacingValue = [testEditor valueFromProperty:spacingProperty];
  DEValue *paddingValue = [testEditor valueFromProperty:paddingProperty];
  XCTAssertFalse(layoutEnabledValue.boolValue, @"initial layout enabled should be false");
  XCTAssertTrue([directionValue isEqualToDEValue:verticalDirectionValue], @"initial alignment should be Vertical");
  XCTAssertTrue([alignmentValue isEqualToDEValue:topLeftAlignmentValue], @"initial alignment should be Top Left");
  XCTAssertTrue([spacingValue isEqualToDEValue:zeroSpacingValue], @"initial spacing should be (0, 0)");
  XCTAssertTrue([paddingValue isEqualToDEValue:zeroPaddingValue], @"initial padding should be (0, 0, 0, 0)");

  // 3. Change Layout from false to true.
  DEPortValuesManager *portValuesManager = editor.modelController.portValuesManager;
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:trueValue forPort:layoutEnabledProperty.layerPort.identifier];
  [editor setSmartLayout:true
               onGroupLayer:changeMeLayer.patch
          portValuesManager:&portValuesManager
    propertyValuesInterface:testEditor
              bindingsState:testEditor.bindingsState];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  directionValue = [testEditor valueFromProperty:directionProperty];
  alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  spacingValue = [testEditor valueFromProperty:spacingProperty];
  paddingValue = [testEditor valueFromProperty:paddingProperty];
  DEValue *positionValue = [testEditor valueFromProperty:positionProperty];
  XCTAssertTrue(layoutEnabledValue.boolValue, @"new layout enabled should be true");
  XCTAssertTrue(
    ([directionValue isEqualToDEValue:[DEValue valueWithInteger:static_cast<DEInteger>(FlexDirection::ROW)]]),
    @"new alignment should be Horizontal");
  XCTAssertTrue(([alignmentValue isEqualToDEValue:[DEValue valueWithFloatVec2:DEFloatVec2 {0.5, 0.}]]),
                @"new alignment should be Top Center");
  XCTAssertTrue(
    [spacingValue isEqualToDEValue:[DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({34., 0.})]],
    @"new spacing should be (34, 0)");
  XCTAssertTrue([paddingValue isEqualToDEValue:[DEValue valueWithFloatVec4:DEFloatVec4({28., 25., 28., 25.})]],
                @"new padding should be (28, 25, 28, 25)");
  XCTAssertTrue(static_cast<PositionType>(positionValue.integerValue) == PositionType::RELATIVE,
                @"rect1 position type is not relative");
  [editor.undoManager undo];

  // E3: Apply Smart Layout to a layer but with not default properties
  // 4. Changing direction only.
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:gridDirectionValue
                                               forPort:directionProperty.layerPort.identifier];

  // Apply Smart layout.
  [editor.modelController.portValuesManager writeValue:trueValue forPort:layoutEnabledProperty.layerPort.identifier];
  [editor setSmartLayout:true
               onGroupLayer:changeMeLayer.patch
          portValuesManager:&portValuesManager
    propertyValuesInterface:testEditor
              bindingsState:testEditor.bindingsState];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  directionValue = [testEditor valueFromProperty:directionProperty];
  alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  spacingValue = [testEditor valueFromProperty:spacingProperty];
  paddingValue = [testEditor valueFromProperty:paddingProperty];
  positionValue = [testEditor valueFromProperty:positionProperty];
  XCTAssertTrue(layoutEnabledValue.boolValue, @"new layout enabled should be true");
  XCTAssertTrue([directionValue isEqualToDEValue:gridDirectionValue], @"new alignment should be Grid");
  XCTAssertTrue([alignmentValue isEqualToDEValue:topLeftAlignmentValue], @"new alignment should be Top Left");
  XCTAssertTrue([spacingValue isEqualToDEValue:zeroSpacingValue], @"new spacing should be (0, 0)");
  XCTAssertTrue([paddingValue isEqualToDEValue:zeroPaddingValue], @"new padding should be (0, 0, 0, 0)");
  XCTAssertTrue(static_cast<PositionType>(positionValue.integerValue) == PositionType::RELATIVE,
                @"rect1 position type is not relative");
  [editor.undoManager undo];

  // 5. Changing alignment only (Bottom Center).
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:bottomCenterAlignmentValue
                                               forPort:alignmentProperty.layerPort.identifier];

  // Apply Smart layout.
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                               forPort:layoutEnabledProperty.layerPort.identifier];
  [editor setSmartLayout:true
               onGroupLayer:changeMeLayer.patch
          portValuesManager:&portValuesManager
    propertyValuesInterface:testEditor
              bindingsState:testEditor.bindingsState];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  directionValue = [testEditor valueFromProperty:directionProperty];
  alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  spacingValue = [testEditor valueFromProperty:spacingProperty];
  paddingValue = [testEditor valueFromProperty:paddingProperty];
  positionValue = [testEditor valueFromProperty:positionProperty];
  XCTAssertTrue(layoutEnabledValue.boolValue, @"new layout enabled should be true");
  XCTAssertTrue([directionValue isEqualToDEValue:verticalDirectionValue], @"new alignment should be Vertical");
  XCTAssertTrue([alignmentValue isEqualToDEValue:bottomCenterAlignmentValue], @"new alignment should be Bottom Center");
  XCTAssertTrue([spacingValue isEqualToDEValue:zeroSpacingValue], @"new spacing should be (0, 0)");
  XCTAssertTrue([paddingValue isEqualToDEValue:zeroPaddingValue], @"new padding should be (0, 0, 0, 0)");
  XCTAssertTrue(static_cast<PositionType>(positionValue.integerValue) == PositionType::RELATIVE,
                @"rect1 position type is not relative");
  [editor.undoManager undo];

  // 6. Changing spacing only.
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({20., 50.})]
       forPort:spacingProperty.layerPort.identifier];

  // Apply Smart layout.
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                               forPort:layoutEnabledProperty.layerPort.identifier];
  [editor setSmartLayout:true
               onGroupLayer:changeMeLayer.patch
          portValuesManager:&portValuesManager
    propertyValuesInterface:testEditor
              bindingsState:testEditor.bindingsState];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  directionValue = [testEditor valueFromProperty:directionProperty];
  alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  spacingValue = [testEditor valueFromProperty:spacingProperty];
  paddingValue = [testEditor valueFromProperty:paddingProperty];
  positionValue = [testEditor valueFromProperty:positionProperty];
  XCTAssertTrue(layoutEnabledValue.boolValue, @"new layout enabled should be true");
  XCTAssertTrue([directionValue isEqualToDEValue:verticalDirectionValue], @"new alignment should be Vertical");
  XCTAssertTrue([alignmentValue isEqualToDEValue:topLeftAlignmentValue], @"new alignment should be Top Left");
  XCTAssertTrue(
    [spacingValue isEqualToDEValue:[DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({20., 50.})]],
    @"new spacing should be (20, 50)");
  XCTAssertTrue([paddingValue isEqualToDEValue:zeroPaddingValue], @"new padding should be (0, 0, 0, 0)");
  XCTAssertTrue(static_cast<PositionType>(positionValue.integerValue) == PositionType::RELATIVE,
                @"rect1 position type is not relative");
  [editor.undoManager undo];

  // 7. Changing padding only.
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec4:DEFloatVec4({5., 10., 15., 20.})]
                                               forPort:paddingProperty.layerPort.identifier];

  // Apply Smart layout.
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                               forPort:layoutEnabledProperty.layerPort.identifier];
  [editor setSmartLayout:true
               onGroupLayer:changeMeLayer.patch
          portValuesManager:&portValuesManager
    propertyValuesInterface:testEditor
              bindingsState:testEditor.bindingsState];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  directionValue = [testEditor valueFromProperty:directionProperty];
  alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  spacingValue = [testEditor valueFromProperty:spacingProperty];
  paddingValue = [testEditor valueFromProperty:paddingProperty];
  positionValue = [testEditor valueFromProperty:positionProperty];
  XCTAssertTrue(layoutEnabledValue.boolValue, @"new layout enabled should be true");
  XCTAssertTrue([directionValue isEqualToDEValue:verticalDirectionValue], @"new alignment should be Vertical");
  XCTAssertTrue([alignmentValue isEqualToDEValue:topLeftAlignmentValue], @"new alignment should be Top Left");
  XCTAssertTrue([spacingValue isEqualToDEValue:zeroSpacingValue], @"new spacing should be (0, 0)");
  XCTAssertTrue([paddingValue isEqualToDEValue:[DEValue valueWithFloatVec4:DEFloatVec4({5., 10., 15., 20.})]],
                @"new padding should be (0, 0, 0, 0)");
  XCTAssertTrue(static_cast<PositionType>(positionValue.integerValue) == PositionType::RELATIVE,
                @"rect1 position type is not relative");
  [editor.undoManager undo];

  // 8. Changing all values.
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:gridDirectionValue
                                               forPort:directionProperty.layerPort.identifier];
  [editor.modelController.portValuesManager writeValue:bottomCenterAlignmentValue
                                               forPort:alignmentProperty.layerPort.identifier];
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({20., 50.})]
       forPort:spacingProperty.layerPort.identifier];
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec4:DEFloatVec4({5., 10., 15., 20.})]
                                               forPort:paddingProperty.layerPort.identifier];

  // Apply Smart layout.
  [editor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                               forPort:layoutEnabledProperty.layerPort.identifier];
  [editor setSmartLayout:true
               onGroupLayer:changeMeLayer.patch
          portValuesManager:&portValuesManager
    propertyValuesInterface:testEditor
              bindingsState:testEditor.bindingsState];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [testEditor evaluateAndWaitEditorUpdate:self];

  layoutEnabledValue = [testEditor valueFromProperty:layoutEnabledProperty];
  directionValue = [testEditor valueFromProperty:directionProperty];
  alignmentValue = [testEditor valueFromProperty:alignmentProperty];
  spacingValue = [testEditor valueFromProperty:spacingProperty];
  paddingValue = [testEditor valueFromProperty:paddingProperty];
  positionValue = [testEditor valueFromProperty:positionProperty];
  XCTAssertTrue(layoutEnabledValue.boolValue, @"new layout enabled should be true");
  XCTAssertTrue([directionValue isEqualToDEValue:gridDirectionValue], @"new alignment should be Grid");
  XCTAssertTrue([alignmentValue isEqualToDEValue:bottomCenterAlignmentValue], @"new alignment should be Bottom Center");
  XCTAssertTrue(
    [spacingValue isEqualToDEValue:[DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({20., 50.})]],
    @"new spacing should be (20, 50)");
  XCTAssertTrue([paddingValue isEqualToDEValue:[DEValue valueWithFloatVec4:DEFloatVec4({5., 10., 15., 20.})]],
                @"new padding should be (0, 0, 0, 0)");
  XCTAssertTrue(static_cast<PositionType>(positionValue.integerValue) == PositionType::RELATIVE,
                @"rect1 position type is not relative");
}

@end
