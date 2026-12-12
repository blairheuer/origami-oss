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

#import <EditorLib/DECanvasSelection.h>
#import <EditorLib/DECanvasSelectionModel.h>
#import <EditorLib/DECanvasValidateSelection.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

@interface DECanvasSelectionTests : XCTestCase

@end

@implementation DECanvasSelectionTests {
  DEPatchLibrary *_patchLibrary;
}

- (void)setUp
{
  [super setUp];
  if (!_patchLibrary) {
    _patchLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
  }
}

#pragma mark - Single Selection Tests

- (NSArray<DEPatchIndexPathModel *> *)hitResultsForIdentifiers:(NSArray *)identifiers
{
  return [identifiers map:^id(NSNumber *obj) {
    PatchIndexPath path(obj.deIdentifierValue, 0);
    return [DEPatchIndexPathModel modelWithEnginePatchIndexPath:path];
  }];
}

- (void)testHitTestingALayerShouldSelectIt
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot] currentSelection:nil];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];

  XCTAssertTrue(model.layersToFocus.count == 1);
  XCTAssertEqualObjects(model.layersToFocus.firstObject, @1000);
}

- (void)testHitTestingALayerWithACurrentSelectionShouldSwitchSelection
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @2000 ]] ]];

  XCTAssertTrue(model.layersToFocus.count == 1);
  XCTAssertEqualObjects(model.layersToFocus.firstObject, @2000);
}

- (void)testHitTestingALayerWhileHoldingShiftShouldToggleThatLayerFromTheSelection
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000 ]
                                                 modifierFlags:NSEventModifierFlagShift];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @2000 ]] ]];

  NSArray *expected = @[ @1000, @2000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);

  selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                           currentSelection:expected
                              modifierFlags:NSEventModifierFlagShift];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @2000 ]] ]];
  // We've now clicked without any modifiers so we expect our selection to stay the same
  model = [selection selectionModelForState:DECanvasSelectionStateMouseClicked
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];

  expected = @[ @1000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

- (void)testHitTestingMultipleAncestorsShouldPickTheShallowestLayer
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot] currentSelection:nil];
  DECanvasSelectionModel *model =
    [selection selectionModelForState:DECanvasSelectionStateMouseDown
               selectionComesFromRoot:NO
                  hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000, @2000 ]] ]];

  XCTAssertTrue(model.layersToFocus.count == 1);
  XCTAssertEqualObjects(model.layersToFocus.firstObject, @2000);
}

- (void)testHitTestingNothingShouldClearSelection
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000, @2000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[]];

  XCTAssertTrue(model.layersToFocus.count == 0);
}

- (void)testHitTestingALayerAlreadyInSelectionShouldPostponeFocusingLayers
{
  // This is the case when we already have a selection and mouse down on it again. If we drag we want to start moving the layers
  // If we click we want to update our selection
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000, @2000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];

  XCTAssertTrue(model.layersToFocus.count == 0);
  XCTAssertTrue(model.ableToStartMovingSelectedLayers == YES);
}

- (void)testClickingLayerAlreadyInSelectionShouldNotChangeTheSelection
{
  // This is the case when we already have a selection and mouse down on it again. If we drag we want to start moving the layers
  // If we click we want to update our selection

  // In this test we successfully clicked
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000, @2000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];
  // We've now clicked without any modifiers so we expect our selection to stay the same
  model = [selection selectionModelForState:DECanvasSelectionStateMouseClicked
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];

  NSArray *expected = @[ @1000, @2000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

- (void)testClickingLayerAlreadyInSelectionShouldChangeTheSelectionIfHoldingShift
{
  // This is the case when we already have a selection and mouse down on it again. If we drag we want to start moving the layers
  // If we click we want to update our selection

  // In this test we successfully clicked
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000, @2000 ]
                                                 modifierFlags:NSEventModifierFlagShift];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];
  // We've now clicked without any modifiers so we expect our selection to stay the same
  model = [selection selectionModelForState:DECanvasSelectionStateMouseClicked
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];

  NSArray *expected = @[ @2000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

#pragma mark - Deep Selection Tests

- (void)testHitTestingWithDeepSelectionShouldPickTheDeepestLayer
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:nil
                                                 modifierFlags:NSEventModifierFlagCommand];
  DECanvasSelectionModel *model =
    [selection selectionModelForState:DECanvasSelectionStateMouseDown
               selectionComesFromRoot:NO
                  hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000, @2000 ]] ]];

  XCTAssertTrue(model.layersToFocus.count == 1);
  XCTAssertEqualObjects(model.layersToFocus.firstObject, @1000);
}

- (void)testHitTestingWithDeepSelectionShouldSwitchTheCurrentSelectionToTheDeepestLayer
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @3000 ]
                                                 modifierFlags:NSEventModifierFlagCommand];
  DECanvasSelectionModel *model =
    [selection selectionModelForState:DECanvasSelectionStateMouseDown
               selectionComesFromRoot:NO
                  hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000, @2000 ]] ]];

  XCTAssertTrue(model.layersToFocus.count == 1);
  XCTAssertEqualObjects(model.layersToFocus.firstObject, @1000);
}

#pragma mark - Multi Selection Tests

- (void)testHoldingShiftShouldAddTheHitLayerToTheSelection
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000 ]
                                                 modifierFlags:NSEventModifierFlagShift];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @2000 ]] ]];

  NSArray *expected = @[ @1000, @2000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

#pragma mark - Selection Parent Tests

- (void)testSelectingALayerTwiceThatCanBecomeTheSelectionParentChangesTheSelectionParentToThatLayer
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self nestedHierarchyRootWithLockedLayers:nil]
                                              currentSelection:@[ @3 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @3 ]] ]];

  NSArray *expected = nil;
  XCTAssertEqualObjects(model.layersToFocus, expected);

  model = [selection selectionModelForState:DECanvasSelectionStateMouseClicked
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];
  XCTAssertTrue(model.layerModelToPromoteToParentSelection == 3);
}

- (void)testSelectingALayerWithoutSublayersWontBecomeTheSelectionParent
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self nestedHierarchyRootWithLockedLayers:nil]
                                              currentSelection:@[ @1 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1 ]] ]];

  NSArray *expected = nil;
  XCTAssertEqualObjects(model.layersToFocus, expected);

  model = [selection selectionModelForState:DECanvasSelectionStateMouseClicked
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];
  XCTAssertTrue(model.layerModelToPromoteToParentSelection == DEIdentifierInvalid);
}

#pragma mark - Moving Layer Tests

- (void)testDraggingOnASelectedLayerWillAllowMovingOfLayer
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @1000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];

  XCTAssertTrue(model.ableToStartMovingSelectedLayers == YES);
}

- (void)testSelectingALayerAndDraggingWillAllowMovingOfLayer
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot] currentSelection:@[]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:nil];

  XCTAssertTrue(model.ableToStartMovingSelectedLayers == YES);
}

#pragma mark - Drag Selection Tests

- (void)testDragSelectingShouldSelectLayers
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot] currentSelection:@[]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[]];

  XCTAssertTrue(model.ableToStartDragSelecting == YES);

  // The selection update method expects an array of hit test ancestors, not just a single array of hit tested layers
  model = [selection
    selectionModelForState:DECanvasSelectionStateDragSelectionUpdated
    selectionComesFromRoot:NO
       hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]], [self hitResultsForIdentifiers:@[ @2000 ]] ]];

  NSArray *expected = @[ @1000, @2000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

- (void)testDragSelectingShouldResetCurrentSelection
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @3000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[]];
  // The selection update method expects an array of hit test ancestors, not just a single array of hit tested layers
  model = [selection
    selectionModelForState:DECanvasSelectionStateDragSelectionUpdated
    selectionComesFromRoot:NO
       hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]], [self hitResultsForIdentifiers:@[ @2000 ]] ]];

  NSArray *expected = @[ @1000, @2000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

- (void)testDragSelectionModeIsCorrectForModifierKeys
{
  // No Modifier Keys
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @3000 ]];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  XCTAssertTrue(model.dragSelectionMode == DECanvasDragSelectionModeDefault);

  // Command
  selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                           currentSelection:@[ @3000 ]
                              modifierFlags:NSEventModifierFlagCommand];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  XCTAssertTrue(model.dragSelectionMode == DECanvasDragSelectionModeSubtract);

  // Shift
  selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                           currentSelection:@[ @3000 ]
                              modifierFlags:NSEventModifierFlagShift];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  XCTAssertTrue(model.dragSelectionMode == DECanvasDragSelectionModeToggle);
}

- (void)testDragSelectionModeTogglesFromSelectionIfShiftIsPressedAtStartOfDragSelect
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @3000 ]
                                                 modifierFlags:NSEventModifierFlagShift];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  // The selection update method expects an array of hit test ancestors, not just a single array of hit tested layers
  model = [selection
    selectionModelForState:DECanvasSelectionStateDragSelectionUpdated
    selectionComesFromRoot:NO
       hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]], [self hitResultsForIdentifiers:@[ @3000 ]] ]];

  NSArray<id> *expected = @[ @1000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

- (void)testDragSelectionModeSubtractsFromSelectionIfCommandIsPressedAtStartOfDragSelect
{
  DECanvasSelection *selection = [self simpleSelectionWithRoot:[self simpleFlatHierarchyRoot]
                                              currentSelection:@[ @3000 ]
                                                 modifierFlags:NSEventModifierFlagCommand];
  DECanvasSelectionModel *model = [selection selectionModelForState:DECanvasSelectionStateMouseDown
                                             selectionComesFromRoot:NO
                                                hitTestResultsArray:@[]];
  model = [selection selectionModelForState:DECanvasSelectionStateMouseDragged
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[]];
  // The selection update method expects an array of hit test ancestors, not just a single array of hit tested layers
  model = [selection selectionModelForState:DECanvasSelectionStateDragSelectionUpdated
                     selectionComesFromRoot:NO
                        hitTestResultsArray:@[ [self hitResultsForIdentifiers:@[ @1000 ]] ]];
  NSArray<id> *expected = @[ @3000 ];
  XCTAssertEqualObjects(model.layersToFocus, expected);
}

- (void)testValidIdentifiersFromSelection
{
  // If all are selected, then it should select the parent of all the layers.
  NSArray<NSNumber *> *allSelectionOrdered = validSelectedLayerIds(
    [self nestedHierarchyRootWithLockedLayers:nil], @[ @100, @1, @2, @3, @4, @5 ], NO, DEIdentifierInvalid);
  XCTAssertEqualObjects(allSelectionOrdered, @[ @100 ]);
  NSArray<NSNumber *> *reverseOrder =
    validSelectedLayerIds([self nestedHierarchyRootWithLockedLayers:nil], @[ @5, @4, @3 ], NO, DEIdentifierInvalid);
  XCTAssertEqualObjects(reverseOrder, @[ @3 ]);

  // Should select the last layer if the multiple selection comes from different hierarchies.
  NSArray<NSNumber *> *differentHierarchies =
    validSelectedLayerIds([self nestedHierarchyRootWithLockedLayers:nil], @[ @2, @5 ], NO, DEIdentifierInvalid);
  XCTAssertEqualObjects(differentHierarchies, (@[ @2, @5 ]));

  NSArray<NSNumber *> *differentHierarchiesSharingParent =
    validSelectedLayerIds([self nestedHierarchyRootWithLockedLayers:nil], @[ @2, @5 ], YES, 100);
  // When there's a parent specified, its child takes precedence.
  XCTAssertEqualObjects(differentHierarchiesSharingParent, @[ @2 ]);
}

- (void)testValidIdentifiersFromSelectionWithLockedLayers
{
  NSArray<NSNumber *> *selectionWithLayerLocked =
    validSelectedLayerIds([self nestedHierarchyRootWithLockedLayers:@[ @5 ]], @[ @5 ], NO, DEIdentifierInvalid);
  // Valid selection should be empty because the layer is locked.
  XCTAssertEqualObjects(selectionWithLayerLocked, @[]);

  NSArray<NSNumber *> *selectionWithParentLocked =
    validSelectedLayerIds([self nestedHierarchyRootWithLockedLayers:@[ @3 ]], @[ @5 ], NO, DEIdentifierInvalid);
  // Valid selection should be empty because the "grandparent" of the layer is locked.
  XCTAssertEqualObjects(selectionWithParentLocked, @[]);
}

#pragma mark - Test Helpers

#pragma mark - Hierarchy Creators

- (DERoot *)nestedHierarchyRootWithLockedLayers:(nullable NSArray<NSNumber *> *)lockedLayers
{
  DERoot *currentModel = DTComposition(100)
                           .child(DTRectangle(1))
                           .child(DTRectangle(2))
                           .child(DTGroup(3).child(DTGroup(4).child(DTRectangle(5))))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  if (lockedLayers) {
    DEPatchEditorData *lockedLayerEditorData = [DEPatchEditorData emptyRootEditorData];
    lockedLayerEditorData = [lockedLayerEditorData withLockedLayers:[NSSet setWithArray:lockedLayers]];
    currentModel = [currentModel modelByApplyingEditorData:lockedLayerEditorData];
  }
  return currentModel;
}

- (DEPatchContainer *)simpleFlatHierarchyRoot
{
  return [DERoot _fakeRoot:@{
    @1000 : @ {},
    @2000 : @ {},
    @3000 : @ {},
  }];
}

#pragma mark - Selection Creators

- (DECanvasSelection *)simpleSelectionWithRoot:(DEPatchContainer *)root currentSelection:(NSArray *)currentSelection
{
  return [DECanvasSelection newWithSelectionState:0
                                      activeState:0
                                    modifierFlags:0
                                 currentSelection:currentSelection
                           currentSelectionParent:0
                                 currentContainer:root];
}

- (DECanvasSelection *)simpleSelectionWithRoot:(DEPatchContainer *)root
                              currentSelection:(NSArray *)currentSelection
                                         flags:(NSEventModifierFlags)flags
{
  return [DECanvasSelection newWithSelectionState:0
                                      activeState:0
                                    modifierFlags:flags
                                 currentSelection:currentSelection
                           currentSelectionParent:0
                                 currentContainer:root];
}

- (DECanvasSelection *)simpleSelectionWithRoot:(DEPatchContainer *)root
                              currentSelection:(NSArray *)currentSelection
                                 modifierFlags:(NSEventModifierFlags)flags
{
  return [DECanvasSelection newWithSelectionState:0
                                      activeState:0
                                    modifierFlags:flags
                                 currentSelection:currentSelection
                           currentSelectionParent:0
                                 currentContainer:root];
}

@end
