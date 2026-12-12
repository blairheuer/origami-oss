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
#import <EditorTestInfra/DETestEditor.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>

@interface DuplicateTests : XCTestCase
@end

@implementation DuplicateTests

- (void)testDuplicatePatches
{
  const DEIdentifier aGroup = 10830;
  const DEIdentifier rectangleA = 77304;
  const DEIdentifier rectangleB = 71754;
  const DTSize rectangleASize = {50., 50.};
  const DTSize groupSize = {200., 200.};

  DTComposition c = DTComposition(75121).child(
    DTScreen(86857)
      .child(DTRectangle(rectangleA).size(rectangleASize))
      .child(DTGroup(aGroup).size(groupSize).child(DTRectangle(rectangleB).size({40., 40.}))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // 1. Duplicate a single layer.
  DECanvasLayerModel *rectangleLayer = [testEditor canvasLayerModelForIdentifier:rectangleA];
  XCTAssertNotNil(rectangleLayer, @"Couldn't find rectangle to duplicate");

  DEPatchInstance *rectanglePatch = rectangleLayer.patch;
  NSString *originalName = rectanglePatch.name;
  NSString *originalPrototype = rectanglePatch.prototype;
  NSUInteger initialNumberOfPatches = testEditor.modelController.composition.root.patchGraph.patches.count;

  [testEditor.editor setFocus:[DEEditorFocus layerPatch:rectangleA]];
  DEPastePatchInfo *pasteInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];
  BOOL duplicated = [testEditor.editor paste:pasteInfo
                               isDuplicating:YES
                      insertInsideIfPossible:NO // Do not insert duplication inside itself
                   patchEditorDataApplicator:NULL
                    editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                                         NSArray<DEPatchInstance *> *_Nonnull) {
                      return im;
                    }
                                       error:&error];

  XCTAssertTrue(duplicated, @"Error duplicating patch %@", error);
  XCTAssertGreaterThan(testEditor.editor.focus.selectedPatches.count, 0, @"No selected patches after duplication");

  DEPatchGraph *rootGraph = testEditor.modelController.composition.root.patchGraph;
  XCTAssertNotNil(rootGraph);
  XCTAssertTrue(initialNumberOfPatches + 1 == rootGraph.patches.count,
                @"After duplication there should be 1 more patch in the root");

  DEIdentifier identifier = testEditor.editor.focus.selectedPatches.firstObject.deIdentifierValue;
  DEPatchInstance *duplicatedPatch = [rootGraph findPatchWithIdentifier:identifier];
  XCTAssertEqualObjects(
    duplicatedPatch.name, [originalName stringByAppendingString:@" Copy"], @"did not append ` Copy`");
  XCTAssertEqualObjects(
    duplicatedPatch.prototype, originalPrototype, @"Duplicated patch does not have same prototype.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
  XCTAssertTrue(CGSizeEqualToSize(rectangleASize.cgSize(), layerInfo.boundingRectInRoot.size),
                @"Duplicated layer should have same size.");

  // 2. Duplicate a group.
  DECanvasLayerModel *groupLayer = [testEditor canvasLayerModelForIdentifier:aGroup];
  XCTAssertNotNil(groupLayer, @"Couldn't find group to duplicate");

  DEPatchInstance *patch = groupLayer.patch;
  originalName = patch.name;
  initialNumberOfPatches = testEditor.modelController.composition.root.patchGraph.patches.count;

  [testEditor.editor setFocus:[DEEditorFocus layerPatch:aGroup]];
  pasteInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];
  duplicated = [testEditor.editor paste:pasteInfo
                          isDuplicating:YES
                 insertInsideIfPossible:NO // Do not insert duplication inside itself
              patchEditorDataApplicator:NULL
               editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                                    NSArray<DEPatchInstance *> *_Nonnull) {
                 return im;
               }
                                  error:&error];

  XCTAssertTrue(duplicated, @"Error duplicating patch %@", error);
  XCTAssertGreaterThan(testEditor.editor.focus.selectedPatches.count, 0, @"No selected patches after duplication");

  rootGraph = testEditor.modelController.composition.root.patchGraph;
  XCTAssertNotNil(rootGraph);
  XCTAssertTrue(initialNumberOfPatches + 2 == testEditor.modelController.composition.root.patchGraph.patches.count,
                @"After duplication there should be 2 more patches in the root");

  identifier = testEditor.editor.focus.selectedPatches.firstObject.deIdentifierValue;
  duplicatedPatch = [rootGraph findPatchWithIdentifier:identifier];
  XCTAssertEqualObjects(
    duplicatedPatch.name, [originalName stringByAppendingString:@" Copy"], @"did not append ` Copy`");

  [testEditor evaluateAndWaitEditorUpdate:self];
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
  XCTAssertTrue(CGSizeEqualToSize(groupSize.cgSize(), layerInfo.boundingRectInRoot.size),
                @"Duplicated layer should have same size.");

  // 3. Duplicate multiple layers (rectangleA and aGroup).
  patch = rectangleLayer.patch;
  DEPatchInstance *groupPatch = groupLayer.patch;
  originalName = patch.name;
  NSString *originalGroupName = groupPatch.name;
  initialNumberOfPatches = testEditor.modelController.composition.root.patchGraph.patches.count;

  [testEditor.editor setFocus:[DEEditorFocus layerPatches:@[ @(rectangleA), @(aGroup) ]]];
  pasteInfo = [testEditor.editor copy:testEditor.editor.focus.selectedPatches];
  duplicated = [testEditor.editor paste:pasteInfo
                          isDuplicating:YES
                 insertInsideIfPossible:NO // Do not insert duplication inside itself
              patchEditorDataApplicator:NULL
               editorMutationApplicator:^DEInsertionModel *_Nonnull(DEInsertionModel *_Nonnull im,
                                                                    NSArray<DEPatchInstance *> *_Nonnull) {
                 return im;
               }
                                  error:&error];

  XCTAssertTrue(duplicated, @"Error duplicating patch %@", error);
  XCTAssertTrue(testEditor.editor.focus.selectedPatches.count == 2, @"No selected patches after duplication");

  rootGraph = testEditor.modelController.composition.root.patchGraph;
  XCTAssertNotNil(rootGraph);
  XCTAssertTrue(initialNumberOfPatches + 3 == testEditor.modelController.composition.root.patchGraph.patches.count,
                @"After duplication there should be 3 more patches in the root");

  DEPatchInstance *rectangleInstance =
    [rootGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.name isEqualToString:[NSString stringWithFormat:@"%@ Copy", originalName]];
    }];
  DEPatchInstance *groupInstance =
    [rootGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return [object.name isEqualToString:[NSString stringWithFormat:@"%@ Copy", originalGroupName]];
    }];
  XCTAssertNotNil(rectangleInstance, @"did not find `Rectangle Copy`");
  XCTAssertNotNil(groupInstance, @"did not find `Group Copy`");

  [testEditor evaluateAndWaitEditorUpdate:self];
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:rectangleInstance.identifier loopIndex:0];
  DREditingLayerInfo *groupLayerInfo = [testEditor layerInfoForEditingForLayerPatch:groupInstance.identifier
                                                                          loopIndex:0];
  XCTAssertTrue(CGSizeEqualToSize(rectangleASize.cgSize(), layerInfo.boundingRectInRoot.size),
                @"Duplicated rectangle should have same size.");
  XCTAssertTrue(CGSizeEqualToSize(groupSize.cgSize(), groupLayerInfo.boundingRectInRoot.size),
                @"Duplicated group should have same size.");
}

@end
