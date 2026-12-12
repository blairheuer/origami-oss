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
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEModelController+Query.h>
#import <EditorLib/DEPortModel+Layout.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorUtils/DEUndoManager.h>
#import <LayerHierarchyLib/DEFlattenedLayerHierarchyModel.h>
#import <LayerHierarchyLib/DELayerListManipulationController.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerLayoutContextUtils.h>
#import <Model/DEPatchEditorData.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>

@interface RearrangingLayersInsideLayoutContainersTests : XCTestCase

@end

using namespace diamond::engine;

@implementation RearrangingLayersInsideLayoutContainersTests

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

static BOOL _equalLayerIdentifiersForContainer(const DEIdentifier identifier,
                                               DEPatchContainer *const container,
                                               NSArray<NSNumber *> *const expected)
{
  DELayer *layer = [container.layerHierarchy find:identifier];
  if (!layer) {
    NSLog(@"layer %llu could not be found in container", identifier);
    return NO;
  }

  NSArray<NSNumber *> *sublayerIds = [layer.sublayers map:^id _Nonnull(DELayer *_Nonnull object) {
    return @(object.identifier);
  }];

  if (![sublayerIds isEqualToArray:expected]) {
    NSLog(@"sublayers %@ for container %llu don't match the expected %@", sublayerIds, identifier, expected);
    return NO;
  }
  return YES;
}

// MARK: Test 205-1
- (void)test_MovingRelativeLayer_toADifferentIndex_inTheSameParent
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R2 = 1002;
  const DEIdentifier groupID = 29059;

  DTComposition c = DTComposition(75121).child(
    DTScreen(33709)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(groupID)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center})
               .child(DTRectangle(R1).position(DTRelative(87.50, 67.50)).size(DTSize(60.00, 30.00)))
               .child(DTRectangle(R3).position(DTRelative(47.50, 97.50)).size(DTSize(140.00, 30.00)))
               .child(DTRectangle(R4).position(DTRelative(27.50, 127.50)).size(DTSize(180.00, 30.00)))
               .child(DTRectangle(R2).position(DTRelative(67.50, 157.50)).size(DTSize(100.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DERoot *currentRoot = editor.modelController.composition.root;

  // The order in the layer hierarchy is reversed, so the model should have this:
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R2), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, initialSublayerIds));

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {87.50, 67.50}},
    {R2, {67.50, 157.50}},
    {R3, {47.50, 97.50}},
    {R4, {27.50, 127.50}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));

  // 1. In the layer list click and drag the layer R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it between R1 and R3
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(groupID)
                             atIndex:1
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // E2. The layer hierarchy is now R1, R2, R3, R4
  currentRoot = editor.modelController.composition.root;

  NSArray<NSNumber *> *finalSublayerIds = @[ @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, finalSublayerIds));

  // E3: Canvas got updated positions:
  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, {87.50, 67.50}},
    {R2, {67.50, 97.50}},
    {R3, {47.50, 127.50}},
    {R4, {27.50, 157.50}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E4: In the layer list R2 goes back to the bottom
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, initialSublayerIds));

    // E5 & E7: R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // E6: Canvas goes back to how it started, R2 at the bottom
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E8: In the layer list R2 goes back to the second spot
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, finalSublayerIds));

    // E9 & E11: R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // E10: Canvas shows the layers ordered from smaller to bigger
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
  }
}

// MARK: Test 205-2
- (void)test_MovingRelativeLayer_FromALayoutGroup_toANonLayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R2 = 1002;
  const DEIdentifier layoutGroup = 29059;
  const DEIdentifier nonLayoutGroup = 14437;

  DTComposition c = DTComposition(75121).child(
    DTScreen(11711)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(nonLayoutGroup)
               .size(DTSize(235.00, 255.00))
               .child(DTRectangle(R1).position(DTAbsolute(143.00, 73.00)).size(DTSize(60.00, 30.00)))
               .child(DTRectangle(R3).position(DTAbsolute(14.00, 127.00)).size(DTSize(140.00, 30.00)))
               .child(DTRectangle(R4).position(DTAbsolute(27.00, 180.00)).size(DTSize(180.00, 30.00))))
      .child(DTGroup(layoutGroup)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center})
               .child(DTRectangle(R2).position(DTRelative(67.50, 112.50)).size(DTSize(100.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {143., 73.}},
    {R2, {67.5, 112.5}},
    {R3, {14., 127.}},
    {R4, {27., 180.}},
  };

  CGRect absoluteR2Rect = CGRectMake(137.5, 446., 100., 30.);

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));

  // initialPositions just checks the relative position with the current parent, but for R2 we also want to know the absolute position.
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, initialSublayerIds));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it between R1 and R3
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(nonLayoutGroup)
                             atIndex:1
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: Canvas got updated

  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, {143., 73.}},
    {R2, {67.5, 367.5}},
    {R3, {14., 127.}},
    {R4, {27., 180.}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));

  // The Absolute position of R2 should not change.
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  NSArray<NSNumber *> *finalSublayerIds = @[ @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, finalSublayerIds));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E4: In the layer list R2 goes back to the layout group
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, initialSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(layoutGroup, currentRoot, @[ @(R2) ]));

    // E5 & E7: R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // E6: Canvas goes back to how it started, R2 at the bottom
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));

    // The Absolute position of R2 should not change.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E8: In the layer list R2 goes back to the non-layout group at index 1.
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, finalSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(layoutGroup, currentRoot, @[]));

    // E9 & E11: R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // E10: Canvas shows the layers ordered from smaller to bigger
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));

    // The Absolute position of R2 should not change.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-3
- (void)test_MovingRelativeLayer_FromALayoutGroup_toADifferentLayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R2 = 1002;
  const DEIdentifier EyesID = 146433;
  const DEIdentifier MouthID = 126961;
  const DEIdentifier LayoutGroup1 = 209380;
  const DEIdentifier LayoutGroup2 = 504164;

  DTComposition c = DTComposition(751215).child(
    DTScreen(335799)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(LayoutGroup1)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true,
                        .alignment = DTAlign::RightMiddle,
                        .spacing = SpacingVec2Make(0, 23.),
                        .padding = FloatVec4 {0.00, 28.00, 0.00, 14.00}})
               .child(DTGroup(R1).size(DTSize(60.00, 30.00)))
               .child(DTGroup(R3).size(DTSize(140.00, 30.00)))
               .child(DTGroup(R4).size(DTSize(180.00, 30.00))))
      .child(DTGroup(LayoutGroup2)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center})
               .child(DTGroup(EyesID).position(DTRelative(35.00, 34.50)).size(DTSize(165.00, 78.00)))
               .child(DTGroup(R2)
                        .position(DTRelative(67.50, 112.50))
                        .size(DTSize(100.00, 30.00))
                        .layout({.enable = true,
                                 .alignment = DTAlign::RightMiddle,
                                 .padding = FloatVec4 {0.00, 10.00, 0.00, 0.00}}))
               .child(DTGroup(MouthID).size(DTSize(165.00, 78.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {147., 59.5}},
    {R3, {67., 112.5}},
    {R4, {27., 165.5}},
    {R2, {67.5, 112.5}},
    {EyesID, {35., 34.5}},
    {MouthID, {35., 142.5}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[EyesID], EyesID));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[MouthID], MouthID));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, initialSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(MouthID), @(R2), @(EyesID) ]));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it between R1 and R3
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(LayoutGroup1)
                             atIndex:1
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: Canvas got updated
  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, {147., 33.}},
    {R2, {107., 86.}},
    {R3, {67., 139.}},
    {R4, {27., 192.}},
    {EyesID, {35., 49.5}},
    {MouthID, {35., 127.5}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[EyesID], EyesID));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[MouthID], MouthID));

  NSArray<NSNumber *> *finalSublayerIds = @[ @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, finalSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(MouthID), @(EyesID) ]));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E4: In the layer list R2 goes back to the layout group
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, initialSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(MouthID), @(R2), @(EyesID) ]));

    // E5 & E7: R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // E6: Canvas goes back to how it started, R2 between Eyes and Mouth
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[EyesID], EyesID));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[MouthID], MouthID));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // E8: In the layer list R2 goes back to the layout group
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, finalSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(MouthID), @(EyesID) ]));

    // E9 & E11: R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // E12: R2 is between R1 and R3
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[EyesID], EyesID));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[MouthID], MouthID));
  }
}

// MARK: Test 205-4
- (void)test_MovingAnAbsoluteLayer_FromALayoutGroup_toADifferentIndex_inTheSameGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R5 = 1005;
  const DEIdentifier LayoutGroup = 3333;

  DTComposition c = DTComposition(751215).child(
    DTScreen(162649)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(LayoutGroup)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 21.)})
               .child(DTRectangle(R1).position(DTRelative(45.50, 30.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R3).position(DTRelative(45.50, 84.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R4).position(DTRelative(45.50, 138.00)).size(DTSize(144.00, 33.00)))
               .child(DTText(R2)
                        .position(DTAbsolute(7.00, 97.00))
                        .text("UNIT\nABSOLUTE")
                        .input(DELayerPortTag::FontName, "Arial-BoldMT")
                        .input("Font Size", 27.))
               .child(DTRectangle(R5).position(DTRelative(45.50, 192.00)).size(DTSize(144.00, 33.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {45.5, 30.}},
    {R2, {7., 97.}},
    {R3, {45.5, 84.}},
    {R4, {45.5, 138.}},
    {R5, {45.5, 192.}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

  CGRect absoluteR2Rect = CGRectMake(77., 303., 149., 68.5);
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R5), @(R2), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, initialSublayerIds));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it between R1 and R3
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(LayoutGroup)
                             atIndex:1
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: All positions should remain the same, the relative ones and the absolute too.
  // But the order in the layer list and the drawing order should be updated.

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  NSArray<NSNumber *> *finalSublayerIds = @[ @(R5), @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, finalSublayerIds));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 goes back between R4 and R5
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, initialSublayerIds));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 is now between R1 and R3
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, finalSublayerIds));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-5
- (void)test_MovingAnAbsoluteLayer_FromALayoutGroup_toANonLayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R5 = 1005;
  const DEIdentifier R6 = 1006;
  const DEIdentifier R7 = 1007;
  const DEIdentifier nonLayoutGroup = 14437;
  const DEIdentifier LayoutGroup = 3333;

  DTComposition c = DTComposition(751215).child(
    DTScreen(162649)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(LayoutGroup)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 21.)})
               .child(DTRectangle(R1).position(DTRelative(45.50, 30.00)).size(DTSize(144.00, 33.00)))
               .child(DTText(R2)
                        .position(DTAbsolute(7.00, 97.00))
                        .text("UNIT\nABSOLUTE")
                        .input(DELayerPortTag::FontName, "Arial-BoldMT")
                        .input("Font Size", 27.))
               .child(DTRectangle(R3).position(DTRelative(45.50, 84.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R4).position(DTRelative(45.50, 138.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R5).position(DTRelative(45.50, 192.00)).size(DTSize(144.00, 33.00))))
      .child(DTGroup(nonLayoutGroup)
               .size(DTSize(235.00, 255.00))
               .child(DTRectangle(R6).position(DTAbsolute(79.00, 80.00)).size(DTSize(140.00, 30.00)))
               .child(DTRectangle(R7).position(DTAbsolute(15.00, 133.00)).size(DTSize(180.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {45.5, 30.}},
    {R2, {7., 97.}},
    {R3, {45.5, 84.}},
    {R4, {45.5, 138.}},
    {R5, {45.5, 192.}},
    {R6, {79., 80.}},
    {R7, {15., 133.}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

  CGRect absoluteR2Rect = CGRectMake(77., 175.5, 149., 68.5);
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R5), @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, initialSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R7), @(R6) ]));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it at the top index on the non-layout group.
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(nonLayoutGroup)
                             atIndex:0
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // The relative final positions are all the same except for R2.
  // However the absolute position of R2 should remain unchanged in all the test.

  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, initialPositions[R1]},
    {R2, {7., -158.}},
    {R3, initialPositions[R3]},
    {R4, initialPositions[R4]},
    {R5, initialPositions[R5]},
    {R6, initialPositions[R6]},
    {R7, initialPositions[R7]},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  // Also the layer list and order of layers should be updated.
  NSArray<NSNumber *> *finalSublayerIds = @[ @(R5), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, finalSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R7), @(R6), @(R2) ]));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 goes back between R1 and R3
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, initialSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R7), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 is now at the first position in the non-layout group.
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, finalSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R7), @(R6), @(R2) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-6
- (void)test_MovingAnAbsoluteLayer_FromALayoutGroup_toADifferentLayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R5 = 1005;
  const DEIdentifier R6 = 1006;
  const DEIdentifier R7 = 1007;
  const DEIdentifier LayoutGroup1 = 14437;
  const DEIdentifier LayoutGroup2 = 3333;

  DTComposition c = DTComposition(751215).child(
    DTScreen(162649)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(LayoutGroup1)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 21.)})
               .child(DTRectangle(R1).position(DTRelative(45.50, 30.00)).size(DTSize(144.00, 33.00)))
               .child(DTText(R2)
                        .position(DTAbsolute(7.00, 97.00))
                        .text("ABSOLUTE\nUNIT")
                        .input(DELayerPortTag::FontName, "Arial-BoldMT")
                        .input("Font Size", 27.))
               .child(DTRectangle(R3).position(DTRelative(45.50, 84.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R4).position(DTRelative(45.50, 138.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R5).position(DTRelative(45.50, 192.00)).size(DTSize(144.00, 33.00))))
      .child(DTGroup(LayoutGroup2)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 130.)})
               .child(DTRectangle(R6).position(DTRelative(47.50, 32.50)).size(DTSize(140.00, 30.00)))
               .child(DTRectangle(R7).position(DTRelative(27.50, 192.50)).size(DTSize(180.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {45.5, 30.}},
    {R2, {7., 97.}},
    {R3, {45.5, 84.}},
    {R4, {45.5, 138.}},
    {R5, {45.5, 192.}},
    {R6, {47.5, 32.5}},
    {R7, {27.5, 192.5}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

  CGRect absoluteR2Rect = CGRectMake(77., 175.5, 149., 68.5);

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R5), @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, initialSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R7), @(R6) ]));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it below R7
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(LayoutGroup2)
                             atIndex:2
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // The relative final positions are all the same except for R2.
  // However the absolute position of R2 should remain unchanged in all the test.

  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, initialPositions[R1]},
    {R2, {7., -158.}},
    {R3, initialPositions[R3]},
    {R4, initialPositions[R4]},
    {R5, initialPositions[R5]},
    {R6, initialPositions[R6]},
    {R7, initialPositions[R7]},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  // Also the layer list and order of layers should be updated.
  NSArray<NSNumber *> *finalSublayerIds = @[ @(R5), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, finalSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R2), @(R7), @(R6) ]));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 goes back between R1 and R3
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, initialSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R7), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 is now at the last position in the second layout group.
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, finalSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R2), @(R7), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-7
- (void)test_MovingAnAbsoluteLayer_FromANonLayoutGroup_toADifferentIndex_inTheSameGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R5 = 1005;
  const DEIdentifier groupID = 110821;

  DTComposition c = DTComposition(751215).child(
    DTScreen(406166)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(groupID)
               .size(DTSize(235.00, 255.00))
               .child(DTRectangle(R1).position(DTAbsolute(88.00, 31.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R3).position(DTAbsolute(31.00, 84.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R4).position(DTAbsolute(71.00, 138.00)).size(DTSize(144.00, 33.00)))
               .child(DTText(R2)
                        .position(DTAbsolute(7.00, 97.00))
                        .text("UNIT\nABSOLUTE")
                        .input(DELayerPortTag::FontName, "Arial-BoldMT")
                        .input("Font Size", 27.))
               .child(DTRectangle(R5).position(DTAbsolute(31.00, 194.00)).size(DTSize(144.00, 33.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {88., 31.}},
    {R3, {31., 84.}},
    {R2, {7., 97.}},
    {R4, {71., 138.}},
    {R5, {31., 194.}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

  CGRect absoluteR2Rect = CGRectMake(77., 303., 149., 68.5);
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R5), @(R2), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, initialSublayerIds));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it between R1 and R2
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(groupID)
                             atIndex:1
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // All positions should be unchanged.

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  // Also the layer list and order of layers should be updated.
  NSArray<NSNumber *> *finalSublayerIds = @[ @(R5), @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, finalSublayerIds));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 goes back between R4 and R5
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, initialSublayerIds));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 is now between R1 and R2
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, finalSublayerIds));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-8
- (void)test_MovingAnAbsoluteLayer_FromANonLayoutGroup_toADifferentNonLayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R5 = 1005;
  const DEIdentifier R6 = 1006;
  const DEIdentifier R7 = 1007;
  const DEIdentifier nonLayoutGroup1 = 14437;
  const DEIdentifier nonLayoutGroup2 = 3333;

  DTComposition c = DTComposition(751215).child(
    DTScreen(177168)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(nonLayoutGroup1)
               .size(DTSize(235.00, 255.00))
               .child(DTRectangle(R1).position(DTAbsolute(88.00, 31.00)).size(DTSize(144.00, 33.00)))
               .child(DTText(R2)
                        .position(DTAbsolute(7.00, 97.00))
                        .text("UNIT\nABSOLUTE")
                        .input(DELayerPortTag::FontName, "Arial-BoldMT")
                        .input("Font Size", 27.))
               .child(DTRectangle(R3).position(DTAbsolute(31.00, 84.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R4).position(DTAbsolute(71.00, 138.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R5).position(DTAbsolute(31.00, 194.00)).size(DTSize(144.00, 33.00))))
      .child(DTGroup(nonLayoutGroup2)
               .size(DTSize(235.00, 255.00))
               .child(DTRectangle(R6).position(DTAbsolute(79.00, 80.00)).size(DTSize(140.00, 30.00)))
               .child(DTRectangle(R7).position(DTAbsolute(15.00, 133.00)).size(DTSize(180.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {88., 31.}},
    {R2, {7., 97.}},
    {R3, {31., 84.}},
    {R4, {71., 138.}},
    {R5, {31., 194.}},
    {R6, {79., 80.}},
    {R7, {15., 133.}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

  CGRect absoluteR2Rect = CGRectMake(77., 175.5, 149., 68.5);
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R5), @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup1, currentRoot, initialSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup2, currentRoot, @[ @(R7), @(R6) ]));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it between R6 and R7
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(nonLayoutGroup2)
                             atIndex:1
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // The relative final positions are all the same except for R2.
  // However the absolute position of R2 should remain unchanged in all the test.

  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, initialPositions[R1]},
    {R2, {7., -158.}},
    {R3, initialPositions[R3]},
    {R4, initialPositions[R4]},
    {R5, initialPositions[R5]},
    {R6, initialPositions[R6]},
    {R7, initialPositions[R7]},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  // Also the layer list and order of layers should be updated.
  NSArray<NSNumber *> *finalSublayerIds = @[ @(R5), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup1, currentRoot, finalSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup2, currentRoot, @[ @(R7), @(R2), @(R6) ]));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 goes back between R1 and R3
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup1, currentRoot, initialSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup2, currentRoot, @[ @(R7), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 is now in the non-layout group between R6 and R7.
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup1, currentRoot, finalSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup2, currentRoot, @[ @(R7), @(R2), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-9
- (void)test_MovingAnAbsoluteLayer_FromANonLayoutGroup_toALayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier R3 = 1003;
  const DEIdentifier R4 = 1004;
  const DEIdentifier R5 = 1005;
  const DEIdentifier R6 = 1006;
  const DEIdentifier R7 = 1007;
  const DEIdentifier nonLayoutGroup = 14437;
  const DEIdentifier LayoutGroup = 3333;

  DTComposition c = DTComposition(751215).child(
    DTScreen(177168)
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(nonLayoutGroup)
               .size(DTSize(235.00, 255.00))
               .child(DTRectangle(R1).position(DTAbsolute(88.00, 31.00)).size(DTSize(144.00, 33.00)))
               .child(DTText(R2)
                        .position(DTAbsolute(7.00, 97.00))
                        .text("UNIT\nABSOLUTE")
                        .input(DELayerPortTag::FontName, "Arial-BoldMT")
                        .input("Font Size", 27.))
               .child(DTRectangle(R3).position(DTAbsolute(31.00, 84.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R4).position(DTAbsolute(71.00, 138.00)).size(DTSize(144.00, 33.00)))
               .child(DTRectangle(R5).position(DTAbsolute(31.00, 194.00)).size(DTSize(144.00, 33.00))))
      .child(DTGroup(LayoutGroup)
               .size(DTSize(235.00, 255.00))
               .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 130.)})
               .child(DTRectangle(R6).position(DTRelative(47.50, 32.50)).size(DTSize(140.00, 30.00)))
               .child(DTRectangle(R7).position(DTRelative(27.50, 192.50)).size(DTSize(180.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGPoint> initialPositions = {
    {R1, {88., 31.}},
    {R2, {7., 97.}},
    {R3, {31., 84.}},
    {R4, {71., 138.}},
    {R5, {31., 194.}},
    {R6, {47.5, 32.5}},
    {R7, {27.5, 192.5}},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

  CGRect absoluteR2Rect = CGRectMake(77., 175.5, 149., 68.5);
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // Layer hierarchy is written in reverse order.
  NSArray<NSNumber *> *initialSublayerIds = @[ @(R5), @(R4), @(R3), @(R2), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, initialSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R7), @(R6) ]));

  // 1. Click on R2
  [editor setFocus:[DEEditorFocus layerPatch:R2]];

  // 2. And drop it below R7
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R2) ]
                       toParentLayer:@(LayoutGroup)
                             atIndex:2
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // The relative final positions are all the same except for R2.
  // However the absolute position of R2 should remain unchanged in all the test.

  std::map<DEIdentifier, CGPoint> finalPositions = {
    {R1, initialPositions[R1]},
    {R2, {7., -158.}},
    {R3, initialPositions[R3]},
    {R4, initialPositions[R4]},
    {R5, initialPositions[R5]},
    {R6, initialPositions[R6]},
    {R7, initialPositions[R7]},
  };

  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
  XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));

  // Also the layer list and order of layers should be updated.
  NSArray<NSNumber *> *finalSublayerIds = @[ @(R5), @(R4), @(R3), @(R1) ];
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, finalSublayerIds));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2), @(R7), @(R6) ]));

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 goes back between R1 and R3
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, initialSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R7), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, initialPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    // In the layer list R2 is now in the layout group at the last position.
    currentRoot = editor.modelController.composition.root;
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, finalSublayerIds));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2), @(R7), @(R6) ]));

    // R2 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R2);

    // Canvas should keep all positions the same
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R1], R1));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R2], R2));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R3], R3));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R4], R4));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R5], R5));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R6], R6));
    XCTAssertTrue(_equalPositionForLayer(testEditor, finalPositions[R7], R7));

    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, absoluteR2Rect, R2));
  }
}

// MARK: Test 205-10
- (void)test_MovingAnAutoSizedLayer_FromALayoutGroup_toANonLayoutGroup
{
  const DEIdentifier R1 = 1001;
  const DEIdentifier R2 = 1002;
  const DEIdentifier nonLayoutGroup = 14437;
  const DEIdentifier LayoutGroup = 3333;

  DTComposition c = DTComposition().child(
    DTScreen()
      .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 109.)})
      .child(
        DTGroup(LayoutGroup)
          .size(DTSize(289.00, 172.00))
          .layout({.enable = true, .alignment = DTAlign::Center})
          .child(
            DTGroup(R1)
              .position(DTRelative(50.00, 29.00))
              .size(DTSize(DTAuto(0.), DTAuto(0.)))
              .layout({.enable = true, .alignment = DTAlign::Center})
              .child(DTGroup()
                       .position(DTRelative(27.00, 0.00))
                       .size(DTSize(135.00, 32.00))
                       .layout({.enable = true, .alignment = DTAlign::BottomCenter}))
              .child(DTGroup()
                       .position(DTRelative(0.00, 32.00))
                       .size(DTSize(189.00, 58.00))
                       .layout({.enable = true, .alignment = DTAlign::Center}))
              .child(DTGroup()
                       .position(DTRelative(0.00, 90.00))
                       .size(DTSize(DTGrow(189.00), DTAuto(24.00)))
                       .layout({.enable = true, .direction = FlexDirection::ROW, .alignment = DTAlign::BottomCenter})
                       .child(DTRectangle().position(DTRelative(83.00, 0.00)).size(DTSize(23.00, 24.00))))))
      .child(DTGroup(nonLayoutGroup)
               .size(DTSize(289.00, 166.00))
               .child(DTRectangle(R2).position(DTAbsolute(54.00, 136.00)).size(DTSize(180.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  std::map<DEIdentifier, CGRect> initialBounds = {
    {R1, {{93., 139.}, {189., 114.}}},
    {R2, {{97., 527.}, {180., 30.}}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // layout-group has R1 and non-layout group has R2
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R1) ]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R2) ]));

  DECanvasLayerModel *r1Layer = [testEditor canvasLayerModelForIdentifier:R1];
  XCTAssertNotNil(r1Layer);

  DECanvasProperty *positionProperty = r1Layer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position");

  DECanvasProperty *sizeProperty = r1Layer.sizeProperty;
  XCTAssertNotNil(sizeProperty, @"Couldn't find size");

  BOOL (^isPortEditable)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(r1Layer.patch),
                                                  testEditor.currentContainer,
                                                  editor.modelController.portValuesManager,
                                                  editor.modelController.mainLookup);
    return [port isEditableWithLayoutSystem:layoutContext.layoutEnabledOnParent
                       absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem];
  };

  // R1 Position should be Auto, Auto
  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

  // 1. Click on R1
  [editor setFocus:[DEEditorFocus layerPatch:R1]];

  // 2. And drop it above R2 in the non-layout group
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R1) ]
                       toParentLayer:@(nonLayoutGroup)
                             atIndex:0
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: Absolute positions of both R1 and R2 should remain unchanged
  // And both are now siblings with nonLayoutGroup as their parent.

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R2), @(R1) ]));

  // E4: Position is now absolute and should be {50., -252}
  // Size should be Auto, Auto
  DEFloatVec2 relativePosition = DEFloatVec2 {.x = 50., .y = -252.};
  {
    XCTAssertTrue(isPortEditable(r1Layer.positionProperty.layerPort), @"position should be editable");

    DEValue *posVal = [testEditor valueFromProperty:positionProperty];
    XCTAssertTrue(posVal.floatVec2Value == relativePosition);

    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.isAuto());
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.isAuto());
  }

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // E5: R1 goes back to layoutGroup
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R1) ]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R2) ]));

    // E6 & E8: R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // E7: Absolute Positions should remain unchanged
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.isAuto());
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.isAuto());
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // E8: R1 goes to non-layout group
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R2), @(R1) ]));

    // E9 & E11: R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // E10: Absolute Positions should remain unchanged
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

    XCTAssertTrue(isPortEditable(r1Layer.positionProperty.layerPort), @"position should be editable");

    DEValue *posVal = [testEditor valueFromProperty:positionProperty];
    XCTAssertTrue(posVal.floatVec2Value == relativePosition);

    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.isAuto());
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.isAuto());
  }
}

// MARK: Test 205-11
- (void)test_MovingAnAutoSizedLayer_FromANonLayoutGroup_toLayoutGroup
{
  const DEIdentifier R1 = 123451;
  const DEIdentifier R2 = 543202;
  const DEIdentifier nonLayoutGroup = 114437;
  const DEIdentifier LayoutGroup = 393731;

  DTComposition c = DTComposition().child(
    DTScreen()
      .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 109.)})
      .child(
        DTGroup(nonLayoutGroup)
          .size(DTSize(289.00, 172.00))
          .child(
            DTGroup(R1)
              .position(DTAbsolute(26.00, 45.00))
              .size(DTSize(DTAuto(0.), DTAuto(0.)))
              .layout({.enable = true, .alignment = DTAlign::Center})
              .child(DTGroup()
                       .position(DTRelative(27.00, 0.00))
                       .size(DTSize(135.00, 32.00))
                       .layout({.enable = true, .alignment = DTAlign::BottomCenter}))
              .child(DTGroup()
                       .position(DTRelative(0.00, 32.00))
                       .size(DTSize(189.00, 58.00))
                       .layout({.enable = true, .alignment = DTAlign::Center}))
              .child(DTGroup()
                       .position(DTRelative(0.00, 90.00))
                       .size(DTSize(DTGrow(189.00), DTAuto(24.00)))
                       .layout({.enable = true, .direction = FlexDirection::ROW, .alignment = DTAlign::BottomCenter})
                       .child(DTRectangle().position(DTRelative(83.00, 0.00)).size(DTSize(23.00, 24.00))))))
      .child(DTGroup(LayoutGroup)
               .layout({.enable = true, .alignment = DTAlign::BottomCenter})
               .size(DTSize(289.00, 166.00))
               .child(DTRectangle(R2).size(DTSize(180.00, 30.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DECanvasLayerModel *r1Layer = [testEditor canvasLayerModelForIdentifier:R1];
  XCTAssertNotNil(r1Layer);

  DECanvasProperty *positionTypeProperty = r1Layer.positionTypeProperty;
  XCTAssertNotNil(positionTypeProperty);

  // Start the position as relative regardless if it's in a non-layout group.
  [editor.modelController.portValuesManager
    writeValue:[DEValue valueWithInteger:static_cast<DEInteger>(PositionType::RELATIVE)]
       forPort:positionTypeProperty.layerPort.identifier];

  std::map<DEIdentifier, CGRect> initialBounds = {
    {R1, {{69., 155.}, {189., 114.}}},
    {R2, {{97.5, 527.}, {180., 30.}}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // layout-group has R2 and non-layout group has R1
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R1) ]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2) ]));

  DECanvasProperty *positionProperty = r1Layer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position");

  DECanvasProperty *sizeProperty = r1Layer.sizeProperty;
  XCTAssertNotNil(sizeProperty, @"Couldn't find size");

  BOOL (^isPortEditable)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(r1Layer.patch),
                                                  testEditor.currentContainer,
                                                  testEditor.modelController.portValuesManager,
                                                  testEditor.modelController.mainLookup);
    return [port isEditableWithLayoutSystem:layoutContext.layoutEnabledOnParent
                       absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem];
  };

  // R1 Position should be 26, 45
  XCTAssertTrue(isPortEditable(r1Layer.positionProperty.layerPort), @"position should be editable");
  DEValue *initialValue = [DEValue valueWithFloatVec3:DEFloatVec3 {26., 45., 0.}];
  XCTAssertEqualObjects(initialValue, [testEditor valueFromProperty:positionProperty]);

  // 1. Click on R1
  [editor setFocus:[DEEditorFocus layerPatch:R1]];

  // 2. And drop it above R2 in the layout group
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R1) ]
                       toParentLayer:@(LayoutGroup)
                             atIndex:0
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: R2 absolute position should remain unchanged, but R1 is now under the constraints of layout.
  // And both are now siblings with LayoutGroup as their parent.
  std::map<DEIdentifier, CGRect> finalBounds = {
    {R1, {{93., 413.}, {189., 114.}}},
    {R2, initialBounds[R2]},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R2], R2));

  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2), @(R1) ]));

  // E4: Position is now relative and should be Auto, Auto
  // Size should be Auto, Auto
  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  {
    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.isAuto());
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.isAuto());
  }

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // E5: R1 goes back to nonLayoutGroup
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R1) ]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2) ]));

    // E6 & E8: R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // E7: Absolute Positions should remain unchanged
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

    XCTAssertTrue(isPortEditable(r1Layer.positionProperty.layerPort), @"position should be editable");

    XCTAssertEqualObjects(initialValue, [testEditor valueFromProperty:positionProperty]);

    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.isAuto());
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.isAuto());
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // E8: R1 goes to layout group
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2), @(R1) ]));

    // E9 & E11: R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // E10: Absolute Positions should remain unchanged
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R2], R2));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.isAuto());
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.isAuto());
  }
}

// MARK: Test 205-12
- (void)test_MovingAGrowSizedLayer_FromALayoutGroup_toADifferentIndex_inTheSameParent
{
  const DEIdentifier R1 = 10001;
  const DEIdentifier R2 = 10002;
  const DEIdentifier groupID = 18867;

  DTComposition c = DTComposition().child(
    DTScreen()
      .layout({.enable = true, .alignment = DTAlign::Center})
      .child(DTGroup(groupID)
               .position(DTRelative(48.00, 187.00))
               .size(DTSize(279.00, 293.00))
               .layout({.enable = true, .alignment = DTAlign::Center})
               .child(DTRectangle(R2).position(DTRelative(0.00, 0.00)).size(DTSize(DTGrow(0.), 18.00)))
               .child(DTGroup(R1)
                        .position(DTRelative(0.0, 0.0))
                        .size(DTSize(DTGrow(0.0), DTGrow(0.0)))
                        .input("Margin", FloatVec4 {10., 10., 0., 10.})
                        .layout({.enable = true}))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DECanvasLayerModel *r1Layer = [testEditor canvasLayerModelForIdentifier:R1];
  XCTAssertNotNil(r1Layer);

  std::map<DEIdentifier, CGRect> initialBounds = {
    {R1, {{58., 215.}, {259., 265.}}},
    {R2, {{48., 187.}, {279., 18.}}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

  DERoot *currentRoot = editor.modelController.composition.root;

  // The group has R2 and R2 (remember the order is reversed)
  XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, @[ @(R1), @(R2) ]));

  DECanvasProperty *positionProperty = r1Layer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position");

  DECanvasProperty *sizeProperty = r1Layer.sizeProperty;
  XCTAssertNotNil(sizeProperty, @"Couldn't find size");

  BOOL (^isPortEditable)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(r1Layer.patch),
                                                  testEditor.currentContainer,
                                                  testEditor.modelController.portValuesManager,
                                                  testEditor.modelController.mainLookup);
    return [port isEditableWithLayoutSystem:layoutContext.layoutEnabledOnParent
                       absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem];
  };

  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

  // 1. Click on R1
  [editor setFocus:[DEEditorFocus layerPatch:R1]];

  // 2. And drop it above R2 in the group
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R1) ]
                       toParentLayer:@(groupID)
                             atIndex:0
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: Canvas positions are updated
  std::map<DEIdentifier, CGRect> finalBounds = {
    {R1, {{58., 197.}, {259., 265.}}},
    {R2, {{48., 462.}, {279., 18.}}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R2], R2));
  // R1 and R2 are now swapped in the positions.
  XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, @[ @(R2), @(R1) ]));

  // E4: Position is relative and should be Auto, Auto
  // Size should be Grow, Grow
  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  {
    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.type == DimensionType::GROW);
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.type == DimensionType::GROW);
  }

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // Layers go back to their original position
    XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, @[ @(R1), @(R2) ]));

    // R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // Absolute Positions go back to initial values
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // Layers are switched again
    XCTAssertTrue(_equalLayerIdentifiersForContainer(groupID, currentRoot, @[ @(R2), @(R1) ]));

    // R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // Absolute Positions are on their final values
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R2], R2));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  }
}

// MARK: Test 205-13
- (void)test_MovingAGrowSizedLayer_FromALayoutGroup_toADifferentLayoutGroup
{
  const DEIdentifier R1 = 10001;
  const DEIdentifier R2 = 10002;
  const DEIdentifier R3 = 10003;
  const DEIdentifier LayoutGroup1 = 18867;
  const DEIdentifier LayoutGroup2 = 261279;

  DTComposition c = DTComposition(75121).child(
    DTScreen(24024)
      .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 44.)})
      .child(DTGroup(LayoutGroup1)
               .position(DTRelative(48.00, 44.33))
               .size(DTSize(279.00, 293.00))
               .layout({.enable = true, .alignment = DTAlign::BottomCenter})
               .child(DTGroup(R1)
                        .position(DTRelative(0.0, 0.0))
                        .size(DTSize(DTGrow(0.0), DTGrow(0.0)))
                        .input("Margin", FloatVec4 {10., 10., 0., 10.})
                        .layout({.enable = true}))
               .child(DTRectangle(R2).position(DTRelative(0.00, 275.00)).size(DTSize(DTGrow(279.00), 18.00))))
      .child(DTGroup(LayoutGroup2)
               .position(DTRelative(92.00, 381.67))
               .size(DTSize(191.00, 241.00))
               .layout({.enable = true, .alignment = DTAlign::BottomCenter})
               .child(DTRectangle(R3).position(DTRelative(0.00, 223.00)).size(DTSize(DTGrow(191.00), 18.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DECanvasLayerModel *r1Layer = [testEditor canvasLayerModelForIdentifier:R1];
  XCTAssertNotNil(r1Layer);

  std::map<DEIdentifier, CGRect> initialBounds = {
    {R1, {{58., 54.5}, {259., 265.}}},
    {R2, {{48., 319.5}, {279., 18.}}},
    {R3, {{92., 604.5}, {191., 18.}}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R3], R3));

  DERoot *currentRoot = editor.modelController.composition.root;

  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, @[ @(R2), @(R1) ]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R3) ]));

  DECanvasProperty *positionProperty = r1Layer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position");

  DECanvasProperty *sizeProperty = r1Layer.sizeProperty;
  XCTAssertNotNil(sizeProperty, @"Couldn't find size");

  BOOL (^isPortEditable)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(r1Layer.patch),
                                                  testEditor.currentContainer,
                                                  testEditor.modelController.portValuesManager,
                                                  testEditor.modelController.mainLookup);
    return [port isEditableWithLayoutSystem:layoutContext.layoutEnabledOnParent
                       absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem];
  };

  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

  // 1. Click on R1
  [editor setFocus:[DEEditorFocus layerPatch:R1]];

  // 2. And drop it above R3 in the group
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R1) ]
                       toParentLayer:@(LayoutGroup2)
                             atIndex:0
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: Canvas positions are updated
  // Only R1 should change, the other rects should remain the same
  // R1 should shrink to Grow to the new size of it's new parent
  std::map<DEIdentifier, CGRect> finalBounds = {
    {R1, {{102., 391.5}, {171., 213.}}},
    {R2, initialBounds[R2]},
    {R3, initialBounds[R3]},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R2], R2));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R3], R3));

  // R1 is now a sibling of R3.
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, @[ @(R2) ]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R3), @(R1) ]));

  // E4: Position is relative and should be Auto, Auto
  // Size should be Grow, Grow
  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  {
    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.type == DimensionType::GROW);
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.type == DimensionType::GROW);
  }

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // Layers go back to their original position
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, @[ @(R2), @(R1) ]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R3) ]));

    // R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // Absolute Positions go back to initial values
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R3], R3));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // R1 is now a sibling of R3.
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup1, currentRoot, @[ @(R2) ]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup2, currentRoot, @[ @(R3), @(R1) ]));

    // R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // Absolute Positions are on their final values
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R2], R2));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalBounds[R3], R3));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");
  }
}

// MARK: Test 205-14
- (void)test_MovingAGrowSizedLayer_FromALayoutGroup_toANonLayoutGroup
{
  const DEIdentifier R1 = 10001;
  const DEIdentifier R2 = 10002;
  const DEIdentifier R3 = 10003;
  const DEIdentifier LayoutGroup = 18867;
  const DEIdentifier nonLayoutGroup = 261279;

  DTComposition c = DTComposition().child(
    DTScreen()
      .layout({.enable = true, .alignment = DTAlign::Center, .spacing = SpacingVec2Make(0, 30.)})
      .child(DTGroup(LayoutGroup)
               .position(DTRelative(48.00, 30.67))
               .size(DTSize(279.00, 293.00))
               .layout({.enable = true, .alignment = DTAlign::BottomCenter})
               .child(DTGroup(R1)
                        .position(DTRelative(0.0, 0.0))
                        .size(DTSize(DTGrow(0.0), DTGrow(0.0)))
                        .input("Margin", FloatVec4 {10., 10., 0., 10.})
                        .layout({.enable = true}))
               .child(DTRectangle(R2).position(DTRelative(0.00, 275.00)).size(DTSize(DTGrow(279.00), 18.00))))
      .child(DTGroup(nonLayoutGroup)
               .position(DTRelative(30.50, 354.33))
               .size(DTSize(314.00, 282.00))
               .child(DTRectangle(R3).position(DTAbsolute(0.00, 264.00)).size(DTSize(314.00, 18.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DECanvasLayerModel *r1Layer = [testEditor canvasLayerModelForIdentifier:R1];
  XCTAssertNotNil(r1Layer);

  std::map<DEIdentifier, CGRect> initialBounds = {
    {R1, {{58., 41.}, {259., 265.}}},
    {R2, {{48., 306.}, {279., 18.}}},
    {R3, {{30.5, 618.}, {314., 18.}}},
  };

  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R3], R3));

  DERoot *currentRoot = editor.modelController.composition.root;

  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2), @(R1) ]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R3) ]));

  DECanvasProperty *positionProperty = r1Layer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position");

  DECanvasProperty *sizeProperty = r1Layer.sizeProperty;
  XCTAssertNotNil(sizeProperty, @"Couldn't find size");

  BOOL (^isPortEditable)(DEPortModel *) = ^BOOL(DEPortModel *port) {
    const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(r1Layer.patch),
                                                  testEditor.currentContainer,
                                                  testEditor.modelController.portValuesManager,
                                                  testEditor.modelController.mainLookup);
    return [port isEditableWithLayoutSystem:layoutContext.layoutEnabledOnParent
                       absolutelyPositioned:layoutContext.isAbsolutelyPositionedInLayoutSystem];
  };

  XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

  // 1. Click on R1
  [editor setFocus:[DEEditorFocus layerPatch:R1]];

  // 2. And drop it above R3 in the group
  DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:currentRoot.layerHierarchy
                     patchGraph:currentRoot.patchGraph
                   lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:editor.modelController.mainLookup];

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];

  manipulationController.rendererInspector = testEditor.rendererInspector;

  [manipulationController moveLayers:@[ @(R1) ]
                       toParentLayer:@(nonLayoutGroup)
                             atIndex:0
                  flattenedHierarchy:flattenedHierarchy];

  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;

  // E3: Absolute positions in canvas should stay all the same
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R3], R3));

  // R1 is now a sibling of R3.
  XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2) ]));
  XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R3), @(R1) ]));

  // E4: Position is editable and should be {27.5, -313}
  // Size should be 259, 265
  DEFloatVec2 relativePosition = DEFloatVec2 {.x = 27.5, .y = -313.};
  DEValue *nonGrowSizeVal = [DEValue valueWithDimensionVec2:DimensionVec2 {DimensionMake(259.), DimensionMake(265.)}];
  {
    XCTAssertTrue(isPortEditable(r1Layer.positionProperty.layerPort), @"position should be editable");

    DEValue *posVal = [testEditor valueFromProperty:positionProperty];
    XCTAssertTrue(posVal.floatVec2Value == relativePosition);

    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertEqualObjects(sizeVal, nonGrowSizeVal);
  }

  // 3. Undo
  [editor.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // Layers go back to their original position
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2), @(R1) ]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R3) ]));

    // R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // Absolute Positions remain unchanged.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R3], R3));

    XCTAssertFalse(isPortEditable(r1Layer.positionProperty.layerPort), @"position should not be editable");

    // Size should be back top be Grow.
    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertTrue(sizeVal.dimensionVec2Value.x.type == DimensionType::GROW);
    XCTAssertTrue(sizeVal.dimensionVec2Value.y.type == DimensionType::GROW);
  }

  // 4. Redo
  [editor.undoManager redo];
  [testEditor evaluateAndWaitEditorUpdate:self];
  currentRoot = editor.modelController.composition.root;
  {
    // R1 is now a sibling of R3.
    XCTAssertTrue(_equalLayerIdentifiersForContainer(LayoutGroup, currentRoot, @[ @(R2) ]));
    XCTAssertTrue(_equalLayerIdentifiersForContainer(nonLayoutGroup, currentRoot, @[ @(R3), @(R1) ]));

    // R1 is selected.
    XCTAssertEqual(editor.focus.selectedPatch, R1);

    // Absolute Positions remain unchanged.
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R1], R1));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R2], R2));
    XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialBounds[R3], R3));

    // But relative position is now editable, and it's in base of the nonLayout group
    XCTAssertTrue(isPortEditable(r1Layer.positionProperty.layerPort), @"position should be editable");
    DEValue *posVal = [testEditor valueFromProperty:positionProperty];
    XCTAssertTrue(posVal.floatVec2Value == relativePosition);

    // Size is not Grow
    DEValue *sizeVal = [testEditor valueFromProperty:sizeProperty];
    XCTAssertEqualObjects(sizeVal, nonGrowSizeVal);
  }
}

@end
