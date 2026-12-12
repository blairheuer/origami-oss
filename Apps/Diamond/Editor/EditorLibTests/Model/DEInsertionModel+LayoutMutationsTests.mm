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
#import <EditorLib/DEInsertionModel+LayoutMutations.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

@interface DEInsertionModelLayoutMutationsTests : XCTestCase
@end

@implementation DEInsertionModelLayoutMutationsTests

- (void)testEnableSmartLayoutTwoHorizontalLayersSpacedAndAligned
{
  using namespace diamond::engine;
  DTComposition c = DTComposition(1000).child(
    DTScreen(100).child(DTGroup(101)
                          .position(DTAbsolute(0, 0))
                          .size(DTSize(30, 10))
                          .child(DTRectangle(1).position(DTAbsolute(20, 0)).size(DTSize(10, 10)))
                          .child(DTRectangle(2).position(DTAbsolute(0, 0)).size(DTSize(10, 10)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEInsertionModel *current = [testEditor.editor rootInsertionModel];

  current = [current smartLayout:YES
                         onGroup:[testEditor.modelController.composition.root findPatchWithIdentifier:101]
         propertyValuesInterface:testEditor
                   bindingsState:nil
                allowSizeUpdates:YES];

  DECanvasLayerModel *groupLayer = [testEditor canvasLayerModelForIdentifier:101];
  DEValue *sizeVal = [current valueFromProperty:groupLayer.sizeProperty];
  DEValue *expectedSize = [DEValue valueWithDimensionVec2:DimensionVec2MakeAuto()];
  XCTAssertEqualObjects(sizeVal, expectedSize, @"Size does not match");

  DEValue *spacingVal = [current valueFromProperty:groupLayer.layoutSpacingProperty];
  DEValue *expectedSpacing = [DEValue valueWithSpacingVec2:SpacingVec2Make(10, 0)];
  XCTAssertEqualObjects(spacingVal, expectedSpacing, @"Spacing does not match");

  DELayer *groupHierarchy = [current.patch.layerHierarchy find:101];
  NSArray<NSNumber *> *identifiers = [groupHierarchy.sublayers map:^id(__kindof DELayer *obj) {
    return @(obj.identifier);
  }];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];
  XCTAssertEqualObjects(expectedOrderIdentifiers,
                        identifiers,
                        @"Order of children %@ is not equal to %@",
                        identifiers,
                        expectedOrderIdentifiers);
}

- (void)testSmartLayoutWithDifferentAnchorPointLayers
{
  using namespace diamond::engine;
  DTComposition c = DTComposition(1000).child(DTScreen(100).child(
    DTGroup(101)
      .position(DTAbsolute(0, 0))
      .size(DTSize(183, 137))
      .child(DTRectangle(1).position(DTAbsolute(22.5, 49.5)).size(DTSize(38, 38)).anchor({0, 0}))
      .child(DTRectangle(2).position(DTAbsolute(72.5, 49.5)).size(DTSize(38, 38)).anchor({0, 0}))
      .child(DTRectangle(3).position(DTAbsolute(122.5, 49.5)).size(DTSize(38, 38)).anchor({0, 0}))));

  NSError *error = nil;
  DETestEditor *tlTestEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEInsertionModel *tlInsertionModel = [tlTestEditor.editor rootInsertionModel];

  tlInsertionModel =
    [tlInsertionModel smartLayout:YES
                          onGroup:[tlTestEditor.modelController.composition.root findPatchWithIdentifier:101]
          propertyValuesInterface:tlTestEditor
                    bindingsState:nil
                 allowSizeUpdates:NO];

  DECanvasLayerModel *groupLayer = [tlTestEditor canvasLayerModelForIdentifier:101];
  DEValue *sizeVal = [tlInsertionModel valueFromProperty:groupLayer.sizeProperty];
  DEValue *expectedSize = [DEValue valueWithDimensionVec2:DimensionVec2(DimensionMake(183), DimensionMake(137))];
  XCTAssertEqualObjects(sizeVal, expectedSize, @"Size does not match");

  DEValue *directionVal = [tlInsertionModel valueFromProperty:groupLayer.layoutDirectionProperty];
  DEValue *expectedDirection = [DEValue valueWithInteger:1];
  XCTAssertEqualObjects(directionVal, expectedDirection, @"Direction does not match");

  DEValue *alignmentVal = [tlInsertionModel valueFromProperty:groupLayer.layoutAlignmentProperty];
  DEValue *expectedAlignment = [DEValue valueWithFloatVec2:{0.5, 0.5}];
  XCTAssertEqualObjects(alignmentVal, expectedAlignment, @"Alignment does not match");

  DEValue *spacingVal = [tlInsertionModel valueFromProperty:groupLayer.layoutSpacingProperty];
  DEValue *expectedSpacing = [DEValue valueWithSpacingVec2:SpacingVec2Make(12, 0)];
  XCTAssertEqualObjects(spacingVal, expectedSpacing, @"Spacing does not match");

  DEValue *paddingVal = [tlInsertionModel valueFromProperty:groupLayer.layoutPaddingProperty];
  DEValue *expectedPadding = [DEValue valueWithFloatVec4:{0, 22.5, 0, 22.5}];
  XCTAssertEqualObjects(paddingVal, expectedPadding, @"Padding does not match");

  DELayer *groupHierarchy = [tlInsertionModel.patch.layerHierarchy find:101];
  NSArray<NSNumber *> *identifiers = [groupHierarchy.sublayers map:^id(__kindof DELayer *obj) {
    return @(obj.identifier);
  }];

  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @3, @2, @1 ];
  XCTAssertEqualObjects(expectedOrderIdentifiers,
                        identifiers,
                        @"Order of children %@ is not equal to %@",
                        identifiers,
                        expectedOrderIdentifiers);

  // Now we create a composition that is visually exactly the same as the previous one
  // but all layers have different anchor point. The results after grouping with smart layout should be the same.
  DTComposition d = DTComposition(1000).child(
    DTScreen(100).child(DTGroup(101)
                          .position(DTAbsolute(0, 0))
                          .size(DTSize(183, 137))
                          .child(DTRectangle(1).position(DTAbsolute(-122.5, 49.5)).size(DTSize(38, 38)).anchor({1, 0}))
                          .child(DTRectangle(2).position(DTAbsolute(72.5, -49.5)).size(DTSize(38, 38)).anchor({0, 1}))
                          .child(DTRectangle(3).position(DTAbsolute(-22.5, 0)).size(DTSize(38, 38)).anchor({1, 0.5}))));

  DETestEditor *nonTLTestEditor = [DETestEditor editorFromTestComposition:d test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEInsertionModel *nonTLInsertionModel = [nonTLTestEditor.editor rootInsertionModel];

  nonTLInsertionModel =
    [nonTLInsertionModel smartLayout:YES
                             onGroup:[nonTLTestEditor.modelController.composition.root findPatchWithIdentifier:101]
             propertyValuesInterface:nonTLTestEditor
                       bindingsState:nil
                    allowSizeUpdates:NO];

  DECanvasLayerModel *groupLayer2 = [nonTLTestEditor canvasLayerModelForIdentifier:101];
  DEValue *sizeVal2 = [nonTLInsertionModel valueFromProperty:groupLayer2.sizeProperty];
  DEValue *directionVal2 = [nonTLInsertionModel valueFromProperty:groupLayer2.layoutDirectionProperty];
  DEValue *alignmentVal2 = [nonTLInsertionModel valueFromProperty:groupLayer2.layoutAlignmentProperty];
  DEValue *spacingVal2 = [nonTLInsertionModel valueFromProperty:groupLayer2.layoutSpacingProperty];
  DEValue *paddingVal2 = [nonTLInsertionModel valueFromProperty:groupLayer2.layoutPaddingProperty];

  XCTAssertEqualObjects(sizeVal, sizeVal2, @"Size does not match");
  XCTAssertEqualObjects(directionVal, directionVal2, @"Direction does not match");
  XCTAssertEqualObjects(alignmentVal, alignmentVal2, @"Alignment does not match");
  XCTAssertEqualObjects(spacingVal, spacingVal2, @"Spacing does not match");
  XCTAssertEqualObjects(paddingVal, paddingVal2, @"Padding does not match");

  DELayer *groupHierarchy2 = [nonTLInsertionModel.patch.layerHierarchy find:101];
  NSArray<NSNumber *> *identifiers2 = [groupHierarchy2.sublayers map:^id(__kindof DELayer *obj) {
    return @(obj.identifier);
  }];

  XCTAssertEqualObjects(
    identifiers2, identifiers, @"Order of children %@ is not equal to %@", identifiers, expectedOrderIdentifiers);
}

- (void)testSmartGroupingWithDifferentAnchorPointsTopHierarchy
{
  using namespace diamond::engine;
  DTComposition c = DTComposition(1000).child(
    DTGroup(101)
      .position(DTAbsolute(67, 152))
      .size(DTSize(300, 300)) // Default
      .child(DTRectangle(1).position(DTAbsolute(-95, -160.5)).size(DTSize(51, 33)).anchor({0.5, 0.5}))
      .child(DTRectangle(2).position(DTAbsolute(-172.5, 152)).size(DTSize(34, 42)).anchor({1., 0.}))
      .child(DTRectangle(3).position(DTAbsolute(253, -485.5)).size(DTSize(38, 17)).anchor({0., 1.})));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEInsertionModel *currentIM = [testEditor.editor rootInsertionModel];

  currentIM = [currentIM smartLayout:YES
                             onGroup:[testEditor.editor.currentContainer findPatchWithIdentifier:101]
             propertyValuesInterface:testEditor
                       bindingsState:nil
                    allowSizeUpdates:YES];

  DECanvasLayerModel *groupLayer = [testEditor canvasLayerModelForIdentifier:101];
  DEValue *sizeVal = [currentIM valueFromProperty:groupLayer.sizeProperty];
  DEValue *expectedSize = [DEValue valueWithDimensionVec2:DimensionVec2(DimensionMake(224), DimensionMakeAuto())];
  XCTAssertEqualObjects(sizeVal, expectedSize, @"Size does not match");

  DEValue *directionVal = [currentIM valueFromProperty:groupLayer.layoutDirectionProperty];
  DEValue *expectedDirection = [DEValue valueWithInteger:1];
  XCTAssertEqualObjects(directionVal, expectedDirection, @"Direction does not match");

  DEValue *spacingVal = [currentIM valueFromProperty:groupLayer.layoutSpacingProperty];
  DEValue *expectedSpacing =
    [DEValue valueWithSpacingVec2:{Spacing(SpacingType::BETWEEN, 0), Spacing(SpacingType::FIXED, 0)}];
  XCTAssertEqualObjects(spacingVal, expectedSpacing, @"Spacing does not match");

  DEValue *paddingVal = [currentIM valueFromProperty:groupLayer.layoutPaddingProperty];
  DEValue *expectedPadding = [DEValue valueWithFloatVec4:{0, 0, 0, 0}];
  XCTAssertEqualObjects(paddingVal, expectedPadding, @"Padding does not match");

  DELayer *groupHierarchy = [currentIM.patch.layerHierarchy find:101];
  NSArray<NSNumber *> *identifiers = [groupHierarchy.sublayers map:^id(__kindof DELayer *obj) {
    return @(obj.identifier);
  }];

  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @3, @2, @1 ];
  XCTAssertEqualObjects(expectedOrderIdentifiers,
                        identifiers,
                        @"Order of children %@ is not equal to %@",
                        identifiers,
                        expectedOrderIdentifiers);
}

- (void)testSmartGroupingWithOverflowLayersDoesntCauseNegativePadding
{
  using namespace diamond::engine;
  DTComposition c = DTComposition(1000).child(
    DTGroup(101)
      .position(DTAbsolute(0, 0))
      .size(DTSize(300, 300)) // Default
      .child(DTRectangle(1).position(DTAbsolute(0, 0)).size(DTSize(400, 400)).anchor({0, 0})));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEInsertionModel *currentIM = [testEditor.editor rootInsertionModel];

  currentIM = [currentIM smartLayout:YES
                             onGroup:[testEditor.editor.currentContainer findPatchWithIdentifier:101]
             propertyValuesInterface:testEditor
                       bindingsState:nil
                    allowSizeUpdates:NO];

  DECanvasLayerModel *groupLayer = [testEditor canvasLayerModelForIdentifier:101];
  DEValue *paddingVal = [currentIM valueFromProperty:groupLayer.layoutPaddingProperty];
  DEValue *expectedPadding = [DEValue valueWithFloatVec4:{0, 0, 0, 0}];
  XCTAssertEqualObjects(paddingVal, expectedPadding, @"Padding does not match");

  DEValue *sizeVal = [currentIM valueFromProperty:groupLayer.sizeProperty];
  DEValue *expectedSize = [DEValue valueWithDimensionVec2:{DimensionMake(300), DimensionMake(300)}];
  XCTAssertEqualObjects(sizeVal, expectedSize, @"Size does not match");
}

@end
