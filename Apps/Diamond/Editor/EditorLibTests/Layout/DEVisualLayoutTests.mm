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

#import <EditorLib/DELayout.h>
#import <EditorLib/DESnappingGuide.h>
#import <EditorLib/DEVisualLayout.h>

#import "DELayoutTestUtils.h"

@interface DEVisualLayoutTests : XCTestCase
@end

#pragma mark - Factory Helpers

/// Creates a layer with relative positioning, zero anchor, no natural size, and zero margins.
static DEVisualLayoutLayer *DEMakeLayer(NSInteger identifier, DESize size)
{
  return [[DEVisualLayoutLayer alloc] initWithIdentifier:identifier
                                                  origin:DEPositionRelative
                                                  anchor:CGPointZero
                                                    size:size
                                             naturalSize:std::nullopt
                                                 margins:DEMarginsZero];
}

/// Creates a layer with a custom origin, zero anchor, no natural size, and zero margins.
static DEVisualLayoutLayer *DEMakeLayerAt(NSInteger identifier, DEPosition origin, DESize size)
{
  return [[DEVisualLayoutLayer alloc] initWithIdentifier:identifier
                                                  origin:origin
                                                  anchor:CGPointZero
                                                    size:size
                                             naturalSize:std::nullopt
                                                 margins:DEMarginsZero];
}

/// Creates a layer with relative positioning, zero anchor, no natural size, and custom margins.
static DEVisualLayoutLayer *DEMakeLayerWithMargins(NSInteger identifier, DESize size, DEMargins margins)
{
  return [[DEVisualLayoutLayer alloc] initWithIdentifier:identifier
                                                  origin:DEPositionRelative
                                                  anchor:CGPointZero
                                                    size:size
                                             naturalSize:std::nullopt
                                                 margins:margins];
}

/// Creates a layout-enabled container with relative positioning, zero padding, and zero spacing.
static DEVisualLayoutContainer *DEMakeContainer(NSInteger identifier,
                                                DESize size,
                                                DEContainerDirection direction,
                                                DEContainerAlignment alignment,
                                                NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:DEPositionRelative
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:YES
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:DESpacingZero
                                             verticalSpacing:DESpacingZero
                                                    children:children];
}

/// Creates a layout-enabled container with a custom origin, zero padding, and zero spacing.
static DEVisualLayoutContainer *DEMakeContainerAt(NSInteger identifier,
                                                  DEPosition origin,
                                                  DESize size,
                                                  DEContainerDirection direction,
                                                  DEContainerAlignment alignment,
                                                  NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:origin
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:YES
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:DESpacingZero
                                             verticalSpacing:DESpacingZero
                                                    children:children];
}

/// Creates a layout-enabled container with custom spacing.
static DEVisualLayoutContainer *DEMakeContainerWithSpacing(NSInteger identifier,
                                                           DESize size,
                                                           DEContainerDirection direction,
                                                           DEContainerAlignment alignment,
                                                           DESpacing horizontalSpacing,
                                                           DESpacing verticalSpacing,
                                                           NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:DEPositionRelative
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:YES
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:horizontalSpacing
                                             verticalSpacing:verticalSpacing
                                                    children:children];
}

/// Creates a layout-enabled container with custom paddings.
static DEVisualLayoutContainer *DEMakeContainerWithPadding(NSInteger identifier,
                                                           DESize size,
                                                           DEPaddings paddings,
                                                           DEContainerDirection direction,
                                                           DEContainerAlignment alignment,
                                                           NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:DEPositionRelative
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:YES
                                                    paddings:paddings
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:DESpacingZero
                                             verticalSpacing:DESpacingZero
                                                    children:children];
}

/// Creates a layout-disabled container with relative positioning.
static DEVisualLayoutContainer *DEMakeContainerDisabled(NSInteger identifier,
                                                        DESize size,
                                                        DEContainerDirection direction,
                                                        DEContainerAlignment alignment,
                                                        NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:DEPositionRelative
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:NO
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:DESpacingZero
                                             verticalSpacing:DESpacingZero
                                                    children:children];
}

/// Creates a layout-disabled container with a custom origin.
static DEVisualLayoutContainer *DEMakeContainerDisabledAt(NSInteger identifier,
                                                          DEPosition origin,
                                                          DESize size,
                                                          DEContainerDirection direction,
                                                          DEContainerAlignment alignment,
                                                          NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:origin
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:NO
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:DESpacingZero
                                             verticalSpacing:DESpacingZero
                                                    children:children];
}

/// Creates a layout-disabled container with custom spacing.
static DEVisualLayoutContainer *DEMakeContainerDisabledWithSpacing(NSInteger identifier,
                                                                   DESize size,
                                                                   DEContainerDirection direction,
                                                                   DEContainerAlignment alignment,
                                                                   DESpacing horizontalSpacing,
                                                                   DESpacing verticalSpacing,
                                                                   NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:DEPositionRelative
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:NO
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:horizontalSpacing
                                             verticalSpacing:verticalSpacing
                                                    children:children];
}

/// Creates a layout-enabled container at a custom origin with custom spacing.
static DEVisualLayoutContainer *DEMakeContainerAtWithSpacing(NSInteger identifier,
                                                             DEPosition origin,
                                                             DESize size,
                                                             DEContainerDirection direction,
                                                             DEContainerAlignment alignment,
                                                             DESpacing horizontalSpacing,
                                                             DESpacing verticalSpacing,
                                                             NSArray<__kindof DEVisualLayoutLayer *> *children)
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:identifier
                                                      origin:origin
                                                      anchor:CGPointZero
                                                        size:size
                                                     margins:DEMarginsZero
                                               layoutEnabled:YES
                                                    paddings:DEPaddingsZero
                                                   direction:direction
                                                   alignment:alignment
                                           horizontalSpacing:horizontalSpacing
                                             verticalSpacing:verticalSpacing
                                                    children:children];
}

@implementation DEVisualLayoutTests

#pragma mark - +[DEVisualLayout possibleTargetsForLayer:inHierarchy:selectedLayers:]

- (void)test_WithNoSelectedLayers_WhenAddingTheFirstItem_ItPredictsTheLayoutAligment
{
  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);
  DEVisualLayoutLayer *adding = DEMakeLayer(2, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(9, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(1, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertNotNil(current.selectedLayers);
  XCTAssertEqual(0, current.selectedLayers.count);
  XCTAssertTrue([[DELayout calculateLayoutOfHierarchy:root] isEqual:current.inputHierarchy]);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopRight);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomRight);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottom);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomLeft);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(0, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentLeft);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(0, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentCenter);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 45), DESizeMake(10, 10));
}

- (void)test_WithNoSelectedLayers_WhenAddingASecondItem_ItPredictsTheLayoutDirectionAndInsertionPoint
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ first ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(0, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(0, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(10, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(10, 0), DESizeMake(10, 10));
}

- (void)test_WithNoSelectedLayers_WhenAddingAThirdItem_ItPredictsTheInsertionPoint
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *second = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainer(
    1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentBottomRight, @[ first, second ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(4, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(3, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentBottomRight);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 4, DEPositionMake(70, 90), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(80, 90), DESizeMake(10, 10));
  DEVisualLayoutLayer *child3 = [hierarchy.children objectAtIndex:2];
  DEAssertLayerProps(child3, 3, DEPositionMake(90, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentBottomRight);
  XCTAssertEqual(3, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(70, 90), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 4, DEPositionMake(80, 90), DESizeMake(10, 10));
  child3 = [hierarchy.children objectAtIndex:2];
  DEAssertLayerProps(child3, 3, DEPositionMake(90, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentBottomRight);
  XCTAssertEqual(3, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(70, 90), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 3, DEPositionMake(80, 90), DESizeMake(10, 10));
  child3 = [hierarchy.children objectAtIndex:2];
  XCTAssertEqual(child3, current.subject);
  DEAssertLayerProps(child3, 4, DEPositionMake(90, 90), DESizeMake(10, 10));
}

- (void)
  test_WithOneSelectedContainer_WhenAddingTheFirstItem_ItConsiderdTheSelectedContainerAndItsParentAsPotentialParents
{
  DEVisualLayoutLayer *first =
    DEMakeContainer(2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ first ]];

  XCTAssertEqual(13, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  DEVisualLayoutContainer *inner = hierarchy.children[0];
  XCTAssertEqual(2, inner.identifier);
  XCTAssertEqual(inner, current.parent);
  DEAssertEqualSize(DESizeMake(50, 50), inner.size);
  XCTAssertEqual(DEContainerDirectionVertical, inner.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, inner.alignment);
  DEAssertEqualSpacing(DESpacingZero, inner.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, inner.verticalSpacing);
  XCTAssertEqual(1, inner.children.count);
  DEVisualLayoutLayer *child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionZero, DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(20, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopRight);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(40, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(40, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentBottomRight);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(40, 40), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentBottom);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(20, 40), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentBottomLeft);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(0, 40), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentLeft);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(0, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentCenter);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(20, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:9];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(90, 20), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 30), DESizeMake(50, 50));

  current = [result objectAtIndex:10];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(50, 20), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 70), DESizeMake(10, 10));

  current = [result objectAtIndex:11];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(40, 45), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 25), DESizeMake(50, 50));

  current = [result objectAtIndex:12];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(40, 25), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 45), DESizeMake(10, 10));
}

- (void)test_WithOneSelectedLayer_WhenAddingTheFirstItem_ItOnlyConsiderdTheParentOfTheSelectedLayerAsAPotentialParent
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(50, 50));

  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ first ]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(90, 20), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 30), DESizeMake(50, 50));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(50, 20), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 70), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(40, 45), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 25), DESizeMake(50, 50));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(40, 25), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 45), DESizeMake(10, 10));
}

- (void)test_WithTheRootAsTheSelectedLayer_WhenAddingTheFirstItem_ItOnlyConsidersTheRootAsPotentialParent
{
  DEVisualLayoutLayer *first =
    DEMakeContainer(2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ root ]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:1] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(90, 20), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 30), DESizeMake(50, 50));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:1] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(50, 20), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 70), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:1] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(40, 45), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 25), DESizeMake(50, 50));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:1] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(40, 25), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 45), DESizeMake(10, 10));
}

- (void)test_WhenTheRootHorizontalSpacing_WhenAddingTheFirstItem_ItPredictsTheLayoutAligmentAndPreservesTheSpacing
{
  DEVisualLayoutContainer *root = DEMakeContainerWithSpacing(1,
                                                             DESizeMake(100, 100),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentTopLeft,
                                                             DESpacingMake(10),
                                                             DESpacingZero,
                                                             @[]);
  DEVisualLayoutLayer *adding = DEMakeLayer(2, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(9, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTopLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTop,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(45, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTopRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(90, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(90, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentBottomRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(90, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentBottom,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(45, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentBottomLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(0, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(0, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertTrue([@[] isEqual:current.selectedLayers]);
  XCTAssertTrue([[DELayout calculateLayoutOfHierarchy:root] isEqual:current.inputHierarchy]);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentCenter,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 2, DEPositionMake(45, 45), DESizeMake(10, 10));
}

- (void)
  test_WhenTheRootHorizontalSpacingAndTopLeftAlignment_WhenAddingASecondItem_ItPredictsTheLayoutDirectionAndInsertionPointAndAccountsForHorizontalSpacing
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerWithSpacing(1,
                                                             DESizeMake(100, 100),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentTopLeft,
                                                             DESpacingMake(10),
                                                             DESpacingZero,
                                                             @[ first ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTopLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(0, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTopLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(0, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentTopLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(20, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentTopLeft,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(20, 0), DESizeMake(10, 10));
}

- (void)
  test_WhenTheRootHorizontalSpacingAndTopAlignment_WhenAddingASecondItem_ItPredictsTheLayoutDirectionAndInsertionPointAndAccountsForHorizontalSpacing
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerWithSpacing(
    1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, DESpacingMake(10), DESpacingZero, @[
      first
    ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTop,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(45, 0), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(45, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTop,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(45, 0), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(45, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentTop,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(35, 0), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(55, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentTop,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(35, 0), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(55, 0), DESizeMake(10, 10));
}

- (void)
  test_WhenTheRootHorizontalSpacingAndTopRightAlignment_WhenAddingASecondItem_ItPredictsTheLayoutDirectionAndInsertionPointAndAccountsForHorizontalSpacing
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerWithSpacing(1,
                                                             DESizeMake(100, 100),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentTopRight,
                                                             DESpacingMake(10),
                                                             DESpacingZero,
                                                             @[ first ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTopRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(90, 0), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(90, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentTopRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(90, 0), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentTopRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(70, 0), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(90, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentTopRight,
                                    DESpacingMake(10),
                                    DESpacingZero);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(70, 0), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 0), DESizeMake(10, 10));
}

- (void)
  test_WhenTheRootHasVerticalAndHorizontalSpacingAndCenterAlignment_WhenAddingASecondItem_ItPredictsTheLayoutDirectionAndInsertionPointAndAccountsForHorizontalAndVerticalSpacing
{
  DEVisualLayoutLayer *first = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerWithSpacing(1,
                                                             DESizeMake(100, 100),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentCenter,
                                                             DESpacingMake(10),
                                                             DESpacingMake(10),
                                                             @[ first ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentCenter,
                                    DESpacingMake(10),
                                    DESpacingMake(10));
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(45, 35), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(45, 55), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionVertical,
                                    DEContainerAlignmentCenter,
                                    DESpacingMake(10),
                                    DESpacingMake(10));
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(45, 35), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(45, 55), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentCenter,
                                    DESpacingMake(10),
                                    DESpacingMake(10));
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(35, 45), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(55, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerPropsWithSpacing(hierarchy,
                                    1,
                                    DESizeMake(100, 100),
                                    DEContainerDirectionHorizontal,
                                    DEContainerAlignmentCenter,
                                    DESpacingMake(10),
                                    DESpacingMake(10));
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(35, 45), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(55, 45), DESizeMake(10, 10));
}

- (void)test_WhenTheRootHasLayoutDisabled_WhenAddingTheFirstItem_ItDoesntReturnAnyPossibleCases
{
  DEVisualLayoutContainer *root = DEMakeContainerDisabledWithSpacing(1,
                                                                     DESizeMake(100, 100),
                                                                     DEContainerDirectionVertical,
                                                                     DEContainerAlignmentCenter,
                                                                     DESpacingMake(10),
                                                                     DESpacingMake(10),
                                                                     @[]);

  DEVisualLayoutLayer *adding = DEMakeLayer(2, DESizeMake(10, 10));
  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(0, result.count);
}

- (void)
  test_WithOneSelectedContainer_AndTheRootHasLayoutDisabled_WhenAddingTheFirstItem_ItOnlyConsidersTheSelectedContainerAsPotentialParent
{
  DEVisualLayoutContainer *first =
    DEMakeContainer(2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  DEVisualLayoutContainer *root = DEMakeContainerDisabled(
    1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ first ]];

  XCTAssertEqual(9, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  DEVisualLayoutContainer *inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(1, inner.children.count);
  DEVisualLayoutLayer *child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionZero, DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(20, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopRight);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(40, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(40, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentBottomRight);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(40, 40), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentBottom);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(20, 40), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentBottomLeft);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(0, 40), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentLeft);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(0, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  DEAssertContainerDisabledProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);

  inner = hierarchy.children[0];
  XCTAssertEqual(inner, current.parent);
  DEAssertContainerProps(inner, 2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentCenter);
  XCTAssertEqual(1, inner.children.count);
  child = inner.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionMake(20, 20), DESizeMake(10, 10));
}

- (void)
  test_WithOneSelectedContainerWithLayoutDisabled_AndTheRootHasLayoutEnabled_WhenAddingTheFirstItem_ItOnlyConsidersTheParentOfTheSelectedContainerAsPotentialParent
{
  DEVisualLayoutLayer *first =
    DEMakeContainerDisabled(2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ first ]];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(90, 20), DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 30), DESizeMake(50, 50));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(50, 20), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 70), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertEqual(child1, current.subject);
  DEAssertLayerProps(child1, 3, DEPositionMake(40, 45), DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 2, DEPositionMake(50, 25), DESizeMake(50, 50));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionMake(40, 25), DESizeMake(50, 50));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(child2, current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(90, 45), DESizeMake(10, 10));
}

- (void)
  test_WithOneSelectedContainerWithLayoutDisabled_AndTheRootHasAlsoLayoutDisabled_WhenAddingTheFirstItem_ItReturnsNoCasesAsTheyAreNoPotentialParents
{
  DEVisualLayoutLayer *first =
    DEMakeContainerDisabled(2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  DEVisualLayoutContainer *root = DEMakeContainerDisabled(
    1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ first ]];

  XCTAssertEqual(0, result.count);
}

- (void)
  test_WithOneContainerWithLayoutDisabled_AndTheRootHasAlsoLayoutDisabled_WhenAddingTheFirstItem_WithTheRootSelected_ItReturnsNoCasesAsThereAreNoPotentialParents
{
  DEVisualLayoutLayer *first =
    DEMakeContainerDisabled(2, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  DEVisualLayoutContainer *root = DEMakeContainerDisabled(
    1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight, @[ first ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[ root ]];

  XCTAssertEqual(0, result.count);
}

- (void)
  test_WithNoSelectedLayers_AndOneExistingAbsoluteChildren_WhenAddingTheFirstRelativeItem_ItPredictsTheLayoutAligmentAsIfThisWasTheFirstItem
{
  DEVisualLayoutLayer *existing = DEMakeLayerAt(2, DEPositionMake(27, 27), DESizeMake(10, 10));
  DEVisualLayoutContainer *root =
    DEMakeContainer(1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ existing ]);
  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(9, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(child, current.subject);
  DEAssertLayerProps(child, 3, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(45, 0), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(90, 0), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(90, 45), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(90, 90), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottom);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(45, 90), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(0, 90), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(0, 45), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertEqualObjects(@[], current.selectedLayers);
  XCTAssertEqualObjects([DELayout calculateLayoutOfHierarchy:root], current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentCenter);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionMake(45, 45), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(27, 27), DESizeMake(10, 10));
}

- (void)test_WhenAddingALayer_AndSomeSiblingGetsItsHeightTransitivelyFromADescendantWithAuto_TheCasesStillMakeSense
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *deep = DEMakeLayer(7, DESizeMake(20, 20));
  DEVisualLayoutContainer *siblingChildWithAuto = DEMakeContainer(
    6, DESizeMake(100, DESizeDimensionTypeAuto), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ deep ]);
  DEVisualLayoutContainer *siblingWithAuto = DEMakeContainer(5,
                                                             DESizeMake(100, DESizeDimensionTypeAuto),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentTopLeft,
                                                             @[ siblingChildWithAuto ]);
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, siblingWithAuto ]);

  DEVisualLayoutLayer *adding = DEMakeLayer(3, DESizeMake(10, 10));

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForLayer:adding
                                                                          inHierarchy:root
                                                                       selectedLayers:@[]];

  XCTAssertEqual(3, result.count);

  DEVisualLayoutScenario *current = result[0];
  XCTAssertEqual(0, current.insertionPoint);
  XCTAssertEqualObjects(@[], current.selectedLayers);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(0, 10), DESizeMake(10, 10));
  child = hierarchy.children[2];
  DEAssertLayerProps(child, 5, DEPositionMake(0, 20), DESizeMake(100, 20));

  current = result[1];
  XCTAssertEqual(1, current.insertionPoint);
  XCTAssertEqualObjects(@[], current.selectedLayers);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(0, 10), DESizeMake(10, 10));
  child = hierarchy.children[2];
  DEAssertLayerProps(child, 5, DEPositionMake(0, 20), DESizeMake(100, 20));

  current = result[2];
  XCTAssertEqual(2, current.insertionPoint);
  XCTAssertEqualObjects(@[], current.selectedLayers);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 5, DEPositionMake(0, 10), DESizeMake(100, 20));
  child = hierarchy.children[2];
  DEAssertLayerProps(child, 3, DEPositionMake(0, 30), DESizeMake(10, 10));
}

#pragma mark - +[DEVisualLayout selectScenario:basedOnPointerPosition:]

- (void)test_WhenTheListOfPossibleScenariosIsEmpty_ItReturnsNil
{
  XCTAssertNil([DEVisualLayout selectScenario:@[] basedOnPointerPosition:DEPositionMake(10, 10)]);
}

- (void)test_WithOnePossibleScenario_WhenThePointerHoversTheRootOfThatScenario_ItReturnsTheOnlyScenario
{
  DEVisualLayoutLayer *first = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAtWithSpacing(1,
                                                               DEPositionZero,
                                                               DESizeMake(100, 100),
                                                               DEContainerDirectionVertical,
                                                               DEContainerAlignmentCenter,
                                                               DESpacingMake(10),
                                                               DESpacingMake(10),
                                                               @[ first ]);

  DEVisualLayoutScenario *scenario = [[DEVisualLayoutScenario alloc] initWithInputHierarchy:root
                                                                                  hierarchy:root
                                                                             selectedLayers:@[]
                                                                                     parent:root
                                                                                    subject:first
                                                                                  direction:DEContainerDirectionVertical
                                                                                  alignment:DEContainerAlignmentCenter
                                                                             insertionPoint:0];
  XCTAssertEqual(scenario, [DEVisualLayout selectScenario:@[ scenario ] basedOnPointerPosition:DEPositionMake(20, 20)]);
}

- (void)
  test_WithTwoPossibleScenario_WhenThePointerHoversTheRootOfBothScenarios_ItReturnsTheScenarioWithTheSubjectClosestToThePointer
{
  DEVisualLayoutLayer *first1 = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *root1 = DEMakeContainerAtWithSpacing(1,
                                                                DEPositionZero,
                                                                DESizeMake(100, 100),
                                                                DEContainerDirectionVertical,
                                                                DEContainerAlignmentTopLeft,
                                                                DESpacingMake(10),
                                                                DESpacingMake(10),
                                                                @[ first1 ]);

  DEVisualLayoutLayer *first2 = DEMakeLayerAt(2, DEPositionMake(45, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *root2 = DEMakeContainerAtWithSpacing(1,
                                                                DEPositionZero,
                                                                DESizeMake(100, 100),
                                                                DEContainerDirectionVertical,
                                                                DEContainerAlignmentTop,
                                                                DESpacingMake(10),
                                                                DESpacingMake(10),
                                                                @[ first2 ]);

  DEVisualLayoutScenario *scenario1 =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:root1
                                                 hierarchy:root1
                                            selectedLayers:@[]
                                                    parent:root1
                                                   subject:first1
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentCenter
                                            insertionPoint:0];
  DEVisualLayoutScenario *scenario2 =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:root2
                                                 hierarchy:root2
                                            selectedLayers:@[]
                                                    parent:root2
                                                   subject:first2
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentCenter
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenario1, scenario2 ]
                                           basedOnPointerPosition:DEPositionMake(40, 5)];

  XCTAssertEqual(scenario2, result);
}

- (void)
  test_WithThreePossibleScenariosWithDifferentRoots_AndTheMouseHoversTheSelectedLayer_ItReturnsTheClosestCaseInsideTheSelectedLayer_EvenIfThereIsACloserCaseInTheParent
{
  /*
   This represents three scenarios collapsed in one image.
   Initially, only the outer and inner groups exist. We are trying to add a layer and three scenarios are available:
   - Scenario A: layer added to the top of inner group, which is the selected layer
   - Scenario B: layer added to the center of the inner group, which the selected layer
   - Scenario C: layer added to the outer group, which is not selected.

   We should select scenario B, because, even tho scenario C is closer, scenario B adds the layer inside the parent that the mouse is hovering.
   +------------------------------------+
   | +-----+---+-----+                  |
   | |     | A |     |   +-----------+  |
   | |     +---+     |<--| Selected  |  |
   | |               |   +-----------+  |
   | |               |                  |
   | |     +---+     |                  |
   | |     | B |     |   + - - - - - -  |
   | |     +---+     |                | |
   | |               |   | ^  = mouse   |
   | |               |                | |
   | |          ^    |   + - - - - - -  |
   | +-----+---+-----+                  |
   |       | C |                        |
   |       +---+                        |
   +------------------------------------+
   */
  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(3, DEPositionMake(20, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerA = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentTop,
                                                      @[ subjectA ]);
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerA ]);
  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootA
                                                 hierarchy:rootA
                                            selectedLayers:@[ innerA ]
                                                    parent:innerA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(3, DEPositionMake(20, 20), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerB = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentCenter,
                                                      @[ subjectB ]);
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerB ]);
  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootB
                                                 hierarchy:rootB
                                            selectedLayers:@[ innerB ]
                                                    parent:innerB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentCenter
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectC = DEMakeLayerAt(3, DEPositionMake(45, 75), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerC = DEMakeContainerAt(
    2, DEPositionMake(25, 25), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop, @[]);
  DEVisualLayoutContainer *rootC = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTop,
                                                     @[ innerC, subjectC ]);

  DEVisualLayoutScenario *scenarioC =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootC
                                                 hierarchy:rootC
                                            selectedLayers:@[ innerC ]
                                                    parent:rootC
                                                   subject:subjectC
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioA, scenarioB, scenarioC ]
                                           basedOnPointerPosition:DEPositionMake(45, 74)];

  XCTAssertEqual(scenarioB, result);
}

- (void)
  test_WithThreePossibleScenariosWithDifferentRoots_AndTheMouseDoesNotHoverTheSelectedLayer_ItReturnsTheClosesCaseOutsideTheSelectedLayer_EvenIfThereIsACloserCaseInsideTheSelectedLayer
{
  /*
   This represents three scenarios collapsed in one image.
   Initially, only the outer and inner groups exist. We are trying to add a layer and three scenarios are available:
   - Scenario A: layer added to the top of inner group, which is the selected layer
   - Scenario B: layer added to the center of the inner group, which the selected layer
   - Scenario C: layer added to the outer group, which is not selected.

   We should select scenario C, because, even tho scenario B is closer, scenario C adds the layer inside the parent that the mouse is hovering.
   +------------------------------------+
   | +-----+---+-----+                  |
   | |     | A |     |   +-----------+  |
   | |     +---+     |<--| Selected  |  |
   | |               |   +-----------+  |
   | |               |                  |
   | |     +---+     | ^                |
   | |     | B |     |   + - - - - - -  |
   | |     +---+     |                | |
   | |               |   | ^  = mouse   |
   | |               |                | |
   | |               |   + - - - - - -  |
   | +-----+---+-----+                  |
   |       | C |                        |
   |       +---+                        |
   +------------------------------------+
   */
  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(3, DEPositionMake(20, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerA = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentTop,
                                                      @[ subjectA ]);
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerA ]);
  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootA
                                                 hierarchy:rootA
                                            selectedLayers:@[ innerA ]
                                                    parent:innerA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(3, DEPositionMake(20, 20), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerB = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentCenter,
                                                      @[ subjectB ]);
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerB ]);
  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootB
                                                 hierarchy:rootB
                                            selectedLayers:@[ innerB ]
                                                    parent:innerB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentCenter
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectC = DEMakeLayerAt(3, DEPositionMake(45, 75), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerC = DEMakeContainerAt(
    2, DEPositionMake(25, 25), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop, @[]);
  DEVisualLayoutContainer *rootC = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTop,
                                                     @[ innerC, subjectC ]);

  DEVisualLayoutScenario *scenarioC =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootC
                                                 hierarchy:rootC
                                            selectedLayers:@[ innerC ]
                                                    parent:rootC
                                                   subject:subjectC
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioA, scenarioB, scenarioC ]
                                           basedOnPointerPosition:DEPositionMake(76, 45)];

  XCTAssertEqual(scenarioC, result);
}

- (void)
  test_WithThreePossibleScenariosWithDifferentRoots_AndTheMouseDoesNotHoverAnyLayer_ItReturnsTheClosesCaseOutsideTheSelectedLayer_EvenIfThereIsACloserCaseInsideTheSelectedLayer
{
  /*
   This represents three scenarios collapsed in one image.
   Initially, only the outer and inner groups exist. We are trying to add a layer and three scenarios are available:
   - Scenario A: layer added to the top of inner group, which is the selected layer
   - Scenario B: layer added to the center of the inner group, which the selected layer
   - Scenario C: layer added to the outer group, which is not selected.

   We should select scenario C, because, even tho scenario B is closer, scenario C adds the layer inside the parent that the mouse is hovering.
   +------------------------------------+
   | +-----+---+-----+                  |
   | |     | A |     |   +-----------+  |
   | |     +---+     |<--| Selected  |  |
   | |               |   +-----------+  |
   | |               |                  |
   ^ | |     +---+     |                  |
   | |     | B |     |   + - - - - - -  |
   | |     +---+     |                | |
   | |               |   | ^  = mouse   |
   | |               |                | |
   | |               |   + - - - - - -  |
   | +-----+---+-----+                  |
   |       | C |                        |
   |       +---+                        |
   +------------------------------------+
   */
  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(3, DEPositionMake(20, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerA = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentTop,
                                                      @[ subjectA ]);
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerA ]);
  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootA
                                                 hierarchy:rootA
                                            selectedLayers:@[ innerA ]
                                                    parent:innerA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(3, DEPositionMake(20, 20), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerB = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentCenter,
                                                      @[ subjectB ]);
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerB ]);
  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootB
                                                 hierarchy:rootB
                                            selectedLayers:@[ innerB ]
                                                    parent:innerB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentCenter
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectC = DEMakeLayerAt(3, DEPositionMake(45, 75), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerC = DEMakeContainerAt(
    2, DEPositionMake(25, 25), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop, @[]);
  DEVisualLayoutContainer *rootC = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTop,
                                                     @[ innerC, subjectC ]);

  DEVisualLayoutScenario *scenarioC =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootC
                                                 hierarchy:rootC
                                            selectedLayers:@[ innerC ]
                                                    parent:rootC
                                                   subject:subjectC
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioA, scenarioB, scenarioC ]
                                           basedOnPointerPosition:DEPositionMake(-1, 50)];

  XCTAssertEqual(scenarioC, result);
}

- (void)
  test_WithTwoPossibleScenariosWithDifferentRoots_WhenTheSelectedLayerShiftsInOneScenario_ItReturnsTheCaseInsideTheSelectedLayer_EvenIfTheMouseIsNotHoveringTheSelectedLayerInTheShiftedScenario
{
  /*
   This represents the initial hirarchy or baseline and two separate scenarios.
   Initially, the mouse is hovering the selected layer. Given two cases:
   - Scenario A: Add the layer in the outer parent, shifting the selected layer down. This makes it so that the mouse is not hovering the selected layer in this scenario
   - Scenario B: Add the layer in the inner parent, which is selected. In this case the selected layer does not shift, so the mouse does hover the selected layer.

   We should select scenario B, because, even tho scenario A may be closer, the mouse hovers the selected layer in the baseline case, which is what dictates whether the scenario
   gets added to the selected layer or not.

   +----------+   +----------+    +----------+
   | Baseline |   |Scenario A|    |Scenario B|
   +----------+   +----------+    +----------+

   +-------------+ +-------------+ +-------------+
   |             | |             | |             |
   |             | |             | |             |
   |             | |             | |             |
   |             | |    +---+    | |             |
   | +---------+ | |    | A |    | | +--+---+--+ |    + - - - - - -
   | |     ^   | | | +--+---+--+ | | |  | B |  | |                 |
   | |         | | | |         | | | |  +---+  | |    | ^  = mouse
   | |         | | | |         | | | |         | |                 |
   | |         | | | |         | | | |         | |    + - - - - - -
   | |         | | | |         | | | |         | |
   | +---------+ | | |         | | | +---------+ |
   |      ^      | | +---------+ | |      ^      |
   |      |      | |      ^      | |      |      |
   |      |      | |      |      | |      |      |
   +------+------+ +------+------+ +------+------+
   |               |               |
   |               |               |
   |         +-----------+         |
   +---------| Selected  |---------+
   +-----------+
   */

  DEVisualLayoutContainer *innerBaseline = DEMakeContainerAt(
    2, DEPositionMake(25, 25), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop, @[]);
  DEVisualLayoutContainer *rootBaseline = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerBaseline ]);

  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(3, DEPositionMake(45, 20), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerA = DEMakeContainerAt(
    2, DEPositionMake(25, 30), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTop, @[]);
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentCenter,
                                                     @[ subjectA, innerA ]);

  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootA
                                            selectedLayers:@[ innerA ]
                                                    parent:rootA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(3, DEPositionMake(20, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *innerB = DEMakeContainerAt(2,
                                                      DEPositionMake(25, 25),
                                                      DESizeMake(50, 50),
                                                      DEContainerDirectionVertical,
                                                      DEContainerAlignmentTop,
                                                      @[ subjectB ]);
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop, @[ innerB ]);
  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:innerBaseline
                                                 hierarchy:rootB
                                            selectedLayers:@[ innerB ]
                                                    parent:innerB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioA, scenarioB ]
                                           basedOnPointerPosition:DEPositionMake(50, 26)];

  XCTAssertEqual(scenarioB, result);
}

- (void)
  test_WithOnePossibleScenario_WhenTheMouseIsHoveringTheSelectedLayer_AndThatLayerIsARedtangle_ItReturnsTheClosestSiblingToTheSelectedLayer
{
  /*
   This represents two possible scenarios. The initial hierarchy is just a group that contains a single rectangle. The difference in this
   case is that the existing rectangle cannot hold children in it so we will only have scenarios that add siblings to the selected rectangle.
   This means that we should not ignore sibling cases as we do if the selected layer was a group.
   In this test we should select scenario A since it is closer to the mouse.
   +------------------------------------+
   | +---+-----------+   +-----------+  |
   | |   |<----------+---| Selected  |  |
   | +---+           |   +-----------+  |
   | | A |           |                  |
   | +---+           |                  |
   | | B |           |                  |
   | +---+           |   + - - - - - -  |
   | |               |                | |
   | |               |   | ^  = mouse   |
   | |               |                | |
   | |               |   + - - - - - -  |
   | +---------------+                  |
   |                                    |
   |                                    |
   +------------------------------------+
   */

  DEVisualLayoutLayer *existingBaseline = DEMakeLayerAt(3, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootBaseline = DEMakeContainerAt(1,
                                                            DEPositionZero,
                                                            DESizeMake(100, 100),
                                                            DEContainerDirectionVertical,
                                                            DEContainerAlignmentTopLeft,
                                                            @[ existingBaseline ]);

  DEVisualLayoutLayer *existingA = DEMakeLayerAt(3, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(3, DEPositionMake(0, 10), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ existingA, subjectA ]);
  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootA
                                            selectedLayers:@[ existingA ]
                                                    parent:rootA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutLayer *existingB = DEMakeLayerAt(3, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(3, DEPositionMake(0, 20), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ existingB, subjectB ]);

  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootB
                                            selectedLayers:@[ existingB ]
                                                    parent:rootB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioA, scenarioB ]
                                           basedOnPointerPosition:DEPositionMake(5, 5)];

  XCTAssertEqual(scenarioA, result);
}

- (void)
  test_WithTwoPossibleScenario_WithTheSubjectBeingPositionedInTheSameSpot_AndTheMouseAboveIt_ItSelectsTheCaseWithVerticalAlignment
{
  /*
   The original case has a single rectangle, selected. The mouse is right about this existing rectangle.
   There are two possible scenarios. In both scenarios, the added layer has the same position, so the distance between the mouse and
   each added layer (A and B) is the same. We have to disambiguate based on the position of the mouse relative to the center.

   In this case, the selected case should be B, since it sets the direction of the container to vertical
   +----------+       +----------+          +----------+
   | Baseline |       |Scenario A|          |Scenario B|
   +----------+       +----------+          +----------+
   ^                   ^                ^
   +-----+-------+     +---+-----+---+       +---+---------+
   |     |       |     | A |     |   |       | B |         |
   |     |       |     +---+     |   |       +---+-+       |
   +-----+       |     |   +-----+   |       |     |       |
   |  ^          |     |      ^      |       |     |       |
   |  |          |     |      |      |       +-----+       |    + - - - - - -
   |  |          |     |      |      |       |  ^          |                 |
   |  |          |     |      |      |       |  |          |    | ^  = mouse
   |  |          |     |      |      |       |  |          |                 |
   |  |          |     |      |      |       |  |          |    + - - - - - -
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   +--+----------+     +------+------+       +--+----------+
   |                       |                 |
   |                       |                 |
   |                 +-----------+           |
   +-----------------| Selected  |-----------+
   +-----------+
   */

  DEVisualLayoutLayer *existingBaseline = DEMakeLayerAt(3, DEPositionMake(0, 0), DESizeMake(20, 20));
  DEVisualLayoutContainer *rootBaseline = DEMakeContainerAt(1,
                                                            DEPositionZero,
                                                            DESizeMake(100, 100),
                                                            DEContainerDirectionVertical,
                                                            DEContainerAlignmentTopLeft,
                                                            @[ existingBaseline ]);

  DEVisualLayoutLayer *existingA = DEMakeLayerAt(3, DEPositionMake(0, 10), DESizeMake(20, 20));
  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionHorizontal,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ subjectA, existingA ]);
  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootA
                                            selectedLayers:@[ existingA ]
                                                    parent:rootA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionHorizontal
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutLayer *existingB = DEMakeLayerAt(3, DEPositionMake(10, 0), DESizeMake(20, 20));
  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ subjectB, existingB ]);

  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootB
                                            selectedLayers:@[ existingB ]
                                                    parent:rootB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioA, scenarioB ]
                                           basedOnPointerPosition:DEPositionMake(5, -5)];

  XCTAssertEqual(scenarioB, result);
}

- (void)
  test_WithTwoPossibleScenario_WithTheSubjectBeingPositionedInTheSameSpot_AndTheMouseLeftOfIt_ItSelectsTheCaseWithHorizontalAlignment
{
  /*
   The original case has a single rectangle, selected. The mouse is right about this existing rectangle.
   There are two possible scenarios. In both scenarios, the added layer has the same position, so the distance between the mouse and
   each added layer (A and B) is the same. We have to disambiguate based on the position of the mouse relative to the center.

   In this case, the selected case should be A, since it sets the direction of the container to horizontal
   +----------+       +----------+          +----------+
   | Baseline |       |Scenario A|          |Scenario B|
   +----------+       +----------+          +----------+

   +-----+-------+     +---+-----+---+       +---+---------+
   ^ |     |       |   ^ | A |     |   |     ^ | B |         |
   |     |       |     +---+     |   |       +---+-+       |
   +-----+       |     |   +-----+   |       |     |       |
   |  ^          |     |      ^      |       |     |       |
   |  |          |     |      |      |       +-----+       |    + - - - - - -
   |  |          |     |      |      |       |  ^          |                 |
   |  |          |     |      |      |       |  |          |    | ^  = mouse
   |  |          |     |      |      |       |  |          |                 |
   |  |          |     |      |      |       |  |          |    + - - - - - -
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   |  |          |     |      |      |       |  |          |
   +--+----------+     +------+------+       +--+----------+
   |                       |                 |
   |                       |                 |
   |                 +-----------+           |
   +-----------------| Selected  |-----------+
   +-----------+
   */

  DEVisualLayoutLayer *existingBaseline = DEMakeLayerAt(3, DEPositionMake(0, 0), DESizeMake(20, 20));
  DEVisualLayoutContainer *rootBaseline = DEMakeContainerAt(1,
                                                            DEPositionZero,
                                                            DESizeMake(100, 100),
                                                            DEContainerDirectionVertical,
                                                            DEContainerAlignmentTopLeft,
                                                            @[ existingBaseline ]);

  DEVisualLayoutLayer *existingA = DEMakeLayerAt(3, DEPositionMake(0, 10), DESizeMake(20, 20));
  DEVisualLayoutLayer *subjectA = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionHorizontal,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ subjectA, existingA ]);
  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootA
                                            selectedLayers:@[ existingA ]
                                                    parent:rootA
                                                   subject:subjectA
                                                 direction:DEContainerDirectionHorizontal
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutLayer *existingB = DEMakeLayerAt(3, DEPositionMake(10, 0), DESizeMake(20, 20));
  DEVisualLayoutLayer *subjectB = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ subjectB, existingB ]);

  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootBaseline
                                                 hierarchy:rootB
                                            selectedLayers:@[ existingB ]
                                                    parent:rootB
                                                   subject:subjectB
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenario:@[ scenarioB, scenarioA ]
                                           basedOnPointerPosition:DEPositionMake(-5, 5)];

  XCTAssertEqual(scenarioA, result);
}

#pragma mark - +[DEVisualLayout possibleTargetsForReorderingLayers:inHierarchy:]

- (void)test_WhenAttemptingToReorderAnEmptyRoot_ItReturnsNoScenarios
{
  DEVisualLayoutContainer *root = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[]);

  XCTAssertEqualObjects(@[], [DEVisualLayout possibleTargetsForReorderingLayers:@[ root ] inHierarchy:root]);
}

- (void)test_WithARootWithLayoutDisabled_ItReturnsNoScenarios
{
  DEVisualLayoutLayer *existing = DEMakeLayerAt(3, DEPositionMake(10, 0), DESizeMake(20, 20));
  DEVisualLayoutContainer *root = DEMakeContainerDisabledAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ existing ]);

  XCTAssertEqualObjects(@[], [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing ] inHierarchy:root]);
}

- (void)test_WhenAttemptingToReorderNoLayers_ItReturnsNoScenarios
{
  DEVisualLayoutLayer *existing = DEMakeLayerAt(3, DEPositionMake(10, 0), DESizeMake(20, 20));
  DEVisualLayoutContainer *root = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ existing ]);

  XCTAssertEqualObjects(@[], [DEVisualLayout possibleTargetsForReorderingLayers:@[] inHierarchy:root]);
}

- (void)test_WhenAttemptingToReorderALayerThatIsNotPartOfTheHierarchy_ItReturnsNoScenarios
{
  DEVisualLayoutLayer *existing = DEMakeLayerAt(3, DEPositionMake(10, 0), DESizeMake(20, 20));
  DEVisualLayoutContainer *root = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ existing ]);

  DEVisualLayoutLayer *different = DEMakeLayerAt(55, DEPositionMake(10, 0), DESizeMake(20, 20));

  XCTAssertEqualObjects(@[], [DEVisualLayout possibleTargetsForReorderingLayers:@[ different ] inHierarchy:root]);
}

- (void)test_WhenAttemptingToReorderALayerThatIsPartOfTheHierarchyButNotADirectChildOfTheRoot_ItReturnsNoScenarios
{
  DEVisualLayoutLayer *existing = DEMakeLayerAt(3, DEPositionMake(10, 0), DESizeMake(20, 20));
  DEVisualLayoutContainer *inner = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ existing ]);

  DEVisualLayoutContainer *root = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ inner ]);

  XCTAssertEqualObjects(@[], [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing ] inHierarchy:root]);
}

- (void)test_WhenReorderingAnOnlyChild_ItReturnsScenariosForChangingTheAlignmentOfTheParent
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(
    1, DEPositionZero, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ existing ]);

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing ]
                                                                                     inHierarchy:root];

  XCTAssertEqual(9, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(1, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopRight);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomRight);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottom);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomLeft);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(0, 90), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentLeft);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(0, 45), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentCenter);
  XCTAssertEqual(1, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 45), DESizeMake(10, 10));
}

- (void)test_WhenReorderingOneOfTwoChildren_ItReturnsScenariosForChangingTheDirectionOfTheParent
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1 ]);

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing ]
                                                                                     inHierarchy:root];

  XCTAssertEqual(4, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertEqual(3, child2.identifier);
  XCTAssertNil(current.subject);
  DEAssertEqualPositions(DEPositionMake(0, 10), child2.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child1.size);

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child2, 2, DEPositionMake(0, 10), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 3, DEPositionMake(10, 0), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionHorizontal, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child2, 2, DEPositionMake(10, 0), DESizeMake(10, 10));
}

- (void)test_WhenReorderingOneOfThreeChildren_ItReturnsScenariosForChangingTheInsertionPoint
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing2 = DEMakeLayer(4, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1, existing2 ]);

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing ]
                                                                                     inHierarchy:root];

  XCTAssertEqual(3, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 2, DEPositionZero, DESizeMake(10, 10));
  DEVisualLayoutLayer *child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child2, 3, DEPositionMake(0, 10), DESizeMake(10, 10));
  DEVisualLayoutLayer *child3 = [hierarchy.children objectAtIndex:2];
  DEAssertLayerProps(child3, 4, DEPositionMake(0, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child2, 2, DEPositionMake(0, 10), DESizeMake(10, 10));
  child3 = [hierarchy.children objectAtIndex:2];
  DEAssertLayerProps(child3, 4, DEPositionMake(0, 20), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  child1 = hierarchy.children.firstObject;
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child1, 3, DEPositionZero, DESizeMake(10, 10));
  child2 = [hierarchy.children objectAtIndex:1];
  DEAssertLayerProps(child2, 4, DEPositionMake(0, 10), DESizeMake(10, 10));
  child3 = [hierarchy.children objectAtIndex:2];
  DEAssertLayerProps(child3, 2, DEPositionMake(0, 20), DESizeMake(10, 10));
}

- (void)
  test_WhenReorderingOneOfTwoChildren_ButTheOtherOneHasAbsolutePositioning_ItReturnsScenariosForChangingTheDirectionOfTheParent
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayerAt(3, DEPositionMake(37, 37), DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1 ]);

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing ]
                                                                                     inHierarchy:root];

  XCTAssertEqual(9, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertNil(current.subject);
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:1];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTop);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 0), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:2];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 0), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:3];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(90, 45), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:4];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomRight);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertEqualPositions(DEPositionMake(90, 90), child.origin);
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:5];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottom);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 90), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:6];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(
    hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentBottomLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(0, 90), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:7];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentLeft);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(0, 45), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));

  current = [result objectAtIndex:8];
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:2] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentCenter);
  XCTAssertEqual(2, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionMake(45, 45), DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(37, 37), DESizeMake(10, 10));
}

- (void)
  test_WhenReorderingTwoRelativeLayers_ButThereAreSiblingLayersThatAreAbsoluteAndAtTheBottom_itKeepsTheAbsoluteAtTheBottomInAllCases
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing2 = DEMakeLayer(4, DESizeMake(10, 10));
  DEVisualLayoutLayer *absolute = DEMakeLayerAt(5, DEPositionMake(37, 37), DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1, existing2, absolute ]);

  NSArray<DEVisualLayoutScenario *> *result =
    [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing, existing1 ] inHierarchy:root];

  XCTAssertEqual(2, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqual(5, current.hierarchy.children.lastObject.identifier);
  current = [result objectAtIndex:1];
  XCTAssertEqual(5, current.hierarchy.children.lastObject.identifier);
}

- (void)
  test_WhenReorderingTwoRelativeLayers_ButThereAreSiblingLayersThatAreAbsoluteAndInterleaved_itMovesTheAbsoluteAllTheWayUp
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing2 = DEMakeLayer(4, DESizeMake(10, 10));
  DEVisualLayoutLayer *absolute = DEMakeLayerAt(5, DEPositionMake(37, 37), DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1, absolute, existing2 ]);

  NSArray<DEVisualLayoutScenario *> *result =
    [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing, existing1 ] inHierarchy:root];

  XCTAssertEqual(2, result.count);

  DEVisualLayoutScenario *current = [result objectAtIndex:0];
  XCTAssertEqual(5, current.hierarchy.children.firstObject.identifier);
  current = [result objectAtIndex:1];
  XCTAssertEqual(5, current.hierarchy.children.firstObject.identifier);
}

- (void)test_WhenReorderingOneAbsoluteLayer_ItReturnsNoCases
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing2 = DEMakeLayer(4, DESizeMake(10, 10));
  DEVisualLayoutLayer *absolute = DEMakeLayerAt(5, DEPositionMake(37, 37), DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1, absolute, existing2 ]);

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForReorderingLayers:@[ absolute ]
                                                                                     inHierarchy:root];

  XCTAssertEqual(0, result.count);
}

- (void)test_WhenReorderingALayer_AndSomeSiblingGetsItsHeightTransitivelyFromADescendantWithAuto_TheCasesStillMakeSense
{
  DEVisualLayoutLayer *existing = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1 = DEMakeLayer(3, DESizeMake(10, 10));
  DEVisualLayoutLayer *deep = DEMakeLayer(7, DESizeMake(20, 20));
  DEVisualLayoutContainer *siblingChildWithAuto = DEMakeContainer(
    6, DESizeMake(100, DESizeDimensionTypeAuto), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ deep ]);
  DEVisualLayoutContainer *siblingWithAuto = DEMakeContainer(5,
                                                             DESizeMake(100, DESizeDimensionTypeAuto),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentTopLeft,
                                                             @[ siblingChildWithAuto ]);
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionZero,
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, existing1, siblingWithAuto ]);

  NSArray<DEVisualLayoutScenario *> *result = [DEVisualLayout possibleTargetsForReorderingLayers:@[ existing1 ]
                                                                                     inHierarchy:root];

  XCTAssertEqual(3, result.count);

  DEVisualLayoutScenario *current = result[0];
  XCTAssertEqual(0, current.insertionPoint);
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:3] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  DEVisualLayoutContainer *hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 3, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 2, DEPositionMake(0, 10), DESizeMake(10, 10));
  child = hierarchy.children[2];
  DEAssertLayerProps(child, 5, DEPositionMake(0, 20), DESizeMake(100, 20));

  current = result[1];
  XCTAssertEqual(1, current.insertionPoint);
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:3] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 3, DEPositionMake(0, 10), DESizeMake(10, 10));
  child = hierarchy.children[2];
  DEAssertLayerProps(child, 5, DEPositionMake(0, 20), DESizeMake(100, 20));

  current = result[2];
  XCTAssertEqual(2, current.insertionPoint);
  XCTAssertEqualObjects(@[ [current.hierarchy findLayerWithID:3] ], current.selectedLayers);
  XCTAssertEqual(root, current.inputHierarchy);
  hierarchy = current.hierarchy;
  XCTAssertEqual(hierarchy, current.parent);
  DEAssertContainerProps(hierarchy, 1, DESizeMake(100, 100), DEContainerDirectionVertical, DEContainerAlignmentTopLeft);
  XCTAssertEqual(3, hierarchy.children.count);
  child = hierarchy.children.firstObject;
  DEAssertLayerProps(child, 2, DEPositionZero, DESizeMake(10, 10));
  child = hierarchy.children[1];
  DEAssertLayerProps(child, 5, DEPositionMake(0, 10), DESizeMake(100, 20));
  child = hierarchy.children[2];
  DEAssertLayerProps(child, 3, DEPositionMake(0, 30), DESizeMake(10, 10));
}

#pragma mark - +[DEVisualLayout selectScenarioForReorderingLayers:basedOnPointerPosition:]

- (void)test_withTwoPossibleScenarios_itPicksTheClosestBasedOnTheCentroid
{
  DEVisualLayoutLayer *existingA = DEMakeLayerAt(2, DEPositionMake(0, 0), DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1A = DEMakeLayerAt(3, DEPositionMake(0, 10), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootA = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTopLeft,
                                                     @[ existingA, existing1A ]);

  DEVisualLayoutScenario *scenarioA =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootA
                                                 hierarchy:rootA
                                            selectedLayers:@[ existingA, existing1A ]
                                                    parent:rootA
                                                   subject:nil
                                                 direction:DEContainerDirectionVertical
                                                 alignment:DEContainerAlignmentTopLeft
                                            insertionPoint:0];

  DEVisualLayoutLayer *existingB = DEMakeLayerAt(2, DEPositionMake(40, 0), DESizeMake(10, 10));
  DEVisualLayoutLayer *existing1B = DEMakeLayerAt(3, DEPositionMake(50, 0), DESizeMake(10, 10));
  DEVisualLayoutContainer *rootB = DEMakeContainerAt(1,
                                                     DEPositionZero,
                                                     DESizeMake(100, 100),
                                                     DEContainerDirectionVertical,
                                                     DEContainerAlignmentTop,
                                                     @[ existingB, existing1B ]);

  DEVisualLayoutScenario *scenarioB =
    [[DEVisualLayoutScenario alloc] initWithInputHierarchy:rootB
                                                 hierarchy:rootB
                                            selectedLayers:@[ existingB, existing1B ]
                                                    parent:rootB
                                                   subject:nil
                                                 direction:DEContainerDirectionHorizontal
                                                 alignment:DEContainerAlignmentTop
                                            insertionPoint:0];

  DEVisualLayoutScenario *result = [DEVisualLayout selectScenarioForReorderingLayers:@[ scenarioA, scenarioB ]
                                                              basedOnPointerPosition:DEPositionMake(15, 5)];

  XCTAssertEqual(scenarioA, result);
}

#pragma mark - +[DEVisualLayout snappingGuidesForResizingLayer:inHierarchy:]

- (void)test_whenResizingASingleLayerInsideALayoutGroupWithNoPadding_ItReturnsTheSnappingGuidesToSetTheDimensionToGrow
{
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionMake(0, 0),
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ layer ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 100);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 100);
}

- (void)
  test_whenResizingASingleLayerInsideALayoutGroupWithPadding_ItReturnsTheSnappingGuidesToSetTheDimensionToGrowAccountingForThePadding
{
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerWithPadding(1,
                                                             DESizeMake(100, 100),
                                                             DEPaddingsMake(10, 20, 30, 40),
                                                             DEContainerDirectionVertical,
                                                             DEContainerAlignmentTopLeft,
                                                             @[ layer ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 40);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 60);
}

- (void)test_whenResizingASingleLayerInsideANestedLayoutGroup_ItReturnsTheSnappingGuidesWithTheCoordinateSpaceOfTheRoot
{
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *inner = DEMakeContainerAt(
    1, DEPositionMake(5, 7), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ layer ]);
  DEVisualLayoutContainer *root = DEMakeContainerDisabledAt(1,
                                                            DEPositionMake(0, 0),
                                                            DESizeMake(100, 100),
                                                            DEContainerDirectionVertical,
                                                            DEContainerAlignmentTopLeft,
                                                            @[ inner ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 50);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 50);
}

- (void)test_whenResizingASingleLayerWithMarginInsideANestedLayoutGroup_ItReturnsTheSnappingGuidesAccountingForTheMargin
{
  DEVisualLayoutLayer *layer = DEMakeLayerWithMargins(2, DESizeMake(10, 10), DEMarginsMake(1, 2, 3, 4));
  DEVisualLayoutContainer *inner = DEMakeContainerAt(
    1, DEPositionMake(5, 7), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ layer ]);
  DEVisualLayoutContainer *root = DEMakeContainerDisabledAt(1,
                                                            DEPositionMake(0, 0),
                                                            DESizeMake(100, 100),
                                                            DEContainerDirectionVertical,
                                                            DEContainerAlignmentTopLeft,
                                                            @[ inner ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 44);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 46);
}

- (void)
  test_whenResizingOneOfTwoLayersInsideAVerticalLayoutGroupWithNoPadding_ItReturnsTheSnappingGuidesToSetTheDimensionToGrowAccountingForTheSiblingLayer
{
  DEVisualLayoutLayer *existing = DEMakeLayer(3, DESizeMake(30, 30));
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionMake(0, 0),
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionVertical,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, layer ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 100);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 70);
}

- (void)
  test_whenResizingOneOfTwoLayersInsideAHorizontalLayoutGroupWithNoPadding_ItReturnsTheSnappingGuidesToSetTheDimensionToGrowAccountingForTheSiblingLayer
{
  DEVisualLayoutLayer *existing = DEMakeLayer(3, DESizeMake(30, 40));
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionMake(0, 0),
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionHorizontal,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, layer ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 70);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 100);
}

- (void)
  test_whenResizingOneOfThreeLayersInsideAHorizontalLayoutGroupWithNoPadding_ItReturnsTheSnappingGuidesToSetTheDimensionToGrowAccountingForTheSiblingLayer
{
  DEVisualLayoutLayer *existing = DEMakeLayer(3, DESizeMake(30, 40));
  DEVisualLayoutLayer *existing2 = DEMakeLayerWithMargins(4, DESizeMake(15, 25), DEMarginsMake(3, 3, 3, 3));
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionMake(0, 0),
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionHorizontal,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, layer, existing2 ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 49);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 100);
}

- (void)
  test_whenResizingOneOfThreeLayersInsideAHorizontalLayoutGroupWithFixedSpacing_ItReturnsTheSnappingGuidesToSetTheDimensionToGrowAccountingForTheSiblingLayerAndTheSpacing
{
  DEVisualLayoutLayer *existing = DEMakeLayer(3, DESizeMake(30, 40));
  DEVisualLayoutLayer *existing2 = DEMakeLayerWithMargins(4, DESizeMake(15, 25), DEMarginsMake(3, 3, 3, 3));
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAtWithSpacing(1,
                                                               DEPositionMake(0, 0),
                                                               DESizeMake(100, 100),
                                                               DEContainerDirectionHorizontal,
                                                               DEContainerAlignmentTopLeft,
                                                               DESpacingMake(12),
                                                               DESpacingZero,
                                                               @[ existing, layer, existing2 ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 25);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 100);
}

- (void)test_whenResizingASingleLayerInsideAGroupWithLayoutDisabled_ItReturnsNoSnappingGuides
{
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *inner = DEMakeContainerDisabledAt(
    3, DEPositionMake(5, 7), DESizeMake(50, 50), DEContainerDirectionVertical, DEContainerAlignmentTopLeft, @[ layer ]);
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionMake(0, 0)
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:NO
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingMake(12)
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ inner ]];

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(0, result.count);
}

- (void)
  test_whenResizingOneOfThreeLayers_AndASiblingLayerIsSetToGrowAlready_ItReturnsTheSnappingGuidesToSetTheDimensionToGrowAccountingForTheSiblingGrowLayer
{
  DEVisualLayoutLayer *existing = DEMakeLayer(3, DESizeMake(DESizeDimensionTypeGrow, 40));
  DEVisualLayoutLayer *existing2 = DEMakeLayer(4, DESizeMake(30, 25));
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionMake(0, 0),
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionHorizontal,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, layer, existing2 ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(2, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisHorizontal, 10, 35);

  guide = result[1];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 100);
}

- (void)test_whenResizingOneOfThreeLayers_AndGrowWouldResultInBeingSetToZero_ItDoesNotReturnGuidesForThatDimension
{
  DEVisualLayoutLayer *existing = DEMakeLayer(3, DESizeMake(55, 40));
  DEVisualLayoutLayer *existing2 = DEMakeLayer(4, DESizeMake(55, 25));
  DEVisualLayoutLayer *layer = DEMakeLayer(2, DESizeMake(10, 10));
  DEVisualLayoutContainer *root = DEMakeContainerAt(1,
                                                    DEPositionMake(0, 0),
                                                    DESizeMake(100, 100),
                                                    DEContainerDirectionHorizontal,
                                                    DEContainerAlignmentTopLeft,
                                                    @[ existing, layer, existing2 ]);

  NSArray<__kindof DESnappingGuide *> *result = [DEVisualLayout snappingGuidesForResizingLayer:layer inHierarchy:root];

  XCTAssertEqual(1, result.count);
  DEDimensionSnappingGuide *guide = result[0];
  DEAssertSnappingGuideProps(guide, 2, DECanvasGuideAxisVertical, 10, 100);
}

// test cases for auto
@end
