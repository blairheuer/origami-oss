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

#import "DELayoutTestUtils.h"

@interface DELayoutTests : XCTestCase
@end

@implementation DELayoutTests

// MARK: Layout tests
- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountingForMargins
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsMake(3, 4, 5, 6)];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsMake(7, 8, 9, 10)];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(6, 3), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsMake(3, 4, 5, 6), child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 25), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsMake(7, 8, 9, 10), child.margins);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountingForMarginsAndPadding
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsMake(3, 4, 5, 6)];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsMake(7, 8, 9, 10)];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsMake(11, 12, 13, 14)
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  DEAssertEqualPaddings(DEPaddingsMake(11, 12, 13, 14), hierarchy.paddings);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 14), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsMake(3, 4, 5, 6), child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(24, 36), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsMake(7, 8, 9, 10), child.margins);
}

- (void)test_ItCalculatesAGridLayoutProperly_NoSpacingAndNoWrap
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionGrid
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionGrid, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionZero, child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
}

- (void)test_ItCalculatesAGridLayoutProperly_NoSpacingButWraps
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(90, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionGrid
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionGrid, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionZero, child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[2];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 10), child.origin);
  DEAssertEqualSize(DESizeMake(90, 10), child.size);
}

- (void)test_ItCalculatesAGridLayoutProperly_WrapsWithVerticalSpacing
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(90, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionGrid
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingMake(10)
                                                                             children:@[ first, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionGrid, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10), hierarchy.verticalSpacing);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionZero, child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[2];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 20), child.origin);
  DEAssertEqualSize(DESizeMake(90, 10), child.size);
}

- (void)test_ItCalculatesAGridLayoutProperly_WrapsWithVerticalAndHorizontalSpacing
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(90, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionGrid
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingMake(20)
                                                                      verticalSpacing:DESpacingMake(10)
                                                                             children:@[ first, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionGrid, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingMake(20), hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10), hierarchy.verticalSpacing);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionZero, child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[2];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 20), child.origin);
  DEAssertEqualSize(DESizeMake(90, 10), child.size);
}

- (void)test_ItCalculatesAGridLayoutProperly_WrapsWithVerticalAndHorizontalSpacing_UsingAllPossibleSpaceBeforeWrapping
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(90, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionGrid
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingMake(80)
                                                                      verticalSpacing:DESpacingMake(10)
                                                                             children:@[ first, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionGrid, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingMake(80), hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10), hierarchy.verticalSpacing);
  XCTAssertEqual(3, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionZero, child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(90, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[2];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 20), child.origin);
  DEAssertEqualSize(DESizeMake(90, 10), child.size);
}

- (void)test_ItCalculatesAGridLayoutProperly_InAComplexCase
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 15)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(90, 8)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(35, 15)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(35, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *sixth = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(110, 25)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionGrid
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingMake(30)
                                        verticalSpacing:DESpacingMake(10)
                                               children:@[ first, second, third, fourth, fifth, sixth ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionGrid, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingMake(30), hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10), hierarchy.verticalSpacing);
  XCTAssertEqual(6, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionZero, child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(40, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 15), child.size);

  child = hierarchy.children[2];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 25), child.origin);
  DEAssertEqualSize(DESizeMake(90, 8), child.size);

  child = hierarchy.children[3];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 43), child.origin);
  DEAssertEqualSize(DESizeMake(35, 15), child.size);

  child = hierarchy.children[4];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(65, 43), child.origin);
  DEAssertEqualSize(DESizeMake(35, 10), child.size);

  child = hierarchy.children[5];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 68), child.origin);
  DEAssertEqualSize(DESizeMake(110, 25), child.size);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForChildWidthAndHeightAsGrow
{
  DEVisualLayoutLayer *first =
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionRelative
                                             anchor:CGPointZero
                                               size:DESizeMake(DESizeDimensionTypeGrow, DESizeDimensionTypeGrow)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(100, 90), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 90), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicHorizontalLayout_ItCalculatesTheLayout_AccountForChildWidthAndHeightAsGrow
{
  DEVisualLayoutLayer *first =
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionRelative
                                             anchor:CGPointZero
                                               size:DESizeMake(DESizeDimensionTypeGrow, DESizeDimensionTypeGrow)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(90, 100), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(90, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForParentWidthAsAuto
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(10, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 10), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicHorizontalLayout_ItCalculatesTheLayout_AccountForParentHeightAsAuto
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 25)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(5, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(15, 25), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 25), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child.origin);
  DEAssertEqualSize(DESizeMake(5, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForChildWidthAsGrowAndAbsolutePositioning
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionMake(20, 20)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(DESizeDimensionTypeGrow, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 20), child.origin);
  DEAssertEqualSize(DESizeMake(100, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForChildWidthAsGrowAndAbsolutePositioningNested
{
  DEVisualLayoutLayer *second =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:3
                                                 origin:DEPositionMake(20, 20)
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 10)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[]];
  DEVisualLayoutLayer *first =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:2
                                                 origin:DEPositionMake(20, 20)
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ second ]];

  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualPositions(DEPositionZero, hierarchy.origin);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(1, hierarchy.children.count);

  DEVisualLayoutContainer *child = (DEVisualLayoutContainer *)hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 20), child.origin);
  DEAssertEqualSize(DESizeMake(100, 50), child.size);
  XCTAssertEqual(DEContainerDirectionVertical, child.direction);
  XCTAssertEqual(DEContainerAlignmentTopLeft, child.alignment);
  DEAssertEqualSpacing(DESpacingZero, child.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child.verticalSpacing);
  XCTAssertEqual(1, child.children.count);

  child = (DEVisualLayoutContainer *)child.children.firstObject;
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualSize(DESizeMake(100, 10), child.size);
  XCTAssertEqual(DEContainerDirectionVertical, child.direction);
  XCTAssertEqual(DEContainerAlignmentTopLeft, child.alignment);
  DEAssertEqualSpacing(DESpacingZero, child.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child.verticalSpacing);
  XCTAssertEqual(0, child.children.count);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForChildHeightAsGrowAndAbsolutePositioning
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionMake(20, 20)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, DESizeDimensionTypeGrow)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 20), child.origin);
  DEAssertEqualSize(DESizeMake(10, 100), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)
  test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForChildHeightAsGrowAsChildOfAbsoluteGroupWithHeightAsGrow
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, DESizeDimensionTypeGrow)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *inner =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:2
                                                 origin:DEPositionMake(20, 20)
                                                 anchor:CGPointZero
                                                   size:DESizeMake(50, DESizeDimensionTypeGrow)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first ]];
  DEVisualLayoutLayer *sibling = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                          origin:DEPositionRelative
                                                                          anchor:CGPointZero
                                                                            size:DESizeMake(10, DESizeDimensionTypeGrow)
                                                                     naturalSize:std::nullopt
                                                                         margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ inner, sibling ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), hierarchy.origin);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);

  DEVisualLayoutContainer *innerComputed = hierarchy.children[0];
  XCTAssertEqual(2, innerComputed.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 20), innerComputed.origin);
  DEAssertEqualSize(DESizeMake(50, 100), innerComputed.size);
  DEAssertEqualMargins(DEMarginsZero, innerComputed.margins);

  DEVisualLayoutLayer *child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 100), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = innerComputed.children.firstObject;
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 100), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForVerticalSpacingBetween
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingBetween
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingBetween, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 90), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicHorizontalLayout_ItCalculatesTheLayout_AccountForHorizontalSpacingBetween
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingBetween
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingBetween, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(90, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicVerticalLayout_ItCalculatesTheLayout_AccountForVerticalSpacingAround
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(20, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionVertical
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingAround
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionVertical, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingAround, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 20), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 60), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicHorizontalLayout_ItCalculatesTheLayout_AccountForHorizontalSpacingAround
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(20, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingAround
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingAround, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(2, hierarchy.children.count);
  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 0), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(60, 0), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicHorizontalLayout_ItCalculatesTheLayout_AccountingForAChildWithAbsolutePositioning
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionMake(35, 56)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(3, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(35, 56), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicLayerHierarchyWithMoreThanTwoLevels_ItCalculatesTheLayout_AccountingForAllLevels
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(50, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(4, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  DEVisualLayoutContainer *child1 = (DEVisualLayoutContainer *)hierarchy.children[1];
  XCTAssertEqual(5, child1.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child1.origin);
  DEAssertEqualSize(DESizeMake(50, 50), child1.size);
  DEAssertEqualMargins(DEMarginsZero, child1.margins);
  XCTAssertEqual(DEContainerDirectionVertical, child1.direction);
  XCTAssertEqual(DEContainerAlignmentBottom, child1.alignment);
  DEAssertEqualSpacing(DESpacingZero, child1.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child1.verticalSpacing);
  XCTAssertEqual(2, child1.children.count);

  child = child1.children[0];
  XCTAssertEqual(6, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 30), child.origin);
  DEAssertEqualSize(DESizeMake(30, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = child1.children[1];
  XCTAssertEqual(7, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 40), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(60, 0), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[3];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(80, 0), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicLayerHierarchyWithLayoutDisabled_ItReturnsTheOriginalHierarchy
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionMake(10, 10)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionMake(20, 20)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];

  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:NO
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertFalse(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(3, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children[0];
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 10), child.origin);
  DEAssertEqualSize(DESizeMake(10, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[1];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 20), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 30), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicLayerHierarchyWhereTheRootHasLayoutDisabled_ItCalculatesTheLayoutOfTheIntermediateContainer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionMake(10, 10)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionMake(30, 30)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionMake(40, 40)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionMake(20, 20)
                                                 anchor:CGPointZero
                                                   size:DESizeMake(50, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertFalse(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(4, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 10), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  DEVisualLayoutContainer *child1 = (DEVisualLayoutContainer *)hierarchy.children[1];
  XCTAssertEqual(5, child1.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 20), child1.origin);
  DEAssertEqualSize(DESizeMake(50, 50), child1.size);
  DEAssertEqualMargins(DEMarginsZero, child1.margins);
  XCTAssertEqual(DEContainerDirectionVertical, child1.direction);
  XCTAssertEqual(DEContainerAlignmentBottom, child1.alignment);
  DEAssertEqualSpacing(DESpacingZero, child1.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child1.verticalSpacing);
  XCTAssertEqual(2, child1.children.count);

  DEVisualLayoutLayer *child11 = child1.children.firstObject;
  XCTAssertEqual(6, child11.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 30), child11.origin);
  DEAssertEqualSize(DESizeMake(30, 10), child11.size);
  DEAssertEqualMargins(DEMarginsZero, child11.margins);

  DEVisualLayoutLayer *child12 = child1.children[1];
  XCTAssertEqual(7, child12.identifier);
  DEAssertEqualPositions(DEPositionMake(20, 40), child12.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child12.size);
  DEAssertEqualMargins(DEMarginsZero, child12.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 30), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[3];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(40, 40), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_GivenABasicLayerHierarchyWhereTheIntermediateContainerHasLayoutDisabled_ItCalculatesTheLayoutOfTheRest
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(50, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(4, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  DEVisualLayoutContainer *child1 = (DEVisualLayoutContainer *)hierarchy.children[1];
  XCTAssertEqual(5, child1.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child1.origin);
  DEAssertEqualSize(DESizeMake(50, 50), child1.size);
  DEAssertEqualMargins(DEMarginsZero, child1.margins);
  XCTAssertEqual(DEContainerDirectionVertical, child1.direction);
  XCTAssertEqual(DEContainerAlignmentBottom, child1.alignment);
  DEAssertEqualSpacing(DESpacingZero, child1.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child1.verticalSpacing);
  XCTAssertEqual(2, child1.children.count);

  DEVisualLayoutLayer *child11 = child1.children.firstObject;
  XCTAssertEqual(6, child11.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 10), child11.origin);
  DEAssertEqualSize(DESizeMake(30, 10), child11.size);
  DEAssertEqualMargins(DEMarginsZero, child11.margins);

  DEVisualLayoutLayer *child12 = child1.children[1];
  XCTAssertEqual(7, child12.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 30), child12.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child12.size);
  DEAssertEqualMargins(DEMarginsZero, child12.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(60, 0), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[3];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(80, 0), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)
  test_GivenABasicLayerHierarchyWhereTheIntermediateContainerHasLayoutDisabled_ButItsSetToGrow_ItCalculatesTheLayout
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(4, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  DEVisualLayoutContainer *child1 = (DEVisualLayoutContainer *)hierarchy.children[1];
  XCTAssertEqual(5, child1.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child1.origin);
  DEAssertEqualSize(DESizeMake(65, 50), child1.size);
  DEAssertEqualMargins(DEMarginsZero, child1.margins);
  XCTAssertEqual(DEContainerDirectionVertical, child1.direction);
  XCTAssertEqual(DEContainerAlignmentBottom, child1.alignment);
  DEAssertEqualSpacing(DESpacingZero, child1.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child1.verticalSpacing);
  XCTAssertEqual(2, child1.children.count);

  DEVisualLayoutLayer *child11 = child1.children.firstObject;
  XCTAssertEqual(6, child11.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 10), child11.origin);
  DEAssertEqualSize(DESizeMake(30, 10), child11.size);
  DEAssertEqualMargins(DEMarginsZero, child11.margins);

  DEVisualLayoutLayer *child12 = child1.children[1];
  XCTAssertEqual(7, child12.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 30), child12.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child12.size);
  DEAssertEqualMargins(DEMarginsZero, child12.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(75, 0), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[3];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(95, 0), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)
  test_GivenABasicLayerHierarchyWhereTheIntermediateContainerHasLayoutDisabled_ButItsSetToAuto_ItCalculatesTheLayout_SettingTheWidthToZero
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];
  XCTAssertEqual(1, hierarchy.identifier);
  DEAssertEqualSize(DESizeMake(100, 100), hierarchy.size);
  XCTAssertEqual(DEContainerDirectionHorizontal, hierarchy.direction);
  XCTAssertTrue(hierarchy.hasLayoutEnabled);
  XCTAssertEqual(DEContainerAlignmentTopLeft, hierarchy.alignment);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, hierarchy.verticalSpacing);
  XCTAssertEqual(4, hierarchy.children.count);

  DEVisualLayoutLayer *child = hierarchy.children.firstObject;
  XCTAssertEqual(2, child.identifier);
  DEAssertEqualPositions(DEPositionMake(0, 0), child.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  DEVisualLayoutContainer *child1 = (DEVisualLayoutContainer *)hierarchy.children[1];
  XCTAssertEqual(5, child1.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child1.origin);
  DEAssertEqualSize(DESizeMake(0, 50), child1.size);
  DEAssertEqualMargins(DEMarginsZero, child1.margins);
  XCTAssertEqual(DEContainerDirectionVertical, child1.direction);
  XCTAssertEqual(DEContainerAlignmentBottom, child1.alignment);
  DEAssertEqualSpacing(DESpacingZero, child1.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, child1.verticalSpacing);
  XCTAssertEqual(2, child1.children.count);

  DEVisualLayoutLayer *child11 = child1.children.firstObject;
  XCTAssertEqual(6, child11.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 10), child11.origin);
  DEAssertEqualSize(DESizeMake(30, 10), child11.size);
  DEAssertEqualMargins(DEMarginsZero, child11.margins);

  DEVisualLayoutLayer *child12 = child1.children[1];
  XCTAssertEqual(7, child12.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 30), child12.origin);
  DEAssertEqualSize(DESizeMake(10, 10), child12.size);
  DEAssertEqualMargins(DEMarginsZero, child12.margins);

  child = hierarchy.children[2];
  XCTAssertEqual(3, child.identifier);
  DEAssertEqualPositions(DEPositionMake(10, 0), child.origin);
  DEAssertEqualSize(DESizeMake(20, 20), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);

  child = hierarchy.children[3];
  XCTAssertEqual(4, child.identifier);
  DEAssertEqualPositions(DEPositionMake(30, 0), child.origin);
  DEAssertEqualSize(DESizeMake(5, 5), child.size);
  DEAssertEqualMargins(DEMarginsZero, child.margins);
}

- (void)test_WithTwoGrowGroupsSideBySide_AddingChildrenToOneOfThem_MaintainsTheWidthOfBothToFiftyFifty
{
  DEVisualLayoutLayer *layer = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(20, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *left =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:2
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ layer ]];
  DEVisualLayoutContainer *right =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:3
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[]];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ left, right ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];

  DEAssertEqualSize(DESizeMake(50, 50), hierarchy.children[0].size);
  DEAssertEqualSize(DESizeMake(50, 50), hierarchy.children[1].size);
}

- (void)
  test_WithTwoGrowGroupsSideBySideAndAThirdFixedSibling_AddingChildrenToOneOfThem_MaintainsTheWidthOfBothToFiftyFifty
{
  DEVisualLayoutLayer *layer = [[DEVisualLayoutLayer alloc] initWithIdentifier:5
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(20, 20)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *left =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:2
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ layer ]];
  DEVisualLayoutContainer *middle = [[DEVisualLayoutContainer alloc] initWithIdentifier:3
                                                                                 origin:DEPositionRelative
                                                                                 anchor:CGPointZero
                                                                                   size:DESizeMake(20, 50)
                                                                                margins:DEMarginsZero
                                                                          layoutEnabled:YES
                                                                               paddings:DEPaddingsZero
                                                                              direction:DEContainerDirectionHorizontal
                                                                              alignment:DEContainerAlignmentTopLeft
                                                                      horizontalSpacing:DESpacingZero
                                                                        verticalSpacing:DESpacingZero
                                                                               children:@[]];
  DEVisualLayoutContainer *right =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:4
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeGrow, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[]];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ left, middle, right ]];

  DEVisualLayoutContainer *hierarchy = [DELayout calculateLayoutOfHierarchy:root];

  DEAssertEqualSize(DESizeMake(40, 50), hierarchy.children[0].size);
  DEAssertEqualSize(DESizeMake(20, 50), hierarchy.children[1].size);
  DEAssertEqualSize(DESizeMake(40, 50), hierarchy.children[2].size);
}

#pragma mark - -[DELayout (Traversal) forEach:]

- (void)test_itDoesNotCallTheBlockWithANilObject
{
  DEVisualLayoutContainer *root = nil;
  [root forEach:^(__kindof DEVisualLayoutLayer *_Nonnull _layer,
                  DEVisualLayoutContainer *_Nullable _parent,
                  BOOL *_Nonnull stop) {
    XCTFail(@"Shouldn't get here!");
  }];
}

- (void)test_WithASingleLayer_ItCallsTheBlockOnce
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];

  __block NSMutableArray<DEVisualLayoutLayer __kindof *> *collectedLayers = [NSMutableArray new];

  [first forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer,
                   DEVisualLayoutContainer *_Nullable parent,
                   BOOL *_Nonnull stop) {
    [collectedLayers addObject:layer];
    XCTAssertNil(parent);
  }];

  XCTAssertEqualObjects(@[ first ], collectedLayers);
}

- (void)test_WithASingleEmptyContainer_ItCallsTheBlockOnce
{
  DEVisualLayoutContainer *first = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                                origin:DEPositionRelative
                                                                                anchor:CGPointZero
                                                                                  size:DESizeMake(100, 100)
                                                                               margins:DEMarginsZero
                                                                         layoutEnabled:YES
                                                                              paddings:DEPaddingsZero
                                                                             direction:DEContainerDirectionHorizontal
                                                                             alignment:DEContainerAlignmentTopLeft
                                                                     horizontalSpacing:DESpacingZero
                                                                       verticalSpacing:DESpacingZero
                                                                              children:@[]];
  __block NSMutableArray<DEVisualLayoutLayer __kindof *> *collectedLayers = [NSMutableArray new];
  [first forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer,
                   DEVisualLayoutContainer *_Nullable parent,
                   BOOL *_Nonnull stop) {
    [collectedLayers addObject:layer];
    XCTAssertNil(parent);
  }];

  XCTAssertEqualObjects(@[ first ], collectedLayers);
}

- (void)test_WithANonEmptyContainer_ItCallsTheBlockOncePerLayer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];
  __block NSMutableArray<DEVisualLayoutLayer __kindof *> *collectedLayers = [NSMutableArray new];
  __block NSMutableArray<DEVisualLayoutContainer *> *collectedParents = [NSMutableArray new];
  DEVisualLayoutContainer *nullParentMarker = (DEVisualLayoutContainer *)[NSObject new];

  [root forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer,
                  DEVisualLayoutContainer *_Nullable parent,
                  BOOL *_Nonnull stop) {
    [collectedLayers addObject:layer];
    [collectedParents addObject:parent ?: nullParentMarker];
  }];

  NSArray<DEVisualLayoutLayer __kindof *> *expectedLayers =
    @[ root, first, intermediateContainer, fourth, fifth, second, third ];
  XCTAssertEqualObjects(expectedLayers, collectedLayers);
  NSArray<DEVisualLayoutLayer __kindof *> *expectedParents =
    @[ nullParentMarker, root, root, intermediateContainer, intermediateContainer, root, root ];
  XCTAssertEqualObjects(expectedParents, collectedParents);
}

- (void)test_WithANonEmptyContainer_ItCallsTheBlockOncePerLayer_UntilItStopsInTheIntermediateContainer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];
  __block NSMutableArray<DEVisualLayoutLayer __kindof *> *collectedLayers = [NSMutableArray new];
  __block NSMutableArray<DEVisualLayoutContainer *> *collectedParents = [NSMutableArray new];
  DEVisualLayoutContainer *nullParentMarker = (DEVisualLayoutContainer *)[NSObject new];

  [root forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer,
                  DEVisualLayoutContainer *_Nullable parent,
                  BOOL *_Nonnull stop) {
    [collectedLayers addObject:layer];
    [collectedParents addObject:parent ?: nullParentMarker];
    if (layer.identifier == intermediateContainer.identifier) {
      *stop = YES;
    }
  }];

  NSArray<DEVisualLayoutLayer __kindof *> *expectedLayers = @[ root, first, intermediateContainer ];
  XCTAssertEqualObjects(expectedLayers, collectedLayers);
  NSArray<DEVisualLayoutLayer __kindof *> *expectedParents = @[ nullParentMarker, root, root ];
  XCTAssertEqualObjects(expectedParents, collectedParents);
}

- (void)test_WithANonEmptyContainer_UntilItStopsInALeafLayer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];
  __block NSMutableArray<DEVisualLayoutLayer __kindof *> *collectedLayers = [NSMutableArray new];
  __block NSMutableArray<DEVisualLayoutContainer *> *collectedParents = [NSMutableArray new];
  DEVisualLayoutContainer *nullParentMarker = (DEVisualLayoutContainer *)[NSObject new];

  [root forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer,
                  DEVisualLayoutContainer *_Nullable parent,
                  BOOL *_Nonnull stop) {
    [collectedLayers addObject:layer];
    [collectedParents addObject:parent ?: nullParentMarker];
    if (layer.identifier == fourth.identifier) {
      *stop = YES;
    }
  }];

  NSArray<DEVisualLayoutLayer __kindof *> *expectedLayers = @[ root, first, intermediateContainer, fourth ];
  XCTAssertEqualObjects(expectedLayers, collectedLayers);
  NSArray<DEVisualLayoutLayer __kindof *> *expectedParents = @[ nullParentMarker, root, root, intermediateContainer ];
  XCTAssertEqualObjects(expectedParents, collectedParents);
}

#pragma mark - #pragma mark - -[DEVisualLayoutContainer (Mutation) replaceLayerWithId:block:]

- (void)test_ReplacingTheRoot
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer ]];

  DEVisualLayoutLayer *result =
    [root replaceLayerWithId:1
                       block:^DEVisualLayoutLayer __kindof *_Nonnull(DEVisualLayoutContainer *_Nonnull o) {
                         return [[DEVisualLayoutLayer alloc] initWithIdentifier:77
                                                                         origin:o.origin
                                                                         anchor:o.anchor
                                                                           size:o.size
                                                                    naturalSize:std::nullopt
                                                                        margins:o.margins];
                       }];

  XCTAssertNotEqual(root, result);
  XCTAssertEqual(77, result.identifier);
  XCTAssertTrue([result isKindOfClass:[DEVisualLayoutLayer class]]);
}

- (void)test_ReplacingTheIntermediateContainer_AddingAChild
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutLayer *adding = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutContainer *result =
    [root replaceLayerWithId:5
                       block:^DEVisualLayoutContainer *_Nonnull(DEVisualLayoutContainer *_Nonnull o) {
                         NSMutableArray<DEVisualLayoutLayer __kindof *> *mutableChildren = o.children.mutableCopy;
                         [mutableChildren insertObject:adding atIndex:1];
                         return [[DEVisualLayoutContainer alloc] initWithIdentifier:o.identifier
                                                                             origin:o.origin
                                                                             anchor:o.anchor
                                                                               size:o.size
                                                                            margins:o.margins
                                                                      layoutEnabled:o.hasLayoutEnabled
                                                                           paddings:o.paddings
                                                                          direction:o.direction
                                                                          alignment:o.alignment
                                                                  horizontalSpacing:o.horizontalSpacing
                                                                    verticalSpacing:o.verticalSpacing
                                                                           children:mutableChildren];
                       }];

  XCTAssertNotEqual(root, result);
  XCTAssertEqual(1, result.identifier);
  XCTAssertEqual(4, result.children.count);
  XCTAssertEqual(first, result.children[0]);
  DEVisualLayoutContainer *newIntermediateContainer = result.children[1];
  XCTAssertNotEqual(newIntermediateContainer, intermediateContainer);
  XCTAssertEqual(5, newIntermediateContainer.identifier);
  XCTAssertEqual(3, newIntermediateContainer.children.count);
  XCTAssertEqual(fourth, newIntermediateContainer.children[0]);
  XCTAssertEqual(adding, newIntermediateContainer.children[1]);
  XCTAssertEqual(fifth, newIntermediateContainer.children[2]);
  XCTAssertEqual(second, result.children[2]);
  XCTAssertEqual(third, result.children[3]);
}

- (void)test_ReplacingALeaf_ChangingAProperty
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutContainer *result =
    [root replaceLayerWithId:7
                       block:^DEVisualLayoutLayer __kindof *_Nonnull(DEVisualLayoutLayer __kindof *_Nonnull o) {
                         return [[DEVisualLayoutLayer alloc] initWithIdentifier:77
                                                                         origin:o.origin
                                                                         anchor:o.anchor
                                                                           size:o.size
                                                                    naturalSize:std::nullopt
                                                                        margins:o.margins];
                       }];

  XCTAssertNotEqual(root, result);
  XCTAssertEqual(1, result.identifier);
  XCTAssertEqual(4, result.children.count);
  XCTAssertEqual(first, result.children[0]);
  DEVisualLayoutContainer *newIntermediateContainer = result.children[1];
  XCTAssertNotEqual(newIntermediateContainer, intermediateContainer);
  XCTAssertEqual(5, newIntermediateContainer.identifier);
  XCTAssertEqual(2, newIntermediateContainer.children.count);
  XCTAssertEqual(fourth, newIntermediateContainer.children[0]);
  XCTAssertNotEqual(fifth, newIntermediateContainer.children[1]);
  XCTAssertEqual(77, newIntermediateContainer.children[1].identifier);
  XCTAssertEqual(second, result.children[2]);
  XCTAssertEqual(third, result.children[3]);
}

- (void)test_ReplacingAParentThatIsNotPartOfTheHierarchy_ItReturnsTheOriginal
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  DEVisualLayoutLayer *adding = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(10, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];

  DEVisualLayoutContainer *result =
    [root replaceLayerWithId:55
                       block:^DEVisualLayoutContainer *_Nonnull(DEVisualLayoutContainer *_Nonnull o) {
                         NSMutableArray<DEVisualLayoutLayer __kindof *> *mutableChildren = o.children.mutableCopy;
                         [mutableChildren insertObject:adding atIndex:1];
                         return [[DEVisualLayoutContainer alloc] initWithIdentifier:o.identifier
                                                                             origin:o.origin
                                                                             anchor:o.anchor
                                                                               size:o.size
                                                                            margins:o.margins
                                                                      layoutEnabled:o.hasLayoutEnabled
                                                                           paddings:o.paddings
                                                                          direction:o.direction
                                                                          alignment:o.alignment
                                                                  horizontalSpacing:o.horizontalSpacing
                                                                    verticalSpacing:o.verticalSpacing
                                                                           children:mutableChildren];
                       }];

  XCTAssertEqual(root, result);
}

#pragma mark - #pragma mark - -[DEVisualLayoutLayer (Finding) findLayerWithID:]

- (void)test_whenSearchingForALayer_insideALayer_ItReturnsThatLayer
{
  DEVisualLayoutLayer *layer = [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];

  XCTAssertEqual(layer, [layer findLayerWithID:1]);
}

- (void)test_whenSearchingForANonExistingLayer_insideALayer_ItReturnsNil
{
  DEVisualLayoutLayer *layer = [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];

  XCTAssertNil([layer findLayerWithID:2]);
}

- (void)test_whenSearchingForTheRoot_insideAHierarchy_ItReturnsThatRoot
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  XCTAssertEqual(root, [root findLayerWithID:1]);
}

- (void)test_whenSearchingForAnIntermediateContainer_insideAHierarchy_ItReturnsTheCorrectContainer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  XCTAssertEqual(intermediateContainer, [root findLayerWithID:5]);
}

- (void)test_whenSearchingForALeafLayer_insideAHierarchy_ItReturnsTheCorrectLayer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  XCTAssertEqual(fourth, [root findLayerWithID:6]);
}

- (void)test_whenSearchingForANonExistingLayer_insideAHierarchy_ItReturnsNil
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  XCTAssertNil([root findLayerWithID:12323]);
}

#pragma mark - #pragma mark - -[DEVisualLayoutContainer (Finding) parentOfLayer:]

- (void)test_whenSearchingForTheParentOfTheReceiver_ItReturnsNil
{
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[]];

  XCTAssertNil([root parentOfLayer:root]);
}

- (void)test_whenSearchingFor_NonExistingLayerInTheHierarchy_ItReturnsNil
{
  DEVisualLayoutLayer *layer = [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[]];

  XCTAssertNil([root parentOfLayer:layer]);
}

- (void)test_whenSearchingForTheParentOfAChildOfTheRoot_ItReturnsThatRoot
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                                               origin:DEPositionRelative
                                                                               anchor:CGPointZero
                                                                                 size:DESizeMake(100, 100)
                                                                              margins:DEMarginsZero
                                                                        layoutEnabled:YES
                                                                             paddings:DEPaddingsZero
                                                                            direction:DEContainerDirectionHorizontal
                                                                            alignment:DEContainerAlignmentTopLeft
                                                                    horizontalSpacing:DESpacingZero
                                                                      verticalSpacing:DESpacingZero
                                                                             children:@[ first ]];

  XCTAssertEqual(root, [root parentOfLayer:first]);
}

- (void)test_whenSearchingForATheParent_ThatIsAnIntermediateContainer_ItReturnsTheIntermediateContainer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth, fifth ]];
  DEVisualLayoutContainer *root =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:1
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(100, 100)
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionHorizontal
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ first, intermediateContainer, second, third ]];

  XCTAssertEqual(intermediateContainer, [root parentOfLayer:fourth]);
}

- (void)test_whenSearchingForATheParent_ThatIsAnotherIntermediateContainer_ItReturnsTheRightIntermediateContainer
{
  DEVisualLayoutLayer *first = [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *second = [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                                                         origin:DEPositionRelative
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(20, 20)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *third = [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                                                        origin:DEPositionRelative
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(5, 5)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutLayer *fourth = [[DEVisualLayoutLayer alloc] initWithIdentifier:6
                                                                         origin:DEPositionMake(10, 10)
                                                                         anchor:CGPointZero
                                                                           size:DESizeMake(30, 10)
                                                                    naturalSize:std::nullopt
                                                                        margins:DEMarginsZero];
  DEVisualLayoutLayer *fifth = [[DEVisualLayoutLayer alloc] initWithIdentifier:7
                                                                        origin:DEPositionMake(30, 30)
                                                                        anchor:CGPointZero
                                                                          size:DESizeMake(10, 10)
                                                                   naturalSize:std::nullopt
                                                                       margins:DEMarginsZero];
  DEVisualLayoutContainer *intermediateContainer2 =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fifth ]];
  DEVisualLayoutContainer *intermediateContainer =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:5
                                                 origin:DEPositionRelative
                                                 anchor:CGPointZero
                                                   size:DESizeMake(DESizeDimensionTypeAuto, 50)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentBottom
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[ fourth ]];
  DEVisualLayoutContainer *root = [[DEVisualLayoutContainer alloc]
    initWithIdentifier:1
                origin:DEPositionRelative
                anchor:CGPointZero
                  size:DESizeMake(100, 100)
               margins:DEMarginsZero
         layoutEnabled:YES
              paddings:DEPaddingsZero
             direction:DEContainerDirectionHorizontal
             alignment:DEContainerAlignmentTopLeft
     horizontalSpacing:DESpacingZero
       verticalSpacing:DESpacingZero
              children:@[ first, intermediateContainer, second, intermediateContainer2, third ]];

  XCTAssertEqual(intermediateContainer2, [root parentOfLayer:fifth]);
}

@end
