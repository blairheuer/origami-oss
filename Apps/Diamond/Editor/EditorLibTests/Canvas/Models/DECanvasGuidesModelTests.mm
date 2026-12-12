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

#import <EditorLib/DECanvasGuidesModel.h>
#import <EditorLib/DESnappingGuide.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DEPatchModel.h>

@interface DECanvasGuidesModelTests : XCTestCase
@end

@implementation DECanvasGuidesModelTests

#pragma mark +[DECanvasGuidesModel staticGuidesForCurrentContainer:... ]

- (void)test_WhenResizingTheOnlyRectInsideAGroup_ItReturnsThreeGuidesPerAxisToSnapToTheParent
{
  CGSize stateSize = {400, 500};

  DTComposition c = DTComposition()
                      .device({.screenSize = stateSize})
                      .child(DTScreen(1000).child(DTRectangle(1001).size(DTSize(100, 100))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  NSSet<NSNumber *> *selectedLayerIds = [NSSet setWithObject:@1001];
  DEIdentifier focusedLayerIdentifier = 1000;
  NSUInteger loopIndex = 0;
  BOOL capHeightBaseline = NO;

  NSArray<DESnappingGuide *> *result =
    [DECanvasGuidesModel staticGuidesForCurrentContainer:testEditor.editor.currentContainer
                                        selectedLayerIds:selectedLayerIds
                                               stateSize:stateSize
                                  focusedLayerIdentifier:focusedLayerIdentifier
                                       rendererInspector:testEditor.rendererInspector
                                               loopIndex:loopIndex
                                       capHeightBaseline:capHeightBaseline];

  NSArray<DESnappingGuide *> *expected = @[
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisHorizontal tolerance:4 coordinateToSnapTo:0],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000
                                          axis:DECanvasGuideAxisHorizontal
                                     tolerance:4
                            coordinateToSnapTo:200],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000
                                          axis:DECanvasGuideAxisHorizontal
                                     tolerance:4
                            coordinateToSnapTo:400],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisVertical tolerance:4 coordinateToSnapTo:0],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisVertical tolerance:4 coordinateToSnapTo:250],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisVertical tolerance:4 coordinateToSnapTo:500]
  ];
  XCTAssertEqualObjects(expected, result);
}

- (void)test_WhenResizingOneOfTwoRectsInsideAGroup_ItReturnsGuidesToSnapToBothTheParent_AndTheSibling
{
  CGSize stateSize = {400, 500};

  DTComposition c = DTComposition()
                      .device({.screenSize = stateSize})
                      .child(DTScreen(1000)
                               .child(DTRectangle(1001).size(DTSize(100, 100)))
                               .child(DTRectangle(1002).position(DTAbsolute(50, 50)).size(DTSize(200, 200))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  NSSet<NSNumber *> *selectedLayerIds = [NSSet setWithObject:@1001];
  DEIdentifier focusedLayerIdentifier = 1000;
  NSUInteger loopIndex = 0;
  BOOL capHeightBaseline = NO;

  NSArray<DESnappingGuide *> *result =
    [DECanvasGuidesModel staticGuidesForCurrentContainer:testEditor.editor.currentContainer

                                        selectedLayerIds:selectedLayerIds
                                               stateSize:stateSize
                                  focusedLayerIdentifier:focusedLayerIdentifier
                                       rendererInspector:testEditor.rendererInspector
                                               loopIndex:loopIndex
                                       capHeightBaseline:capHeightBaseline];

  NSArray<DESnappingGuide *> *expected = @[
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisHorizontal tolerance:4 coordinateToSnapTo:0],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000
                                          axis:DECanvasGuideAxisHorizontal
                                     tolerance:4
                            coordinateToSnapTo:200],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000
                                          axis:DECanvasGuideAxisHorizontal
                                     tolerance:4
                            coordinateToSnapTo:400],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisVertical tolerance:4 coordinateToSnapTo:0],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisVertical tolerance:4 coordinateToSnapTo:250],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1000 axis:DECanvasGuideAxisVertical tolerance:4 coordinateToSnapTo:500],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1002 axis:DECanvasGuideAxisHorizontal tolerance:2 coordinateToSnapTo:50],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1002
                                          axis:DECanvasGuideAxisHorizontal
                                     tolerance:2
                            coordinateToSnapTo:150],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1002
                                          axis:DECanvasGuideAxisHorizontal
                                     tolerance:2
                            coordinateToSnapTo:250],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1002 axis:DECanvasGuideAxisVertical tolerance:2 coordinateToSnapTo:50],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1002 axis:DECanvasGuideAxisVertical tolerance:2 coordinateToSnapTo:150],
    [[DEEdgeSnappingGuide alloc] initWithLayer:1002 axis:DECanvasGuideAxisVertical tolerance:2 coordinateToSnapTo:250]
  ];
  XCTAssertEqualObjects(expected, result);
}

#pragma mark +[DECanvasGuidesModel alignRectWithGuides:... ]

- (void)test_ResizingARectangleFromTheRightHandle_ItSnapsTheWidth_WhenItsWithinTolerance
{
  CGRect rect = CGRectMake(0, 0, 98, 100);
  CGFloat zoomScale = 1.;

  NSArray<DESnappingGuide *> *staticGuides = @[ [[DEEdgeSnappingGuide alloc] initWithLayer:1000
                                                                                      axis:DECanvasGuideAxisHorizontal
                                                                                 tolerance:4
                                                                        coordinateToSnapTo:100] ];
  DEManipulationConstraints manipulationConstraints = {.canModifyWidth = true, .canModifyHeight = true};

  DECanvasSnapResult *result = [DECanvasGuidesModel alignRectWithGuides:rect
                                                              zoomScale:zoomScale
                                                          rectTransform:nil
                                                          rectNormalize:nil
                                                           guidesToSnap:staticGuides
                                                manipulationConstraints:manipulationConstraints];

  XCTAssertNotNil(result);
  XCTAssert(CGRectEqualToRect(CGRectMake(0, 0, 100, 100), result.alignedRect),
            @"The aligned rect %@ is not what we expected",
            NSStringFromRect(result.alignedRect));
  XCTAssertTrue(result.guidesThatSnapped.count == 1);
  XCTAssertEqualObjects(staticGuides, result.guidesThatSnapped);
  XCTAssertFalse(result.snappedPositionX);
  XCTAssertFalse(result.snappedPositionY);
  XCTAssertFalse(result.snappedSizeWidth); // This is wrong
  XCTAssertFalse(result.snappedSizeHeight);
}

@end
