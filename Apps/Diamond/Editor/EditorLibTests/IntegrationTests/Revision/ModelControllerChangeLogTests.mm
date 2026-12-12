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
#import <EditorLib/DECompositionChangeLog.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

using namespace diamond::engine;

@interface ModelControllerChangeLogTests : XCTestCase
@end

@implementation ModelControllerChangeLogTests

- (void)test_insertingAPatch_andUndoingIt_recordOneChangeEach
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const uint64_t initialRevision = modelController.revision;
  DEComposition *const initialComposition = modelController.composition;

  // 1. Insert a Rectangle inside the Screen.
  [editor setFocus:[DEEditorFocus layerPatch:2000]];
  DEInsertionModel *im = [[editor rootInsertionModel]
    insertInstanceFromLibrary:DTPatchConvertToLibraryInstance(testEditor.patchLibrary, DTRectangle(3000))
                   mainLookup:modelController.mainLookup];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E1: The revision increased by one and the change keeps the composition from before the insertion.
  XCTAssertEqual(modelController.revision, initialRevision + 1);
  DECompositionChange *const insertion = modelController.changeLog.changes.lastObject;
  XCTAssertEqual(insertion.fromRevision, initialRevision);
  XCTAssertEqual(insertion.toRevision, modelController.revision);
  XCTAssertEqual(insertion.compositionBefore, initialComposition);
  XCTAssertTrue(insertion.compositionChanged);
  DEComposition *const compositionWithRectangle = modelController.composition;

  // 2. Undo
  [editor.undoManager undo];

  // E2: The undo is a change of its own, keeping the composition with the Rectangle.
  XCTAssertEqual(modelController.revision, initialRevision + 2);
  DECompositionChange *const undo = modelController.changeLog.changes.lastObject;
  XCTAssertEqual(undo.fromRevision, initialRevision + 1);
  XCTAssertEqual(undo.compositionBefore, compositionWithRectangle);
  XCTAssertTrue(undo.compositionChanged);
}

- (void)test_anInsertionThatSetsSeveralPortValues_countsAsOneChange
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
  DEValue *const firstPositionBefore = modelController.portValues[@(firstPositionPortID)];
  DEValue *const secondPositionBefore = modelController.portValues[@(secondPositionPortID)];
  XCTAssertNotNil(firstPositionBefore);
  XCTAssertNotNil(secondPositionBefore);
  const uint64_t initialRevision = modelController.revision;

  // 1. Move both Rectangles with a single insertion.
  DEInsertionModel *im = [[editor rootInsertionModel] insertionModelWithValues:@{
    @(firstPositionPortID) : [DEValue valueWithFloatVec3:DEFloatVec3 {30., 30., 0.}],
    @(secondPositionPortID) : [DEValue valueWithFloatVec3:DEFloatVec3 {40., 40., 0.}],
  }];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E1: The revision increased by one, with one change keeping both positions from before.
  XCTAssertEqual(modelController.revision, initialRevision + 1);
  DECompositionChange *const change = modelController.changeLog.changes.lastObject;
  XCTAssertEqual(change.fromRevision, initialRevision);
  XCTAssertEqualObjects(change.portValuesBefore, (@{
                          @(firstPositionPortID) : firstPositionBefore,
                          @(secondPositionPortID) : secondPositionBefore,
                        }));
}

- (void)test_consecutiveEditsOfTheSamePort_areMergedIntoOneChange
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
  DEValue *const positionBefore = modelController.portValues[@(positionPortID)];
  XCTAssertNotNil(positionBefore);
  const uint64_t initialRevision = modelController.revision;
  const NSUInteger initialChangeCount = modelController.changeLog.changes.count;

  // 1. Set the position three times, like the user typing 10, then 11, then 5.
  for (NSNumber *x in @[ @10, @11, @5 ]) {
    [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
    [modelController.portValuesManager writeValue:[DEValue valueWithFloatVec3:DEFloatVec3 {x.floatValue, 0., 0.}]
                                          forPort:positionPortID];
    [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  }

  // E1: Every edit increased the revision, but they are one change keeping the position from before the first.
  XCTAssertEqual(modelController.revision, initialRevision + 3);
  XCTAssertEqual(modelController.changeLog.changes.count, initialChangeCount + 1);
  DECompositionChange *const change = modelController.changeLog.changes.lastObject;
  XCTAssertEqual(change.fromRevision, initialRevision);
  XCTAssertEqual(change.toRevision, initialRevision + 3);
  XCTAssertFalse(change.compositionChanged);
  XCTAssertEqualObjects(change.portValuesBefore, @{@(positionPortID) : positionBefore});
}

- (void)test_editingAConnectedPort_breaksTheConnectionInTheSameChange
{
  // 0. Create the initial data: splitter A is connected to splitter B.
  const DEIdentifier splitterA = 4000;
  const DEIdentifier splitterB = 4001;
  DTComposition c = DTComposition(1000)
                      .child(DTScreen(2000))
                      .child(DTSplitter(Type::FLOAT, "A", splitterA).input(Value(4.0)))
                      .child(DTSplitter(Type::FLOAT, "B", splitterB))
                      .connect({.from = {.patch = splitterA, .tag = DESplitterPortTagResult},
                                .to = {.patch = splitterB, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const DEIdentifier inputPortID =
    [modelController.composition.root findPatchWithIdentifier:splitterB].inputs.firstObject.identifier;
  DEComposition *const initialComposition = modelController.composition;
  const uint64_t initialRevision = modelController.revision;

  // 1. Set the input of splitter B, which breaks its connection from splitter A.
  [modelController.portValuesManager writeValue:[DEValue valueWithFloat:7] forPort:inputPortID];

  // E1: The value and the broken connection are one change.
  XCTAssertEqual(modelController.revision, initialRevision + 1);
  DECompositionChange *const change = modelController.changeLog.changes.lastObject;
  XCTAssertEqual(change.fromRevision, initialRevision);
  XCTAssertEqual(change.compositionBefore, initialComposition);
  XCTAssertTrue(change.compositionChanged);
  XCTAssertEqualObjects(change.changedPortIDs, [NSSet setWithObject:@(inputPortID)]);
}

@end
