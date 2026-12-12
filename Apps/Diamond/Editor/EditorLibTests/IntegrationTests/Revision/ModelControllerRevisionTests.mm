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
#import <EditorLib/DEModelController.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DEValue.h>

@interface ModelControllerRevisionTests : XCTestCase
@end

@implementation ModelControllerRevisionTests

- (void)test_insertingAPatch_increasesTheRevision_andUndoAndRedoKeepIncreasingIt
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  const uint64_t initialRevision = modelController.revision;

  // 1. Inserting the current root again.
  XCTAssert([editor insertInsertionModel:[editor rootInsertionModel] priorityRenderer:nil error:nil]);

  // E1: Nothing changed, so neither did the revision.
  XCTAssertEqual(modelController.revision, initialRevision);

  // 2. Insert a Rectangle inside the Screen.
  [editor setFocus:[DEEditorFocus layerPatch:2000]];
  DEInsertionModel *im = [[editor rootInsertionModel]
    insertInstanceFromLibrary:DTPatchConvertToLibraryInstance(testEditor.patchLibrary, DTRectangle(3000))
                   mainLookup:modelController.mainLookup];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E2: The revision increased.
  const uint64_t insertedRevision = modelController.revision;
  XCTAssertGreaterThan(insertedRevision, initialRevision);

  // 3. Undo
  [editor.undoManager undo];

  // E3: The Rectangle is gone, yet the revision keeps increasing.
  XCTAssertNil([modelController.composition.root findPatchWithIdentifier:3000]);
  const uint64_t undoneRevision = modelController.revision;
  XCTAssertGreaterThan(undoneRevision, insertedRevision);

  // 4. Redo
  [editor.undoManager redo];

  // E4: The Rectangle is back and the revision increased again.
  XCTAssertNotNil([modelController.composition.root findPatchWithIdentifier:3000]);
  XCTAssertGreaterThan(modelController.revision, undoneRevision);
}

- (void)test_committingAPortValue_increasesTheRevision_onlyWhenTheValueChanges
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000).child(DTRectangle(3000)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  DECanvasProperty *positionProperty = [testEditor canvasLayerModelForIdentifier:3000].positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position on rectangle");
  const DEIdentifier positionPortID = positionProperty.layerPort.identifier;
  DEValue *newPosition = [DEValue valueWithFloatVec3:DEFloatVec3 {10., 20., 0.}];
  const uint64_t initialRevision = modelController.revision;

  // 1. Change the position of the Rectangle.
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [modelController.portValuesManager writeValue:newPosition forPort:positionPortID];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];

  // E1: The revision increased.
  const uint64_t changedRevision = modelController.revision;
  XCTAssertGreaterThan(changedRevision, initialRevision);

  // 2. Write the same position again.
  [modelController.portValuesManager writeValue:newPosition forPort:positionPortID];

  // E2: The value did not change, so neither did the revision.
  XCTAssertEqual(modelController.revision, changedRevision);

  // 3. Undo
  [editor.undoManager undo];

  // E3: The position is restored, yet the revision keeps increasing.
  XCTAssertFalse([modelController.portValues[@(positionPortID)] isEqualToDEValue:newPosition]);
  XCTAssertGreaterThan(modelController.revision, changedRevision);
}

@end
