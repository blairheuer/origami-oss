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

#import <XCTest/XCTest.h>

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DECanvasAlignmentOperations.h>
#import <EditorLib/DEEditor.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/MapUtil.h>

@interface DECanvasAlignmentTests : XCTestCase
@end

@implementation DECanvasAlignmentTests

#pragma mark - Utilities and Initializers

static NSArray<DECanvasLayerModel *> *_selectedLayersFromFocus(DEEditorFocus *focus, DEPatchContainer *currentContainer)
{
  NSArray<DEPatchInstance *> *patches = [currentContainer findPatchesWithIdentifiers:focus.selectedPatches];
  return [patches map:^DECanvasLayerModel *(DEPatchInstance *patch) {
    return [DECanvasLayerModel modelWithLayerPatch:patch bindingsState:nil];
  }];
}

static BOOL validateAlignmentRects(std::vector<DECanvasAlignmentRectInfo> alignedRects,
                                   std::map<DEIdentifier, DEFloatVec3> expectedMap,
                                   NSString **message)
{
  for (const auto &alignedInfo : alignedRects) {
    DECanvasLayerModel *model = alignedInfo.getModel();
    DEFloatVec3 newPosition = alignedInfo.alignedPosition();
    if (!model.positionProperty) {
      *message = @"model should have a position port";
      return NO;
    }

    const auto expectedPosition = folly::get_optional<std::optional>(expectedMap, model.identifier);
    if (expectedPosition.has_value()) {
      auto expectedVal = expectedPosition.value();
      if (!(expectedVal == newPosition)) {
        *message =
          [NSString stringWithFormat:@"new position {%.2f, %.2f, %.2f} differs from the expected {%.2f, %.2f, %.2f}",
                                     newPosition.x,
                                     newPosition.y,
                                     newPosition.z,
                                     expectedVal.x,
                                     expectedVal.y,
                                     expectedVal.z];
        return NO;
      }
    } else {
      *message = @"identifier not found";
      return NO;
    }
  }
  return YES;
}

- (void)testAlignmentInDTComposition:(DTComposition)composition
                           operation:(DECanvasAlignmentOperation)operation
          expectedLayersAndPositions:(std::map<DEIdentifier, DEFloatVec3>)expectedLayersAndPositions
{
  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  NSMutableArray<NSNumber *> *selectedIdentifiers =
    [NSMutableArray arrayWithCapacity:expectedLayersAndPositions.size()];
  for (const auto &l : expectedLayersAndPositions) {
    [selectedIdentifiers addObject:@(l.first)];
  }

  [testEditor.editor setFocus:[DEEditorFocus layerPatches:selectedIdentifiers]];

  DEPatchContainer *currentContainer = testEditor.editor.currentContainer;

  NSArray<DECanvasLayerModel *> *selectedLayerModels =
    _selectedLayersFromFocus(testEditor.editor.focus, currentContainer);

  const auto &alignedRects = DECanvasAlignLayers(selectedLayerModels,
                                                 testEditor.rendererInspector,
                                                 currentContainer,
                                                 operation,
                                                 testEditor.modelController.device.screenScale);

  XCTAssertEqual(expectedLayersAndPositions.size(),
                 alignedRects.size(),
                 @"aligned rects should have %lu element",
                 expectedLayersAndPositions.size());

  NSString *errorMsg = nil;
  BOOL v = validateAlignmentRects(alignedRects, expectedLayersAndPositions, &errorMsg);
  XCTAssertTrue(v, @"%@", errorMsg);
}

- (void)testAlignmentOfSingleLayer:(DEIdentifier)layerID
                   InDTComposition:(DTComposition)composition
                         operation:(DECanvasAlignmentOperation)operation
                  expectedPosition:(DEFloatVec3)expectedPosition
{
  [self testAlignmentInDTComposition:composition
                           operation:operation
          expectedLayersAndPositions:{{layerID, expectedPosition}}];
}

- (void)testSingleLayerAlignmentInsideArtboard:(DECanvasAlignmentOperation)operation
                              startingPosition:(DEFloatVec2)startingPos
                              expectedPosition:(DEFloatVec3)expectedPosition
{
  DTComposition c = DTComposition(751215).child(DTScreen(868573).child(
    DTRectangle(478175).position(DTAbsolute(startingPos.x, startingPos.y)).size(DTSize(90.00, 90.00))));

  [self testAlignmentOfSingleLayer:478175 InDTComposition:c operation:operation expectedPosition:expectedPosition];
}

- (void)testSingleLayerAlignmentInsideGroup:(DECanvasAlignmentOperation)operation
                           startingPosition:(DEFloatVec2)startingPos
                           expectedPosition:(DEFloatVec3)expectedPosition
{
  DTComposition c = DTComposition(751215).child(DTScreen(868573).child(
    DTGroup(880019)
      .position(DTAbsolute(6.00, 167.00))
      .size(DTSize(338.00, 123.00))
      .child(DTRectangle(852726).position(DTAbsolute(startingPos.x, startingPos.y)).size(DTSize(20.00, 25.00)))));

  [self testAlignmentOfSingleLayer:852726 InDTComposition:c operation:operation expectedPosition:expectedPosition];
}

#pragma mark - Test Single Layer inside artboard

- (void)testAlignLeftSingleLayerInsideScreen
{
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationLeft
                              startingPosition:{142.00, 288.0}
                              expectedPosition:{0.0, 288.0, 0}];
}

- (void)testAlignRightSingleLayerInsideScreen
{
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationRight
                              startingPosition:{142.00, 288.0}
                              expectedPosition:{285.0, 288.0, 0}];
}

- (void)testAlignCenterSingleLayerInsideScreen
{
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationCenter
                              startingPosition:{22.00, 88.0}
                              expectedPosition:{142.5, 88.0, 0}];
}

- (void)testAlignTopSingleLayerInsideScreen
{
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationTop
                              startingPosition:{142.0, 288.0}
                              expectedPosition:{142.0, 0, 0}];
}

- (void)testAlignBottomSingleLayerInsideScreen
{
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationBottom
                              startingPosition:{142.0, 288.0}
                              expectedPosition:{142.0, 577.0, 0}];
}

- (void)testAlignMiddleSingleLayerInsideScreen
{
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationMiddle
                              startingPosition:{142.5, 288.5}
                              expectedPosition:{142.5, 288.5, 0}];
}

- (void)testAlignDistributeVerticallySingleLayerInsideScreen
{
  // Distributing a single layer should have no effect, so the expected position should be the same.
  [self testSingleLayerAlignmentInsideArtboard:DECanvasAlignmentOperationDistributeVertically
                              startingPosition:{14.5, 28.5}
                              expectedPosition:{14.5, 28.5, 0}];
}

#pragma mark - Test Single Layer inside group

- (void)testAlignLeftSingleLayerInsideGroup
{
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationLeft
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{0.0, 16.0, 0}];
}

- (void)testAlignRightSingleLayerInsideGroup
{
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationRight
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{318.0, 16.0, 0}];
}

- (void)testAlignCenterSingleLayerInsideGroup
{
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationCenter
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{159.0, 16.0, 0}];
}

- (void)testAlignTopSingleLayerInsideGroup
{
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationTop
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{38.0, 0, 0}];
}

- (void)testAlignBottomSingleLayerInsideGroup
{
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationBottom
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{38.0, 98.0, 0}];
}

- (void)testAlignMiddleSingleLayerInsideGroup
{
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationMiddle
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{38.0, 49.0, 0}];
}

- (void)testAlignDistributeHorizontallySingleLayerInsideGroup
{
  // Distributing a single layer should have no effect, so the expected position should be the same.
  [self testSingleLayerAlignmentInsideGroup:DECanvasAlignmentOperationDistributeHorizontally
                           startingPosition:{38.0, 16.0}
                           expectedPosition:{38.0, 16.0, 0}];
}

#pragma mark - Test Alignment on multiple layers

- (void)testMultipleLayersDistributeHorizontally
{
  DTComposition c = DTComposition(751215).child(DTScreen(868573).child(
    DTGroup(880019)
      .position(DTAbsolute(6.00, 167.00))
      .size(DTSize(338.00, 123.00))
      .child(DTRectangle(182778).position(DTAbsolute(216.00, 54.00)).size(DTSize(48.00, 34.00)))
      .child(DTRectangle(174802).position(DTAbsolute(164.00, 45.00)).size(DTSize(10.00, 33.00)))
      .child(DTRectangle(774736).position(DTAbsolute(112.00, 63.00)).size(DTSize(18.00, 34.00)))
      .child(DTRectangle(852726).position(DTAbsolute(47.00, 55.00)).size(DTSize(20.00, 25.00)))));

  std::map<DEIdentifier, DEFloatVec3> expectationMap = {
    {852726, {47.0, 55.0, 0}},
    {774736, {107.5, 63.0, 0}},
    {174802, {165.5, 45.0, 0}},
    {182778, {216.0, 54.0, 0}},
  };

  [self testAlignmentInDTComposition:c
                           operation:DECanvasAlignmentOperationDistributeHorizontally
          expectedLayersAndPositions:expectationMap];
}

- (void)testMultipleLayersDistributeVertically
{
  DTComposition c = DTComposition(751215).child(DTScreen(868573).child(
    DTGroup(880019)
      .position(DTAbsolute(6.00, 167.00))
      .size(DTSize(338.00, 123.00))
      .child(DTRectangle(182778).position(DTAbsolute(205.00, 61.50)).size(DTSize(48.00, 34.00)))
      .child(DTRectangle(174802).position(DTAbsolute(165.5, 45.00)).size(DTSize(10.00, 33.00)))
      .child(DTRectangle(774736).position(DTAbsolute(92.00, 78.00)).size(DTSize(18.00, 34.00)))
      .child(DTRectangle(852726).position(DTAbsolute(53.00, 23.00)).size(DTSize(20.00, 25.00)))));

  std::map<DEIdentifier, DEFloatVec3> expectationMap = {
    {852726, {53.0, 23.0, 0}},
    {774736, {92.0, 78.0, 0}},
    {174802, {165.5, 35.5, 0}},
    {182778, {205.0, 56.5, 0}},
  };

  [self testAlignmentInDTComposition:c
                           operation:DECanvasAlignmentOperationDistributeVertically
          expectedLayersAndPositions:expectationMap];
}

- (void)testMultipleLayersDifferentParentsCenterAlignment
{
  DTComposition c = DTComposition(751215).child(
    DTScreen(868573)
      .child(DTRectangle(221093).position(DTAbsolute(268.00, 364.00)).size(DTSize(30.00, 44.00)))
      .child(DTGroup(819228).position(DTAbsolute(135.00, 324.00)).size(DTSize(47.00, 53.00)))
      .child(DTGroup(120252)
               .position(DTAbsolute(200.00, 245.00))
               .size(DTSize(83.00, 55.00))
               .child(DTGroup(952359)
                        .size(DTSize(83.00, 55.00))
                        .child(DTRectangle(312017).position(DTAbsolute(38.00, 28.00)).size(DTSize(25.00, 21.00)))))
      .child(DTGroup(173409)
               .position(DTAbsolute(125.00, 109.00))
               .size(DTSize(114.00, 90.00))
               .child(DTRectangle(284521).position(DTAbsolute(48.00, 50.00)).size(DTSize(32.00, 27.00)))));

  std::map<DEIdentifier, DEFloatVec3> expectationMap = {
    {221093, {201.5, 364.0, 0}},
    {819228, {193.0, 324.0, 0}},
    {312017, {4.0, 28.0, 0}},
    {284521, {75.5, 50.0, 0}},
  };

  [self testAlignmentInDTComposition:c
                           operation:DECanvasAlignmentOperationCenter
          expectedLayersAndPositions:expectationMap];
}

@end
