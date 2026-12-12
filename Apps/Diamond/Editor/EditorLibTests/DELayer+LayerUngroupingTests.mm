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

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

using namespace diamond::engine;

@interface DELayer_LayerUngroupingTests : XCTestCase

@end

@implementation DELayer_LayerUngroupingTests

- (void)testUngroupingWithLayoutEnabledGroupAndGrowChildren
{
  // Expected result is any child with "grow" should be set to a fixed value
  DTComposition c = DTComposition(1).child(
    DTScreen(100).child(DTGroup(200)
                          .layout({.enable = true, .padding = (FloatVec4) {10.0, 20.0, 30.0, 40.0}})
                          .size({300, 300})
                          .child(DTRectangle(201).size({DTGrow(300), 200}))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEInsertionModel *currentIM = [editor rootInsertionModel];

  // Ungroup
  DEInsertionModel *after = [currentIM modelByUngroupingLayers:@[ @200 ]
                                                       inPatch:currentIM.patch
                                             rendererInspector:testEditor.rendererInspector
                                             bindingDataSource:nil
                                             portValuesManager:editor.modelController.portValuesManager
                                                    mainLookup:editor.modelController.mainLookup];

  // Ensure the size of the rectangle now matches the group before ungrouping (300)
  DEPatchInstance *rectanglePatch = [after.patch findPatchWithIdentifier:201];
  XCTAssertNotNil(rectanglePatch, @"Expected to find a rectangle after ungrouping");

  DEPortModel *sizePort = [rectanglePatch findInputPortWithTag:DELayerPortTag::Size];
  XCTAssertNotNil(sizePort, @"Expected to find a size port");

  DEValue *newValue = after.values[@(sizePort.identifier)];
  XCTAssertEqual(newValue.dimensionVec2Value.x.type,
                 diamond::engine::DimensionType::FIXED,
                 @"Expected the width to be a fixed dimension");
  XCTAssertEqual(
    newValue.dimensionVec2Value.x.value, 240, @"Expected the rectangle to be sized to the old parent width");
}

- (void)testUngroupingWithLayoutParentContainingLayoutEnabledGroupAndGrowChildren
{
  // Children with "grow" should still be set to "grow"
  DTComposition c = DTComposition(1).child(DTScreen(100).child(
    DTGroup(101)
      .layout({.enable = true})
      .size({300, 300})
      .child(DTGroup(200).layout({.enable = true}).size({300, 300}).child(DTRectangle(201).size({DTGrow(300), 200})))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEInsertionModel *currentIM = [editor rootInsertionModel];

  // Ungroup
  DEInsertionModel *after = [currentIM modelByUngroupingLayers:@[ @200 ]
                                                       inPatch:currentIM.patch
                                             rendererInspector:nil // We don't need this for this test
                                             bindingDataSource:nil
                                             portValuesManager:editor.modelController.portValuesManager
                                                    mainLookup:editor.modelController.mainLookup];

  // Ensure the size of the rectangle now matches the group before ungrouping (300)
  DEPatchInstance *rectanglePatch = [after.patch findPatchWithIdentifier:201];
  XCTAssertNotNil(rectanglePatch, @"Expected to find a rectangle after ungrouping");

  DEPortModel *sizePort = [rectanglePatch findInputPortWithTag:DELayerPortTag::Size];
  XCTAssertNotNil(sizePort, @"Expected to find a size port");

  DEValue *newValue = after.values[@(sizePort.identifier)];
  XCTAssertNil(newValue, @"We shouldn't be setting a value with this insertion model for the size port");
}

@end
