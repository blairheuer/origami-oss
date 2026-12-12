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

#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController+ChangesSinceRevision.h>
#import <EditorLib/DEPortValueChange.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompositionDiff.h>
#import <Model/DEContainerDiff.h>
#import <Model/DEInstanceDiff.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEValue.h>

using namespace diamond::engine;

@interface ModelControllerChangesSinceRevisionTests : XCTestCase
@end

@implementation ModelControllerChangesSinceRevisionTests

- (void)_assertChanges:(DECompositionChangesSinceRevision *)result
                  from:(uint64_t)expectedFromRevision
                    to:(uint64_t)expectedToRevision
                  then:(NS_NOESCAPE void (^)(DECompositionDiff *compositionDiff,
                                             NSArray<DEPortValueChange *> *portValueChanges))assertions
{
  __block BOOL matchedChanges = NO;
  [result matchUpToDate:nil
                changes:^(uint64_t fromRevision,
                          uint64_t toRevision,
                          DECompositionDiff *compositionDiff,
                          NSArray<DEPortValueChange *> *portValueChanges) {
                  matchedChanges = YES;
                  XCTAssertEqual(fromRevision, expectedFromRevision);
                  XCTAssertEqual(toRevision, expectedToRevision);
                  assertions(compositionDiff, portValueChanges);
                }
         resyncRequired:nil];
  XCTAssertTrue(matchedChanges, @"Expected changes, got %@", result);
}

- (void)_writeValue:(DEValue *)value toPort:(DEIdentifier)portID editor:(DEEditor *)editor
{
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [editor.modelController.portValuesManager writeValue:value forPort:portID];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
}

- (void)test_theCurrentRevision_isUpToDate_andNewerOrForgottenRevisionsRequireAResync
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000)
                                                .child(DTRectangle(3000).position(DTAbsolute(10, 10)))
                                                .child(DTRectangle(3001).position(DTAbsolute(20, 20))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const DEIdentifier firstPositionPortID =
    [testEditor canvasLayerModelForIdentifier:3000].positionProperty.layerPort.identifier;
  const DEIdentifier secondPositionPortID =
    [testEditor canvasLayerModelForIdentifier:3001].positionProperty.layerPort.identifier;
  const uint64_t initialRevision = modelController.revision;

  // E1: The current revision is up to date.
  __block BOOL upToDate = NO;
  [[modelController changesSinceRevision:initialRevision]
     matchUpToDate:^(uint64_t revision) {
       upToDate = YES;
       XCTAssertEqual(revision, initialRevision);
     }
           changes:nil
    resyncRequired:nil];
  XCTAssertTrue(upToDate);

  // E2: A revision newer than the current one requires a resync.
  __block BOOL newerRequiresResync = NO;
  [[modelController changesSinceRevision:initialRevision + 1] matchUpToDate:nil
                                                                    changes:nil
                                                             resyncRequired:^(uint64_t revision) {
                                                               newerRequiresResync = YES;
                                                               XCTAssertEqual(revision, initialRevision);
                                                             }];
  XCTAssertTrue(newerRequiresResync);

  // 1. Move the Rectangles alternately more times than the change log keeps, so the edits are not merged.
  for (NSUInteger i = 0; i < 129; i++) {
    const DEIdentifier portID = i % 2 == 0 ? firstPositionPortID : secondPositionPortID;
    [self _writeValue:[DEValue valueWithFloatVec3:DEFloatVec3 {static_cast<float>(i), 0., 0.}]
               toPort:portID
               editor:editor];
  }

  // E3: The initial revision was forgotten, so it requires a resync.
  __block BOOL forgottenRequiresResync = NO;
  [[modelController changesSinceRevision:initialRevision] matchUpToDate:nil
                                                                changes:nil
                                                         resyncRequired:^(uint64_t revision) {
                                                           forgottenRequiresResync = YES;
                                                           XCTAssertEqual(revision, initialRevision + 129);
                                                         }];
  XCTAssertTrue(forgottenRequiresResync);
}

- (void)test_insertingAPatch_isAChange_andUndoingIt_leavesNoNetChanges
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const uint64_t initialRevision = modelController.revision;

  // 1. Insert a Rectangle inside the Screen.
  [editor setFocus:[DEEditorFocus layerPatch:2000]];
  DEInsertionModel *im = [[editor rootInsertionModel]
    insertInstanceFromLibrary:DTPatchConvertToLibraryInstance(testEditor.patchLibrary, DTRectangle(3000))
                   mainLookup:modelController.mainLookup];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E1: The Rectangle was inserted in the root since the initial revision.
  [self _assertChanges:[modelController changesSinceRevision:initialRevision]
                  from:initialRevision
                    to:initialRevision + 1
                  then:^(DECompositionDiff *compositionDiff, NSArray<DEPortValueChange *> *portValueChanges) {
                    NSSet<DEPatchInstance *> *const insertedPatches =
                      compositionDiff.diffForRoot.patchGraphDiff.insertedPatchInstances;
                    XCTAssertEqualObjects([insertedPatches valueForKey:@"identifier"], [NSSet setWithObject:@3000]);
                  }];

  // 2. Undo
  [editor.undoManager undo];

  // E2: The revision moved on, but nothing changed since the initial revision.
  [self _assertChanges:[modelController changesSinceRevision:initialRevision]
                  from:initialRevision
                    to:initialRevision + 2
                  then:^(DECompositionDiff *compositionDiff, NSArray<DEPortValueChange *> *portValueChanges) {
                    XCTAssertEqual(compositionDiff.changedContainers.count, 0);
                    XCTAssertEqual(portValueChanges.count, 0);
                  }];
}

- (void)test_editingAPortSeveralTimes_reportsTheValueAtTheRevisionAndTheCurrentOne_unlessItChangedBack
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000).child(DTRectangle(3000).position(DTAbsolute(10, 10))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const DEIdentifier positionPortID =
    [testEditor canvasLayerModelForIdentifier:3000].positionProperty.layerPort.identifier;
  DEValue *const initialPosition = modelController.portValues[@(positionPortID)];
  XCTAssertNotNil(initialPosition);
  const uint64_t initialRevision = modelController.revision;

  // 1. Set the position three times, like the user typing 10, then 11, then 5.
  for (NSNumber *x in @[ @10, @11, @5 ]) {
    [self _writeValue:[DEValue valueWithFloatVec3:DEFloatVec3 {x.floatValue, 0., 0.}]
               toPort:positionPortID
               editor:editor];
  }
  DEValue *const finalPosition = modelController.portValues[@(positionPortID)];

  // E1: The position changed from the initial one to the last one, without changing the composition.
  [self _assertChanges:[modelController changesSinceRevision:initialRevision]
                  from:initialRevision
                    to:initialRevision + 3
                  then:^(DECompositionDiff *compositionDiff, NSArray<DEPortValueChange *> *portValueChanges) {
                    XCTAssertEqual(compositionDiff.changedContainers.count, 0);
                    XCTAssertEqual(portValueChanges.count, 1);
                    XCTAssertEqual(portValueChanges.firstObject.portID, positionPortID);
                    XCTAssertEqualObjects(portValueChanges.firstObject.valueBefore, initialPosition);
                    XCTAssertEqualObjects(portValueChanges.firstObject.valueAfter, finalPosition);
                  }];

  // 2. Set the initial position back.
  [self _writeValue:initialPosition toPort:positionPortID editor:editor];

  // E2: The revision moved on, but the position is the same as at the initial revision.
  [self _assertChanges:[modelController changesSinceRevision:initialRevision]
                  from:initialRevision
                    to:initialRevision + 4
                  then:^(DECompositionDiff *compositionDiff, NSArray<DEPortValueChange *> *portValueChanges) {
                    XCTAssertEqual(portValueChanges.count, 0);
                  }];
}

- (void)test_movingAPatchNode_changesOnlyThePatchEditorData
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000)).child(DTSplitter(Type::FLOAT, "A", 4000));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const uint64_t initialRevision = modelController.revision;

  // 1. Move the splitter in the patch graph.
  DEPatchContainer *const root = modelController.composition.root;
  DEPatchInstance *const splitter = [root findPatchWithIdentifier:4000];
  XCTAssertNotNil(splitter.editorData);
  const DEPatchPosition position = splitter.editorData.position;
  DEPatchInstance *const movedSplitter =
    [splitter modelByApplyingEditorData:[splitter.editorData withPosition:CGPointMake(position.x + 100, position.y)]];
  DEInsertionModel *im =
    [[editor rootInsertionModel] insertionModelWithPatch:[root modelByReplacingPatch:splitter withPatch:movedSplitter]];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E1: The splitter changed, but only its editor data.
  [self
    _assertChanges:[modelController changesSinceRevision:initialRevision]
              from:initialRevision
                to:initialRevision + 1
              then:^(DECompositionDiff *compositionDiff, NSArray<DEPortValueChange *> *portValueChanges) {
                DEPatchGraphDiff *const patchGraphDiff = compositionDiff.diffForRoot.patchGraphDiff;
                XCTAssertEqual(compositionDiff.changedContainers.count, 1);
                XCTAssertEqual(patchGraphDiff.insertedPatchInstances.count, 0);
                XCTAssertEqual(patchGraphDiff.deletedPatchInstances.count, 0);
                XCTAssertEqual(patchGraphDiff.insertedOrChangedConnections.count, 0);
                XCTAssertEqual(patchGraphDiff.deletedConnections.count, 0);
                XCTAssertEqual(patchGraphDiff.changedPatches.count, 1);

                DEInstanceDiff *const splitterDiff = patchGraphDiff.changedPatches.firstObject;
                XCTAssertEqual(splitterDiff.updatedInstance.identifier, 4000);
                XCTAssertNotEqualObjects(splitterDiff.oldInstance.editorData, splitterDiff.updatedInstance.editorData);
                XCTAssertEqualObjects(
                  [splitterDiff.oldInstance modelByApplyingEditorData:splitterDiff.updatedInstance.editorData],
                  splitterDiff.updatedInstance);
                XCTAssertEqual(portValueChanges.count, 0);
              }];
}

- (void)test_expandingALayerGroup_changesOnlyTheContainerEditorData
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000).child(DTRectangle(3000)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const uint64_t initialRevision = modelController.revision;

  // 1. Toggle the Screen between expanded and collapsed in the layer list.
  NSSet<NSNumber *> *const expanded = modelController.composition.root.editorData.expandedLayerGroups ?: [NSSet set];
  NSMutableSet<NSNumber *> *const toggled = [expanded mutableCopy];
  if ([expanded containsObject:@2000]) {
    [toggled removeObject:@2000];
  } else {
    [toggled addObject:@2000];
  }
  XCTAssertTrue([editor updateExpandedLayerGroups:toggled]);

  // E1: The root changed, but only its editor data.
  [self _assertChanges:[modelController changesSinceRevision:initialRevision]
                  from:initialRevision
                    to:initialRevision + 1
                  then:^(DECompositionDiff *compositionDiff, NSArray<DEPortValueChange *> *portValueChanges) {
                    DERootDiff *const rootDiff = compositionDiff.diffForRoot;
                    DEPatchGraphDiff *const patchGraphDiff = rootDiff.patchGraphDiff;
                    XCTAssertEqual(compositionDiff.changedContainers.count, 1);
                    XCTAssertEqual(patchGraphDiff.insertedPatchInstances.count, 0);
                    XCTAssertEqual(patchGraphDiff.deletedPatchInstances.count, 0);
                    XCTAssertEqual(patchGraphDiff.changedPatches.count, 0);
                    XCTAssertEqual(patchGraphDiff.insertedOrChangedConnections.count, 0);
                    XCTAssertEqual(patchGraphDiff.deletedConnections.count, 0);

                    XCTAssertNotEqualObjects(rootDiff.oldContainer.editorData, rootDiff.updatedContainer.editorData);
                    XCTAssertEqualObjects(
                      [rootDiff.oldContainer modelByApplyingEditorData:rootDiff.updatedContainer.editorData],
                      rootDiff.updatedContainer);
                    XCTAssertEqual(portValueChanges.count, 0);
                  }];
}

@end
