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

#import <EditorLib/DEInsertionModel+LayerArrangementMutations.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorModel/DEModel.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Utils.h>
#import <Utils/NSArray+DAdditions.h>

@interface DEInsertionModel_ArrangeInsertionTests : XCTestCase {
  DEPatchLibrary *_patchLibrary;
}

@end

@implementation DEInsertionModel_ArrangeInsertionTests

- (void)setUp
{
  if (!_patchLibrary) {
    _patchLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
  }
}

#pragma mark - Tests: - bringLayersToFront: Tests
- (void)testBringSingleLayerToFrontInFlatHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(3000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(2000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringMultipleContiguousLayersToFrontInFlatHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000, @3000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(3000))
                             .child(DTRectangle(1000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringMultipleNonContiguousLayersToFrontInFlatHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .child(DTRectangle(4000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000, @4000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(4000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayersToFrontInNestedHierarchy
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000).child(DTRectangle(1100)).child(DTRectangle(1200)).child(DTRectangle(1300)))
      .child(DTGroup(2000)
               .child(DTRectangle(2100))
               .child(DTGroup(2200)
                        .child(DTRectangle(2210))
                        .child(DTGroup(2220).child(DTRectangle(2221)).child(DTRectangle(2222)))))
      .child(DTRectangle(3000))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1300, @2000, @2200, @2222 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(2000)
               .child(DTGroup(2200)
                        .child(DTRectangle(2210))
                        .child(DTGroup(2220).child(DTRectangle(2222)).child(DTRectangle(2221))))
               .child(DTRectangle(2100)))
      .child(DTGroup(1000).child(DTRectangle(1300)).child(DTRectangle(1100)).child(DTRectangle(1200)))
      .child(DTRectangle(3000))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Tests: - sendLayersToBack: Tests
- (void)testSendSingleLayerToBackInFlatHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(3000))
                             .child(DTRectangle(1000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendMultipleContiguousLayersToBackInFlatHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1000, @2000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(3000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(2000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendMultipleNonContiguousLayersToBackInFlatHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .child(DTRectangle(4000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1000, @3000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(4000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayersToBackInNestedHierarchy
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000).child(DTRectangle(1100)).child(DTRectangle(1200)).child(DTRectangle(1300)))
      .child(DTGroup(2000)
               .child(DTRectangle(2100))
               .child(DTGroup(2200)
                        .child(DTRectangle(2210))
                        .child(DTGroup(2220).child(DTRectangle(2221)).child(DTRectangle(2222)))))
      .child(DTRectangle(3000))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [DEInsertionModel modelWithPatch:before values:@{} focusAfterInsertion:nil];
  im = [im arrangeLayers:@[ @1000, @1200, @2100, @2210 ] operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(2000)
               .child(DTGroup(2200)
                        .child(DTGroup(2220).child(DTRectangle(2221)).child(DTRectangle(2222)))
                        .child(DTRectangle(2210)))
               .child(DTRectangle(2100)))
      .child(DTRectangle(3000))
      .child(DTGroup(1000).child(DTRectangle(1100)).child(DTRectangle(1300)).child(DTRectangle(1200)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Tests: - bringLayersForward: Tests
- (void)testBringingSingleLayerForwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .child(DTRectangle(2000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringingMultipleContiguousLayersForwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000, @3000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(3000))
                             .child(DTRectangle(1000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringingMultipleNonContiguousLayersForwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .child(DTRectangle(4000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000, @4000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(4000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Tests: - sendLayersBackwards: Tests
- (void)testSendingSingleLayerBackwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendingMultipleContiguousLayersBackwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1000, @2000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(3000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(2000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendingMultipleNonContiguousLayersBackwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(3000))
                           .child(DTRectangle(4000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1000, @3000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(4000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Nested Children Tests
- (void)testArrangingLayersInDeepHierarchy
{
  DERoot *const before = DTComposition(1)
                           .child(DTGroup(1000)
                                    .child(DTRectangle(1100))
                                    .child(DTRectangle(1200))
                                    .child(DTGroup(1300)
                                             .child(DTRectangle(1310))
                                             .child(DTGroup(1320).child(DTRectangle(1321)).child(DTRectangle(1322)))
                                             .child(DTRectangle(1330))))
                           .child(DTGroup(2000)
                                    .child(DTRectangle(2100))
                                    .child(DTGroup(2200)
                                             .child(DTRectangle(2210))
                                             .child(DTGroup(2220).child(DTRectangle(2221)).child(DTRectangle(2222)))))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [DEInsertionModel modelWithPatch:before values:@{} focusAfterInsertion:nil];
  im = [im arrangeLayers:@[ @1322, @2200, @2222 ] operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTGroup(1000)
                                      .child(DTRectangle(1100))
                                      .child(DTRectangle(1200))
                                      .child(DTGroup(1300)
                                               .child(DTRectangle(1310))
                                               .child(DTGroup(1320).child(DTRectangle(1322)).child(DTRectangle(1321)))
                                               .child(DTRectangle(1330))))
                             .child(DTGroup(2000)
                                      .child(DTGroup(2200)
                                               .child(DTRectangle(2210))
                                               .child(DTGroup(2220).child(DTRectangle(2222)).child(DTRectangle(2221))))
                                      .child(DTRectangle(2100)))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Mask Tests
- (void)testBringingLayerForwardWithSingleMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000).mask(DTRectangle(2001)))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000).mask(DTRectangle(2001)))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendingLayerBackwardWithSingleMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000).mask(DTRectangle(2001)))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .child(DTRectangle(2000).mask(DTRectangle(2001)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringingLayerToFrontWithSingleMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000).mask(DTRectangle(2001)))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000).mask(DTRectangle(2001)))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendingLayerToBackWithSingleMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000).mask(DTRectangle(2001)))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000))
                             .child(DTRectangle(2000).mask(DTRectangle(2001)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testMovingMaskedLayerContainsItToTheListOfMaskedLayers
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(100).mask(DTRectangle(101)))
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000).mask(DTRectangle(2001)).mask(DTRectangle(2002)))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2001 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(100).mask(DTRectangle(101)))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(2000).mask(DTRectangle(2001)).mask(DTRectangle(2002)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testMovingMaskedLayerForwards
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(2000)
                                    .mask(DTRectangle(2001))
                                    .mask(DTRectangle(2002))
                                    .mask(DTRectangle(2003))
                                    .mask(DTRectangle(2004)))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @2004 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(2000)
                                      .mask(DTRectangle(2001))
                                      .mask(DTRectangle(2002))
                                      .mask(DTRectangle(2004))
                                      .mask(DTRectangle(2003)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringingNormalLayerForwardWithMaskedLayerAbove
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(2000).mask(DTRectangle(2001)))
                           .child(DTRectangle(3000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(3000))
                             .child(DTRectangle(2000).mask(DTRectangle(2001)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayerToFrontWhenMaskIsWithinAGroup
{
  DERoot *const before = DTComposition(1)
                           .child(DTGroup(2001)
                                    .child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001))))
                                    .child(DTRectangle(4000))
                                    .child(DTRectangle(5000)))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @5000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected = DTComposition(1)
                             .child(DTGroup(2001)
                                      .child(DTRectangle(5000))
                                      .child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001))))
                                      .child(DTRectangle(4000)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayerForwardWhenMaskIsWithinAGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(
        DTGroup(2001).child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001)))).child(DTRectangle(4000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @4000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected =
    DTComposition(1)
      .child(
        DTGroup(2001).child(DTRectangle(4000)).child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayerBackwardsWhenMaskIsWithinAGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(
        DTGroup(2001).child(DTRectangle(4000)).child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @4000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected =
    DTComposition(1)
      .child(
        DTGroup(2001).child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001)))).child(DTRectangle(4000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayerToBackWhenMaskIsWithinAGroup
{
  DERoot *const before = DTComposition(1)
                           .child(DTGroup(2001)
                                    .child(DTRectangle(4000))
                                    .child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001))))
                                    .child(DTRectangle(5000)))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @4000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected = DTComposition(1)
                             .child(DTGroup(2001)
                                      .child(DTGroup(3000).child(DTRectangle(3002).mask(DTRectangle(3001))))
                                      .child(DTRectangle(5000))
                                      .child(DTRectangle(4000)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayerToFrontMaskAsGroupWithinAGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayerForwardsMaskAsGroupWithinAGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayerToBackMaskAsGroupWithinAGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayerBackwardsMaskAsGroupWithinAGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayerToFrontMaskAsGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testBringLayerForwardsMaskAsGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationBringForwards];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayerToBackMaskAsGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationSendToBack];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testSendLayerBackwardsMaskAsGroup
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(3000))
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @3000 ]
                                                                    operation:DELayerArrangeOperationSendBackwards];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000)
               .child(DTGroup(2000).child(
                 DTGroup(2001).mask(DTRectangle(2011)).child(DTRectangle(2101)).child(DTRectangle(2102))))
               .child(DTGroup(3000)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Consistency Tests
- (void)testLayersMaintainPositionWhenNoArrangingIsRequired
{
  DERoot *const before =
    DTComposition(1)
      .child(DTGroup(1000).child(DTRectangle(1100)).child(DTRectangle(1200)).child(DTRectangle(1300)))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] arrangeLayers:@[ @1100, @1200, @1300 ]
                                                                    operation:DELayerArrangeOperationBringToFront];

  DEAssertEqualLayerHierarchies(before.layerHierarchy, im.patch.layerHierarchy);

  im = [im arrangeLayers:@[ @1100, @1200, @1300 ] operation:DELayerArrangeOperationSendToBack];

  DEAssertEqualLayerHierarchies(before.layerHierarchy, im.patch.layerHierarchy);
}

#pragma mark - Layer Mask Tests

- (void)testCreateBasicMaskTopToBottom
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(8888))
                           .child(DTRectangle(1000))
                           .child(DTRectangle(2000))
                           .child(DTRectangle(9999))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] createLayerMaskWithLayerId:2000];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(8888))
                             .child(DTRectangle(2000).mask(DTRectangle(1000)))
                             .child(DTRectangle(9999))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testUnsetAsMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(8888))
                           .child(DTRectangle(2000).mask(DTRectangle(1000)))
                           .child(DTRectangle(9999))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] unsetAsMaskWithLayerId:2000];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(8888))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(2000))
                             .child(DTRectangle(9999))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testAddToMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(8888))
                           .child(DTRectangle(1000))
                           .child(DTRectangle(3000).mask(DTRectangle(2000)))
                           .child(DTRectangle(9999))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] addToAdjacentMaskWithLayerId:1000];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(8888))
                             .child(DTRectangle(3000).mask(DTRectangle(1000)).mask(DTRectangle(2000)))
                             .child(DTRectangle(9999))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testRemoveFromMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTRectangle(8888))
                           .child(DTRectangle(3000).mask(DTRectangle(1000)).mask(DTRectangle(2000)))
                           .child(DTRectangle(9999))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] removeFromMaskedLayers:1000];

  DERoot *const expected = DTComposition(1)
                             .child(DTRectangle(8888))
                             .child(DTRectangle(1000))
                             .child(DTRectangle(3000).mask(DTRectangle(2000)))
                             .child(DTRectangle(9999))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

- (void)testUnsetMaskWithinMask
{
  DERoot *const before = DTComposition(1)
                           .child(DTGroup(1000).child(DTRectangle(6000).mask(
                             DTGroup(2000).child(DTRectangle(3000)).child(DTRectangle(5000).mask(DTRectangle(4000))))))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEInsertionModel *im = [[DEInsertionModel modelWithPatch:before values:@{}
                                       focusAfterInsertion:nil] unsetAsMaskWithLayerId:5000];

  DERoot *const expected =
    DTComposition(1)
      .child(DTGroup(1000).child(DTRectangle(6000).mask(
        DTGroup(2000).child(DTRectangle(3000)).child(DTRectangle(4000)).child(DTRectangle(5000)))))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEAssertEqualLayerHierarchies(expected.layerHierarchy, im.patch.layerHierarchy);
}

@end
