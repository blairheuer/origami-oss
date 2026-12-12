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

#import <Model/DELayer.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyDiff.h>
#import <Model/DELayerHierarchyEdit.h>

@interface DELayerHierarchyDiffTests : XCTestCase
@end

@implementation DELayerHierarchyDiffTests

- (void)test_diffingTwoEmptyLayerHierarchies_yieldsAnEmptyDiff
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddingALayer_yieldsADiffWithThatAddedLayer
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ added ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit insertWithNode:added
                                                                           intoParent:0
                                                                              atIndex:0
                                                                     intoMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddedTwoLayersAsParentAndChild_yieldsADiffWithThoseLayers
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *added2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ added2 ] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ added ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]]
                              intoParent:1
                                 atIndex:0
                        intoMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddedTwoLayersSideBySide_yieldsADiffWithThoseLayers
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *added2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ added, added2 ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:1
                        intoMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddedTwoLayersAsSiblings_yieldsADiffWithThoseLayers
{
  DELayer *existing = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ existing ] maskedLayers:@[]];
  DELayer *added2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ added, existing, added2 ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:2
                        intoMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterRemovingALeafLayer_yieldsADiffWithThatLayerRemoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];

  DELayer *innerNoLeaf = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ innerNoLeaf ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit deleteWithNode:2
                                                                           fromParent:1
                                                                            fromIndex:0
                                                                     fromMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterRemovingAnInnerLayer_yieldsADiffWithThatLayerRemovedAndItsChildren
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit deleteWithNode:2 fromParent:1 fromIndex:0 fromMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:0 fromMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterRemovingAnInnerLayerButPreservingTheLeaf_yieldsADiffWithTheInnerLayerRemovedAndTheLeafMoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];

  DELayer *moved = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ moved ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:0
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:1 fromMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)
  test_afterRemovingAnInnerLayerButPreservingTheLeafAndAddingANewOne_yieldsADiffWithTheInnerLayerRemovedAndTheLeafMoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];

  DELayer *added = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *moved = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ moved, added ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:0
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit insertWithNode:added intoParent:0 atIndex:1 intoMaskedLayers:NO],

    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:2 fromMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterReplacingALayer_yieldsADiffWithThoseLayers
{
  DELayer *toRemove = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ toRemove ] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ added ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:3 fromParent:0 fromIndex:1 fromMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALeafToItsParent_yieldsADiffWithThatLeafLayerAsMoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ leaf ] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner ] maskedLayers:@[]];

  DELayer *leaf2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner2 = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ inner2, leaf2 ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                         fromParent:1
                                                                          fromIndex:0
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:1
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALayerToADifferentIndexInTheSameParent_itReportsThatLayerAsMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, d, b, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                         fromParent:0
                                                                          fromIndex:3
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:1
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALayerToIndexZeroInTheSameParent_itReportsThatLayerAsMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ d, a, b, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                         fromParent:0
                                                                          fromIndex:3
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:0
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALayerToIndexOneInTheSameParent_itReportsThatLayerAsMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, d, b, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                         fromParent:0
                                                                          fromIndex:3
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:1
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALayerToTheFirstToLastInTheSameParent_itReportsThatLayerAsMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ b, c, a, d ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:1
                                                                         fromParent:0
                                                                          fromIndex:0
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:2
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALayerToTheLastInTheSameParent_itReportsThatLayerAsMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ b, c, d, a ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:1
                                                                         fromParent:0
                                                                          fromIndex:0
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:3
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterSwappingTwoLayersInTheSameParent_itReportsThatBothLayersMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ d, b, c, a ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  // The order of these two edits is really undefined
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:1
                            fromParent:0
                             fromIndex:0
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:2
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:0
                             fromIndex:3
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:0
                        toMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMessingWithTheChildrenBadly_ItReportsTheCorrectEditScript
{
  DELayer *g = [[DELayer alloc] initWithIdentifier:6 sublayers:@[] maskedLayers:@[]];
  DELayer *f = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d, f, g ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ g, a, d, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:0
                             fromIndex:3
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:1
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:6
                            fromParent:0
                             fromIndex:5
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:0
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:2 fromParent:0 fromIndex:3 fromMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:5 fromParent:0 fromIndex:4 fromMaskedLayers:NO],
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)
  test_afterMovingALayerToADifferentIndexInTheSameParentAndAddingANewChild_itReportsThatLayerAsMovedAndALayerWasAdded
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *added = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, d, added, b, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:0
                             fromIndex:3
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:1
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit insertWithNode:added intoParent:0 atIndex:2 intoMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterGroupingALayer_itReportsThatAGroupWasAddedAndTheLayerMovedIntoTheGroup
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:11 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *group = [[DELayer alloc] initWithIdentifier:5 sublayers:@[ d ] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:11 sublayers:@[ a, group, b, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]]
                              intoParent:11
                                 atIndex:1
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:11
                             fromIndex:4
                      fromMaskedLayers:NO
                              toParent:5
                               toIndex:0
                        toMaskedLayers:NO],
  ];

  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_aftermovingALayerOutOfADeletedGroup_ItReportsTheCorrectEditScript
{
  DELayer *g = [[DELayer alloc] initWithIdentifier:6 sublayers:@[] maskedLayers:@[]];
  DELayer *group = [[DELayer alloc] initWithIdentifier:7 sublayers:@[ g ] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ group, c ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ c, g ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:6
                            fromParent:7
                             fromIndex:0
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:2
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:7 fromParent:0 fromIndex:0 fromMaskedLayers:NO],
  ];
  XCTAssertEqualObjects(expected, result);
  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

#pragma mark - Masked Layers

- (void)test_afterAddingAMaskedLayer_yieldsADiffWithThatAddedLayer
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ added ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit insertWithNode:added
                                                                           intoParent:0
                                                                              atIndex:0
                                                                     intoMaskedLayers:YES] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddedTwoMaskedLayersAsParentAndChild_yieldsADiffWithThoseLayers
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *added2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ added2 ]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ added ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:YES],
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]]
                              intoParent:1
                                 atIndex:0
                        intoMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddedTwoMaskedLayersSideBySide_yieldsADiffWithThoseLayers
{
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];
  DELayer *added2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ added, added2 ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:YES],
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:1
                        intoMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAddedTwoMaskedLayersAsSiblings_yieldsADiffWithThoseLayers
{
  DELayer *existing = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ existing ]];
  DELayer *added2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ added, existing, added2 ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:YES],
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:2
                        intoMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterRemovingALeafMaskedLayer_yieldsADiffWithThatLayerRemoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner ]];

  DELayer *innerNoLeaf = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ innerNoLeaf ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit deleteWithNode:2
                                                                           fromParent:1
                                                                            fromIndex:0
                                                                     fromMaskedLayers:YES] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterRemovingAnInnerMaskedLayer_yieldsADiffWithThatLayerRemovedAndItsChildren
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit deleteWithNode:2 fromParent:1 fromIndex:0 fromMaskedLayers:YES],
    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:0 fromMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterRemovingAnInnerMaskedLayerButPreservingTheLeaf_yieldsADiffWithTheInnerLayerRemovedAndTheLeafMoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner ]];

  DELayer *moved = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ moved ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:0
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:1 fromMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)
  test_afterRemovingAnInnerMaskedLayerButPreservingTheLeafAndAddingANewOne_yieldsADiffWithTheInnerLayerRemovedAndTheLeafMoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner ]];

  DELayer *added = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *moved = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ moved, added ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:0
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit insertWithNode:added intoParent:0 atIndex:1 intoMaskedLayers:YES],

    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:2 fromMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterAllLeafOfTheSameParent_ItYieldsTheCorrectEditScript
{
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c ] maskedLayers:@[]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit deleteWithNode:1 fromParent:0 fromIndex:0 fromMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:2 fromParent:0 fromIndex:0 fromMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:3 fromParent:0 fromIndex:0 fromMaskedLayers:NO],
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterReplacingAMaskedLayer_yieldsADiffWithThoseLayers
{
  DELayer *toRemove = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ toRemove ] maskedLayers:@[]];
  DELayer *added = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ added ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit deleteWithNode:3 fromParent:0 fromIndex:1 fromMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingALeafMaskedLayerToItsParent_yieldsADiffWithThatLeafLayerAsMoved
{
  DELayer *leaf = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[ leaf ]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner ]];

  DELayer *leaf2 = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *inner2 = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ inner2, leaf2 ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                         fromParent:1
                                                                          fromIndex:0
                                                                   fromMaskedLayers:YES
                                                                           toParent:0
                                                                            toIndex:1
                                                                     toMaskedLayers:YES] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingAMaskedLayerToADifferentIndexInTheSameParent_itReportsThatLayerAsMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ a, b, c, d ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ a, d, b, c ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                         fromParent:0
                                                                          fromIndex:3
                                                                   fromMaskedLayers:YES
                                                                           toParent:0
                                                                            toIndex:1
                                                                     toMaskedLayers:YES] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterSwappingTwoMaskedLayersInTheSameParent_itReportsThatBothLayersMoved
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ a, b, c, d ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ d, b, c, a ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  // The order of these two edits is really undefined
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:1
                            fromParent:0
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:2
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:0
                             fromIndex:3
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:0
                        toMaskedLayers:YES]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMessingWithTheMaskedLayersBadly_ItReportsTheCorrectEditScript
{
  DELayer *g = [[DELayer alloc] initWithIdentifier:6 sublayers:@[] maskedLayers:@[]];
  DELayer *f = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ a, b, c, d, f, g ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ g, a, d, c ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:0
                             fromIndex:3
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:1
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:6
                            fromParent:0
                             fromIndex:5
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:0
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit deleteWithNode:2 fromParent:0 fromIndex:3 fromMaskedLayers:YES],
    [DELayerHierarchyEdit deleteWithNode:5 fromParent:0 fromIndex:4 fromMaskedLayers:YES],
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)
  test_afterMovingAMaskedLayerToADifferentIndexInTheSameParentAndAddingANewChild_itReportsThatLayerAsMovedAndALayerWasAdded
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c, d ] maskedLayers:@[]];

  DELayer *added = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, d, added, b, c ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:0
                             fromIndex:3
                      fromMaskedLayers:NO
                              toParent:0
                               toIndex:1
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit insertWithNode:added intoParent:0 atIndex:2 intoMaskedLayers:NO]
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterGroupingAMaskedLayer_itReportsThatAGroupWasAddedAndTheLayerMovedIntoTheGroup
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:11 sublayers:@[] maskedLayers:@[ a, b, c, d ]];

  DELayer *group = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[ d ]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:11 sublayers:@[] maskedLayers:@[ a, group, b, c ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]]
                              intoParent:11
                                 atIndex:1
                        intoMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:4
                            fromParent:11
                             fromIndex:4
                      fromMaskedLayers:YES
                              toParent:5
                               toIndex:0
                        toMaskedLayers:YES],
  ];

  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_aftermovingAMaskedLayerOutOfADeletedGroup_ItReportsTheCorrectEditScript
{
  DELayer *g = [[DELayer alloc] initWithIdentifier:6 sublayers:@[] maskedLayers:@[]];
  DELayer *group = [[DELayer alloc] initWithIdentifier:7 sublayers:@[] maskedLayers:@[ g ]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ group, c ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[] maskedLayers:@[ c, g ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit moveWithNode:6
                            fromParent:7
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:2
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit deleteWithNode:7 fromParent:0 fromIndex:0 fromMaskedLayers:YES],
  ];
  XCTAssertEqualObjects(expected, result);
  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

#pragma mark - Mixed Sublayers and Masked Layers

- (void)test_afterMovingASublayerToMaskedLayers_itReportsThatMove
{
  DELayer *e = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c ] maskedLayers:@[ d, e ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, c ] maskedLayers:@[ d, b, e ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                         fromParent:0
                                                                          fromIndex:1
                                                                   fromMaskedLayers:NO
                                                                           toParent:0
                                                                            toIndex:1
                                                                     toMaskedLayers:YES] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMovingAMaskedToSublayers_itReportsThatMove
{
  DELayer *e = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, c ] maskedLayers:@[ d, e ]];

  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ a, b, e, c ] maskedLayers:@[ d ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[ [DELayerHierarchyEdit moveWithNode:5
                                                                         fromParent:0
                                                                          fromIndex:1
                                                                   fromMaskedLayers:YES
                                                                           toParent:0
                                                                            toIndex:2
                                                                     toMaskedLayers:NO] ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_afterMessingWithAllTheThingsBadly_ItReportsTheCorrectEditScript
{
  DELayer *g = [[DELayer alloc] initWithIdentifier:6 sublayers:@[] maskedLayers:@[]];
  DELayer *f = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *e = [[DELayer alloc] initWithIdentifier:9 sublayers:@[] maskedLayers:@[]];
  DELayer *d = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];
  DELayer *group = [[DELayer alloc] initWithIdentifier:7 sublayers:@[ d ] maskedLayers:@[ f, g, e ]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:1 sublayers:@[] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ b ] maskedLayers:@[ a, group, c ]];

  DELayer *updatedGroup = [[DELayer alloc] initWithIdentifier:7 sublayers:@[ d ] maskedLayers:@[ b, f ]];
  DELayer *newGroup = [[DELayer alloc] initWithIdentifier:8 sublayers:@[ a, updatedGroup ] maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ newGroup ] maskedLayers:@[ c, g ]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  NSArray<DELayerHierarchyEdit *> *expected = @[
    [DELayerHierarchyEdit insertWithNode:[[DELayer alloc] initWithIdentifier:8 sublayers:@[] maskedLayers:@[]]
                              intoParent:0
                                 atIndex:0
                        intoMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:6
                            fromParent:7
                             fromIndex:1
                      fromMaskedLayers:YES
                              toParent:0
                               toIndex:3
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:1
                            fromParent:0
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:8
                               toIndex:0
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:7
                            fromParent:0
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:8
                               toIndex:1
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:0
                             fromIndex:1
                      fromMaskedLayers:NO
                              toParent:7
                               toIndex:0
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit deleteWithNode:9 fromParent:7 fromIndex:2 fromMaskedLayers:YES],
  ];
  XCTAssertEqualObjects(expected, result);

  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

- (void)test_whenMovingALayerToTheLastPosition_itYieldsTheCorrectScript
{
  DELayer *d = [[DELayer alloc] initWithIdentifier:12480451444013939739llu sublayers:@[] maskedLayers:@[]];
  DELayer *c = [[DELayer alloc] initWithIdentifier:15316667196630678646llu sublayers:@[] maskedLayers:@[]];
  DELayer *b = [[DELayer alloc] initWithIdentifier:9954445338125078012llu sublayers:@[] maskedLayers:@[]];
  DELayer *a = [[DELayer alloc] initWithIdentifier:5948656742257862951llu sublayers:@[] maskedLayers:@[]];
  DELayer *group = [[DELayer alloc] initWithIdentifier:13372065476605996381llu sublayers:@[ a, b, c ] maskedLayers:@[]];
  DELayer *old = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ group ] maskedLayers:@[]];

  DELayer *groupUpdated = [[DELayer alloc] initWithIdentifier:13372065476605996381llu
                                                    sublayers:@[ d, b, c, a ]
                                                 maskedLayers:@[]];
  DELayer *updated = [[DELayer alloc] initWithIdentifier:0 sublayers:@[ groupUpdated ] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *result = [DELayerHierarchyDiff editScriptFrom:old to:updated];
  XCTAssertTrue([self doesApplying:result to:old yield:updated]);
}

#pragma mark - Helpers

- (BOOL)doesApplying:(NSArray<DELayerHierarchyEdit *> *)editScript to:(DELayer *)old yield:(DELayer *)updated
{
  return [updated isEqual:[self apply:editScript to:old]];
}

- (DELayer *)apply:(NSArray<DELayerHierarchyEdit *> *)editScript to:(DELayer *)old
{
  __block DELayerHierarchy *current = [DELayerHierarchy newWithRoot:old];
  for (DELayerHierarchyEdit *e in editScript) {
    [e
      matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
        DELayer *parent = [current find:intoParent];
        NSMutableArray<DELayer *> *sublayers = [parent.sublayers mutableCopy];
        if (intoMaskedLayers) {
          sublayers = [parent.maskedLayers mutableCopy];
        }
        [sublayers insertObject:node atIndex:atIndex];
        if (intoMaskedLayers) {
          parent = [parent modelWithMaskedLayers:sublayers];
        } else {
          parent = [parent modelWithSublayers:sublayers];
        }
        current = [current layerHierarchyByReplacingLayerWithId:parent.identifier withLayer:parent];
      }
      update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
        // n/a
      }
      delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
        DELayer *parent = [current find:fromParent];
        NSMutableArray<DELayer *> *sublayers = [parent.sublayers mutableCopy];
        if (fromMaskedLayers) {
          sublayers = [parent.maskedLayers mutableCopy];
        }
        [sublayers removeObjectAtIndex:fromIndex];
        if (fromMaskedLayers) {
          parent = [parent modelWithMaskedLayers:sublayers];
        } else {
          parent = [parent modelWithSublayers:sublayers];
        }
        current = [current layerHierarchyByReplacingLayerWithId:parent.identifier withLayer:parent];
      }
      move:^(DEIdentifier node,
             DEIdentifier fromParent,
             NSUInteger fromIndex,
             BOOL fromMaskedLayers,
             DEIdentifier toParent,
             NSUInteger toIndex,
             BOOL toMaskedLayers) {
        DELayer *dstParent = [current find:fromParent];
        NSMutableArray<DELayer *> *sublayers = [dstParent.sublayers mutableCopy];
        if (fromMaskedLayers) {
          sublayers = [dstParent.maskedLayers mutableCopy];
        }
        DELayer *moving = sublayers[fromIndex];
        [sublayers removeObjectAtIndex:fromIndex];
        if (fromMaskedLayers) {
          dstParent = [dstParent modelWithMaskedLayers:sublayers];
        } else {
          dstParent = [dstParent modelWithSublayers:sublayers];
        }
        current = [current layerHierarchyByReplacingLayerWithId:dstParent.identifier withLayer:dstParent];
        DELayer *parent = [current find:toParent];
        sublayers = [parent.sublayers mutableCopy];
        if (toMaskedLayers) {
          sublayers = [parent.maskedLayers mutableCopy];
        }
        if (sublayers.count < toIndex) {
          [sublayers addObject:moving];
        } else {
          [sublayers insertObject:moving atIndex:toIndex];
        }
        if (toMaskedLayers) {
          parent = [parent modelWithMaskedLayers:sublayers];
        } else {
          parent = [parent modelWithSublayers:sublayers];
        }
        current = current = [current layerHierarchyByReplacingLayerWithId:parent.identifier withLayer:parent];
      }];
  }

  return current.root;
}

@end
