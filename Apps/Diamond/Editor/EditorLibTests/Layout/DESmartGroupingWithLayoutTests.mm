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

#import <EditorLib/DEInsertionModel+LayoutMutations.h>
#import <EditorLib/DELayout.h>
#import <EditorLib/DESmartGroupingWithLayout.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

#import "DELayoutTestUtils.h"

using namespace diamond::engine;

@interface DESmartGroupingWithLayoutTests : XCTestCase
@end

@implementation DESmartGroupingWithLayoutTests

#pragma mark - Horizontal Direction

- (void)test_TwoHorizontalLayersAligned
{
  /*
   Two Layers, no spacing, same size.
   Layed out horizontally. Vertically aligned.
   +---+---+
   |   |   |
   +---+---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(20, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoHorizontalLayersSpacedAndAligned
{
  /*
   Two Layers, spaced, same size.
   Layed out horizontally. Vertically aligned.
   +---+  +---+
   |   |  |   |
   +---+  +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoHorizontalLayersOverlappedAndAligned
{
  /*
   Two Layers, overlapping, same size.
   Layed out horizontally. Vertically aligned.
   +-+---+
   | |   |
   +-+---+

   Visual Result: No overlap, no space between.
   +---+---+
   |   |   |
   +---+---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(15, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoHorizontalLayersLargeSpaceInBetweenAndAligned
{
  /*
   Two Layers, separated more than 30px apart, same size.
   Layed out horizontally. Vertically aligned.
   +---+             +---+
   |   |             |   |
   +---+             +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(60, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(60, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingBetween, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoHorizontalLayersSpacedAndMisaligned
{
  /*
   Two Layers, spaced, same size.
   Layed out horizontally. Slightly misaligned.

   +---+
   |   |  +---+
   +---+  |   |
          +---+

   Visual Result: Same spacing, layers are now aligned.
   +---+  +---+
   |   |  |   |
   +---+  +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoHorizontalLayersDifferentSizeSpacedAndTopAligned
{
  /*
   Two Layers, spaced, different size.
   Layed out horizontally. Top aligned.
   +---+  +---+
   |   |  |   |
   +---+  |   |
          |   |
          |   |
          |   |
          +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 30)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoHorizontalLayersDifferentSizeSpacedAndCenterAligned
{
  /*
   Two Layers, spaced, different size.
   Layed out horizontally. Center aligned.
          +---+
          |   |
   +---+  |   |
   |   |  |   |
   +---+  |   |
          |   |
          +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 30)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertTrue(DEContainerAlignmentLeft == group.alignment || DEContainerAlignmentRight == group.alignment);
}

- (void)test_TwoHorizontalLayersDifferentSizeSpacedAndBottomAligned
{
  /*
   Two Layers, spaced, different size.
   Layed out horizontally. Bottom aligned.
          +---+
          |   |
          |   |
          |   |
   +---+  |   |
   |   |  |   |
   +---+  +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 30)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentBottomLeft, group.alignment);
}

- (void)test_TwoDiagonallyLayoutLayersSlightlyLeftShifted
{
  /*
   Two Layers, no spacing, same size.
   Layed out diagonally. With small space between on the left
   +---+
   |   |
   +---+ +---+
         |   |
         +---+

   Visual Result: Layout horizontal, aligned layers. Spacing preserved.
   +---++---+
   |   ||   |
   +---++---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(21, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(1.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

#pragma mark - Vertical Direction

- (void)test_TwoDiagonallyLayoutLayers
{
  /*
   Two Layers, no spacing, same size.
   Layed out diagonally.
   +---+
   |   |
   +---++---+
        |   |
        +---+

   Visual Result: Layout vertical, aligned layers.
   +---+
   |   |
   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(20, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersAligned
{
  /*
   Two Layers, no spacing, same size.
   Layed out vertically. Horizontally aligned.
   +---+
   |   |
   +---+
   |   |
   +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersSpacedAndAligned
{
  /*
   Two Layers, spaced, same size.
   Layed out vertically. Horizontally aligned.
   +---+
   |   |
   +---+

   +---+
   |   |
   +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersOverlappedAndAligned
{
  /*
   Two Layers, overlapping, same size.
   Layed out vertically. Horizontally aligned.
   +---+
   +---+
   |   |
   +---+

   Visual Result: No overlap, no space between.
   +---+
   |   |
   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersLargeSpaceInBetweenAndAligned
{
  /*
   Two Layers, separated more than 30px apart, same size.
   Layed out vertically. Horizontally aligned.
   +---+
   |   |
   +---+



   +---+
   |   |
   +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 60)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, 60), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingBetween, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersSpacedAndMisaligned
{
  /*
   Two Layers, spaced, same size.
   Layed out vertically. Slightly misaligned.

   +---+
   |   |
   +---+
     +---+
     |   |
     +---+

   Visual Result: Same spacing, layers are now aligned.
   +---+
   |   |
   +---+
   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(15, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersDifferentSizeSpacedAndLeftAligned
{
  /*
   Two Layers, spaced, different size.
   Layed out vertically. Left aligned.
   +---+
   |   |
   +---+
   +-----------+
   |           |
   +-----------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(30, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_TwoVerticalLayersDifferentSizeSpacedAndCenterAligned
{
  /*
   Two Layers, spaced, different size.
   Layed out vertically. Center aligned.
       +---+
       |   |
       +---+
   +-----------+
   |           |
   +-----------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(20, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(30, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTop, group.alignment);
}

- (void)test_TwoVerticalLayersDifferentSizeSpacedAndRightAligned
{
  /*
   Two Layers, spaced, different size.
   Layed out vertically. Right aligned.
           +---+
           |   |
           +---+
   +-----------+
   |           |
   +-----------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(30, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(10.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopRight, group.alignment);
}

#pragma mark - Three Layers

- (void)test_ThreeHorizontalLayersSpacedAndAlignedVisualOrderDiffersFromLayerHierarchy
{
  /*
   Three Layers, spaced, same size.
   Layed out horizontally. Vertically aligned.
   The visual order is different from the layer hierarchy order:
   +---+  +---+  +---+
   | 2 |  | 3 |  | 1 |
   +---+  +---+  +---+

   Layer hierarchy:
   0
   |_1
   |_2
   |_3

   Visual Result: Same as input.
   Layer hierarchy:
   0
   |_2
   |_3
   |_1
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(50, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(30, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @2, @3, @1 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeVerticalLayersSpacedAndAlignedVisualOrderDiffersFromLayerHierarchy
{
  /*
   Three Layers, spaced, same size.
   Layed out vertically. Horizontally aligned.
   The visual order is different from the layer hierarchy order:
   +---+
   | 3 |
   +---+
   +---+
   | 2 |
   +---+
   +---+
   | 1 |
   +---+

   Layer hierarchy:
   0
   |_1
   |_2
   |_3

   Visual Result: Same as input.
   Layer hierarchy:
   0
   |_3
   |_2
   |_1
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 40)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 25)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @3, @2, @1 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(5.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeHorizontalLayersSameSizeAlignedDifferentSpacing
{
  /*
   Three Layers, same size.
   Layed out horizontally. Vertically aligned. With different spacing.
   +---+   +---+       +---+
   |   |   |   |       |   |
   +---+   +---+       +---+

   Visual Result: Layers equally spaced.
   +---+     +---+    +---+
   |   |     |   |    |   |
   +---+     +---+    +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(60, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(15.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeVerticalLayersSameSizeAlignedDifferentSpacing
{
  /*
   Three Layers, same size.
   Layed out vertically. Horizontally aligned. With different spacing.
   +---+
   |   |
   +---+
   +---+
   |   |
   +---+


   +---+
   |   |
   +---+

   Visual Result: Layers equally spaced.
   +---+
   |   |
   +---+

   +---+
   |   |
   +---+

   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(10, 60)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(15.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeHorizontalLayersSameSizeAlignedDifferentBigSpacing
{
  /*
   Three Layers, same size.
   Layed out horizontally. Vertically aligned. With different and big spacing.
   +---+   +---+                  +---+
   |   |   |   |                  |   |
   +---+   +---+                  +---+

   Visual Result: Layers equally spaced.
   +---+           +---+          +---+
   |   |           |   |          |   |
   +---+           +---+          +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(110, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(110, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingBetween, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeVerticalLayersDifferentSizeAlignedDifferentBigSpacing
{
  /*
   Three Layers, different size.
   Layed out vertically. Horizontally aligned. With different and big spacing.
   +---+
   |   |
   +---+

   +---+
   |   |
   |   |
   |   |
   |   |
   +---+





   +---+
   |   |
   +---+

   Visual Result: Layers equally spaced.
   +---+
   |   |
   +---+



   +---+
   |   |
   |   |
   |   |
   |   |
   +---+



   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 30)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(10, 120)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, 120), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingBetween, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeHorizontalLayersDifferentSizeSameSpacingAligned
{
  /*
   Three Layers, different size.
   Layed out horizontally. Vertically aligned. Same spacing.
   +---+  +----------+  +---+
   |   |  |          |  |   |
   +---+  +----------+  +---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(30, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(30, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(70, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeLayersSameSizeLayoutPyramidNoSpacing
{
  /*
   Three Layers, same size size.
   Layed out as pyramid. Same spacing.
       +---+
       |   |
   +---+---+---+
   |   |   |   |
   +---+   +---+
   Visual Result: Three layers layed out horizontally no spacing.
   +---+---+---+
   |   |   |   |
   +---+---+---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(20, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(30, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @2, @1, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_ThreeLayersSameSizeLayoutLInvertedNoSpacing
{
  /*
   Three Layers, same size size.
   Layed out as L-Inverted. No spacing.
       +---+
       |   |
   +---+---+
   |   |   |
   +---+---+
   Visual Result: Three layers layed out vertically no spacing.
   +---+
   |   |
   +---+
   |   |
   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(20, 10)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(10, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(20, 20)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(group.direction));
  DEAssertEqualSpacing(DESpacingZero, group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_FiveLayersSameSizeHorizontalLayoutVariableSpacingAndNotAligned
{
  /*
   Five Layers, same size.
   Layed out as Horizontally, Not aligned, variable spacing.
   +---+           +---+
   |   |  +---+    |   |     +---+             +---+
   +---+  |   |    +---+     |   |             |   |
          +---+              +---+             +---+
   Visual Result: Five layers layed out horizontally equal spacing.
   +---+     +---+     +---+     +---+     +---+
   |   |     |   |     |   |     |   |     |   |
   +---+     +---+     +---+     +---+     +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(5, 6)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(24, 16)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(43, 11)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(72, 11)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:5
                                             origin:DEPositionMake(91, 9)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4, @5 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(group.direction));
  DEAssertEqualSpacing(DESpacingMake(11.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

#pragma mark - Grid

- (void)test_FourLayersSameSizeGridLayoutSameSpacing
{
  /*
   Four Layers, same size size.
   Layed out as grid. Same spacing.
   +---+ +---+
   |   | |   |
   +---+ +---+
   +---+ +---+
   |   | |   |
   +---+ +---+
   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(25, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(25, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(25., DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(group.direction));
  DEAssertEqualSpacing(DESpacingMake(5.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(5.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_FourLayersDifferentSizeGridLayoutDifferentSpacing
{
  /*
   Four Layers, same size size.
   Layed out as grid. Variable spacing.
   +-------+
   |       |  +---+
   |       |  |   |
   +-------+  +---+

   +---+
   |   |
   +---+   +-------+
           |       |
           +-------+
   Visual Result:
            +-------+
   +---+    |       |
   |   |    |       |
   +---+    +-------+
   +-------+  +---+
   |       |  |   |
   +-------+  +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 13)
                                             anchor:CGPointZero
                                               size:DESizeMake(20, 15)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(40, 16)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(40, 35)
                                             anchor:CGPointZero
                                               size:DESizeMake(14, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @3, @2, @4 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(44., DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(7.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentBottomLeft, group.alignment);
}

- (void)test_FiveLayersSameSizeGridLayoutVariableSpacing
{
  /*
   Five Layers, same size size.
   Layed out as grid. Variable spacing.
   +---+ +---+---+
   |   | |   |   |
   +---+ +---+---+
   +---+ +---+
   |   | |   |
   +---+ +---+
   Visual Result: Grid 2x3 Same spacing
   +---+ +---+
   |   | |   |
   +---+ +---+
   +---+ +---+
   |   | |   |
   +---+ +---+
   +---+
   |   |
   +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(10, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(25, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(35, 15)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(10, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:5
                                             origin:DEPositionMake(25, 30)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @4, @2, @5, @3 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(35., DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(group.direction));
  DEAssertEqualSpacing(DESpacingMake(5.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(5.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_FiveLayersSameSizeStarLayoutEqualSpacing
{
  /*
   Five Layers, same size size.
   Layed out as star. Same spacing.
   +---+       +---+
   |   |       |   |
   +---+       +---+
         +---+
         |   |
         +---+
   +---+       +---+
   |   |       |   |
   +---+       +---+
   Visual Result: Grid 3x2 Same spacing
   +---+ +---+ +---+
   |   | |   | |   |
   +---+ +---+ +---+
   +---+ +---+
   |   | |   |
   +---+ +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(5, 6)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(33, 6)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(19, 21)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(5, 35)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:5
                                             origin:DEPositionMake(33, 35)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4, @5 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(38., DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(group.direction));
  DEAssertEqualSpacing(DESpacingMake(4.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(4.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_FourLayersSameSizeGridLayoutBigSpacing
{
  /*
   Four Layers, same size.
   Layed out as grid. Big spacing.
   +---+          +---+
   |   |          |   |
   +---+          +---+



   +---+          +---+
   |   |          |   |
   +---+          +---+
   Visual Result: Same as Input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(5, 6)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(86, 6)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(5, 58)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(86, 58)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @3, @2, @4 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(91., DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(group.direction));
  DEAssertEqualSpacing(DESpacingMake(71.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(42.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

- (void)test_FourLayersSameSizeTLayoutSameSpacing
{
  /*
   Four Layers, same size.
   Layed out as T. Same spacing.
   +---+
   |   |
   +---+
   +---+ +---+
   |   | |   |
   +---+ +---+
   +---+
   |   |
   +---+
   Visual Result: Grid 2x2
   +---+ +---+
   |   | |   |
   +---+ +---+
   +---+ +---+
   |   | |   |
   +---+ +---+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(5, 6)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(5, 21)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(25, 21)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(5, 36)
                                             anchor:CGPointZero
                                               size:DESizeMake(10, 10)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *group = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4 ];

  DEAssertChildrenOrder(group.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(30., DESizeDimensionTypeAuto), group.size);
  DEAssertEqualPaddings(DEPaddingsZero, group.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(group.direction));
  DEAssertEqualSpacing(DESpacingMake(10.), group.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(5.), group.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, group.alignment);
}

#pragma mark - Smart Layout on existing group

- (void)test_ExistingGroupOneLayerBottomLeft
{
  /*
   Existing group with one layer
   Bottom left position
   +------------------------+
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   +---+                    |
   |   |                    |
   +---+--------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(0, 143)
                                                anchor:CGPointZero
                                                  size:DESizeMake(65, 54)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsZero] ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentBottomLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupOneLayerTopLeft
{
  /*
   Existing group with one layer
   Top left position
   +---+--------------------+
   |   |                    |
   +---+                    |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(0, 0)
                                                anchor:CGPointZero
                                                  size:DESizeMake(65, 54)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsZero] ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupOneLayerBottomRight
{
  /*
   Existing group with one layer
   Bottom right position
   +------------------------+
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                    +---+
   |                    |   |
   +--------------------+---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(243, 143)
                                                anchor:CGPointZero
                                                  size:DESizeMake(65, 54)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsZero] ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentBottomRight, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupOneLayerTopRight
{
  /*
   Existing group with one layer
   Top right position
   +--------------------+---+
   |                    |   |
   |                    +---+
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(243, 0)
                                                anchor:CGPointZero
                                                  size:DESizeMake(65, 54)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsZero] ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopRight, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupOneLayerCenter
{
  /*
   Existing group with one layer
   Center position
   +------------------------+
   |                        |
   |                        |
   |                        |
   |         +---+          |
   |         |   |          |
   |         +---+          |
   |                        |
   |                        |
   |                        |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(122, 72)
                                                anchor:CGPointZero
                                                  size:DESizeMake(65, 54)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsZero] ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentCenter, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupTwoLayersVerticalLeftMaxSpacing
{
  /*
   Existing group with two layers
   Left aligned maximum spacing between
   +---+--------------------+
   |   |                    |
   +---+                    |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   +---+                    |
   |   |                    |
   +---+--------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(97), newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupFourLayersInEachCorner
{
  /*
   Existing group with four layers
   Every layer in one corner
   +---+----------------+---+
   |   |                |   |
   +---+                +---+
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   +---+                +---+
   |   |                |   |
   +---+----------------+---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(258, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(258, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(newGroup.direction));
  DEAssertEqualSpacing(DESpacingMake(208), newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(97), newGroup.verticalSpacing);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupFourLayersInEachCornerOneLayerMisaligned
{
  /*
   Existing group with four layers
   Every layer in one corner, one misaligned
   +---+--------------------+
   |   |              +---+ |
   +---+              |   | |
   |                  +---+ |
   |                        |
   |                        |
   |                        |
   |                        |
   +---+                +---+
   |   |                |   |
   +---+----------------+---+

   Visual Result: Every layer aligned to each corner with right and bottom spacing
   +---+--------------+---+-+
   |   |              |   | |
   +---+              +---+ |
   |                        |
   |                        |
   |                        |
   |                        |
   +---+              +---+ |
   |   |              |   | |
   +---+              +---+ |
   +------------------------+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(233, 11)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(258, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsGrid(newGroup.direction));
  DEAssertEqualSpacing(DESpacingMake(183), newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(86), newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupThreeLayersVerticalLayoutLeftAlignedWithSpacing
{
  /*
   Existing group with three layers
   Vertical Layout left aligned with spacing
   +---+--------------------+
   |   |                    |
   +---+                    |
   +---+                    |
   |   |                    |
   +---+                    |
   +---+                    |
   |   |                    |
   +---+                    |
   |                        |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 64)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(0, 128)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsMake(0, 0, 19, 0), newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(14), newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupThreeLayersVerticalLayoutCenteredWithSpacing
{
  /*
   Existing group with three layers
   Vertical Layout center aligned with spacing
   +------------------------+
   |          +---+         |
   |          |   |         |
   |          +---+         |
   |          +---+         |
   |          |   |         |
   |          +---+         |
   |          +---+         |
   |          |   |         |
   |          +---+         |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(129, 9)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(129, 71)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(129, 133)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsMake(9, 0, 14, 0), newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(12), newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentCenter, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupThreeLayersVerticalLayoutRightAlignedWithSpacing
{
  /*
   Existing group with three layers
   Vertical Layout right aligned with spacing
   +--------------------+---+
   |                    |   |
   |                    +---+
   |                    +---+
   |                    |   |
   |                    +---+
   |                    +---+
   |                    |   |
   |                    +---+
   |                        |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(258, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(258, 62)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(258, 124)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsMake(0, 0, 23, 0), newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(12), newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopRight, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupThreeLayersHorizontalLayoutBottomRightAlignedWithSpacing
{
  /*
   Existing group with three layers
   Horizontal Layout bottom right aligned with spacing
   +------------------------+
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |                        |
   |        +---+ +---+ +---+
   |        |   | |   | |   |
   +--------+---+-+---+-+---+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(142, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(200, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(258, 147)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(newGroup.direction));
  DEAssertEqualSpacing(DESpacingMake(8), newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentBottomRight, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupThreeLayersHorizontalLayoutCenteredWithSpacing
{
  /*
   Existing group with three layers
   Horizontal Layout center aligned with spacing
   +------------------------+
   |                        |
   |                        |
   |                        |
   |    +---+ +---+ +---+   |
   |    |   | |   | |   |   |
   |    +---+ +---+ +---+   |
   |                        |
   |                        |
   |                        |
   +------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(71, 73.5)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(129, 73.5)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(187, 73.5)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(newGroup.direction));
  DEAssertEqualSpacing(DESpacingMake(8), newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentCenter, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupThreeLayersHorizontalLayoutDifferentSizeDifferentSpacing
{
  /*
   Existing group with three layers different size
   Horizontal Layout bottom left aligned with different spacing
   +------------------------+
   |                        |
   |                        |
   +---+                    |
   |   |                    |
   |   | +---+              |
   |   | |   |              |
   |   | |   |   +----+     |
   |   | |   |   |    |     |
   |   | |   |   +----+     |
   +---+-+---+--------------+

   Visual Result: Same spacing all layers aligned bottom left.
   +------------------------+
   |                        |
   |                        |
   +---+                    |
   |   |                    |
   |   | +---+              |
   |   | |   |              |
   |   | |   |              |
   |   | |   | +----+       |
   |   | |   | |    |       |
   +---+-+---+-+----+-------+
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 55)
                                             anchor:CGPointZero
                                               size:DESizeMake(52, 142)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(61, 77)
                                             anchor:CGPointZero
                                               size:DESizeMake(59, 120)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(138, 133)
                                             anchor:CGPointZero
                                               size:DESizeMake(65, 54)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsHorizontal(newGroup.direction));
  DEAssertEqualSpacing(DESpacingMake(13), newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentBottomLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_ExistingGroupFourLayersOverflowingVerticalLayoutLeftAligned
{
  /*
   Existing group with four layers overflowing the size of the group
   Vertical Layout left aligned with spacing
   +---+--------------------+
   |   |                    |
   +---+                    |
   +---+                    |
   |   |                    |
   +---+                    |
   +---+                    |
   |   |                    |
   +---+                    |
   +---+                    |
   +---+--------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 65)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:3
                                             origin:DEPositionMake(0, 130)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:4
                                             origin:DEPositionMake(0, 195)
                                             anchor:CGPointZero
                                               size:DESizeMake(50, 50)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2, @3, @4 ];
  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsMake(0, 0, 0, 0), newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingMake(15), newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)test_GroupingOverflowLayersAndEnsuringPaddingIsNotNegative
{
  /*
   Existing group with two layers overflowing the size of the group
   Vertical Layout left aligned with spacing
   Padding should end up being 0 as negative padding has no effect
   +------------------------+
   | +-------------+        |
   | |             |        |
   | |             |        |
   | |             |        |
   | |             |        |
   | |             |        |
   | |             |        |
   | +-------------+        |
   |                        |
   | +------+               |
   +-|------|---------------+


   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(200, 200)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 205)
                                             anchor:CGPointZero
                                               size:DESizeMake(100, 100)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(250, 250)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:children];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];
  DEAssertEqualPaddings(DEPaddingsMake(0, 0, 0, 0), newGroup.paddings);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
}

#pragma mark - Grouping children with GROW

- (void)test_SingleLayerWithWidthGrow
{
  /*
   Grouping a layer that is already inside a layout group
   Layer has GROW on Width and fixed size on height.
   +--------------------------+
   |                          |
   |                          |
   |                          |
   |                          |
   |                          |
   |+------------------------+|
   ||                        ||
   ||                        ||
   ||  <-------GROW------->  ||
   ||                        ||
   ||                        ||
   |+------------------------+|
   +--------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(0, 0)
                                                anchor:CGPointZero
                                                  size:DESizeMake(DESizeDimensionTypeGrow, 20)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsZero] ];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children
                                                                                parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];

  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeGrow, DESizeDimensionTypeAuto), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
}

- (void)test_SingleLayerWidthAndHeightGrowingAndMargin
{
  /*
   Grouping a layer that is already inside a layout group
   Layer has GROW on Width and height. also small margins around
   +--------------------------+
   |+------------------------+|
   ||            ^           ||
   ||            |           ||
   ||            |           ||
   ||            |           ||
   ||            |           ||
   ||<---------GROW--------->||
   ||            |           ||
   ||            |           ||
   ||            |           ||
   ||            v           ||
   |+------------------------+|
   +--------------------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children =
    @[ [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                                origin:DEPositionMake(0, 0)
                                                anchor:CGPointZero
                                                  size:DESizeMake(DESizeDimensionTypeGrow, DESizeDimensionTypeGrow)
                                           naturalSize:std::nullopt
                                               margins:DEMarginsMake(3., 3., 3., 3.)] ];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children
                                                                                parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1 ];

  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeGrow, DESizeDimensionTypeGrow), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
}

- (void)test_MultipleLayerOneWithGrowOnHeight
{
  /*
   Grouping a set of layers that are already inside a layout group
   One of the layers has GROW on Height and fixed size on width.
   +--------------+
   | +-----+      |
   | |     |      |
   | +-----+      |
   |+------------+|
   ||     ^      ||
   ||     |      ||
   ||     |      ||
   ||     |GROW  ||
   ||     |      ||
   ||     |      ||
   ||     v      ||
   |+------------+|
   +--------------+

   Visual Result: Same as input.
   */
  NSArray<DEVisualLayoutLayer __kindof *> *children = @[
    [[DEVisualLayoutLayer alloc] initWithIdentifier:1
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(20, 20)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero],
    [[DEVisualLayoutLayer alloc] initWithIdentifier:2
                                             origin:DEPositionMake(0, 0)
                                             anchor:CGPointZero
                                               size:DESizeMake(20, DESizeDimensionTypeGrow)
                                        naturalSize:std::nullopt
                                            margins:DEMarginsZero]
  ];
  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutGroupingLayers:children
                                                                                parentSize:CGSizeZero];
  NSArray<NSNumber *> *expectedOrderIdentifiers = @[ @1, @2 ];

  DEAssertChildrenOrder(newGroup.children, expectedOrderIdentifiers);
  DEAssertEqualSize(DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeGrow), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
}

#pragma mark - Groups with no children

- (void)test_EnableLayoutExistingGroupEmptyChildren
{
  DEVisualLayoutContainer *initialGroup =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:100
                                                 origin:DEPositionZero
                                                 anchor:CGPointZero
                                                   size:DESizeMake(308, 197)
                                                margins:DEMarginsZero
                                          layoutEnabled:NO
                                               paddings:DEPaddingsZero
                                              direction:DEContainerDirectionVertical
                                              alignment:DEContainerAlignmentTopLeft
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:@[]];

  DEVisualLayoutContainer *newGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:initialGroup];

  XCTAssertTrue(newGroup.children.count == 0);
  DEAssertEqualPositions(DEPositionZero, newGroup.origin);
  DEAssertEqualSize(DESizeMake(308, 197), newGroup.size);
  DEAssertEqualPaddings(DEPaddingsZero, newGroup.paddings);
  XCTAssertTrue(DEContainerDirectionIsVertical(newGroup.direction));
  DEAssertEqualSpacing(DESpacingZero, newGroup.horizontalSpacing);
  DEAssertEqualSpacing(DESpacingZero, newGroup.verticalSpacing);
  XCTAssertEqual(DEContainerAlignmentTopLeft, newGroup.alignment);
  XCTAssertTrue(newGroup.hasLayoutEnabled);
  XCTAssertEqual(initialGroup.identifier, newGroup.identifier);
}

- (void)testDisablingSmartLayoutOnAnAutoSizedContainerResetsToAFixedSize
{
  DTComposition c = DTComposition(1000).child(
    DTGroup(101)
      .position(DTAbsolute(0, 0))
      .size(DTSize(DTAuto(0), DTAuto(0))) // Auto Size
      .layout({.enable = true})
      .child(DTRectangle(1).position(DTRelative(0, 0)).size(DTSize(300, 300)).anchor({0.5, 0.5})));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEInsertionModel *currentIM = [editor rootInsertionModel];

  DEPatchInstance *group = [currentIM.patch findPatchWithIdentifier:101];
  currentIM = [currentIM smartLayout:NO
                             onGroup:group
             propertyValuesInterface:testEditor
                       bindingsState:nil
                    allowSizeUpdates:YES];

  DEPortModel *sizePort = [group findInputPortWithTag:DELayerPortTag::Size];
  DEValue *newSizeValue = currentIM.values[@(sizePort.identifier)];
  XCTAssertNotNil(newSizeValue, @"Expected a new size to be set");
  DimensionVec2 vec2 = newSizeValue.dimensionVec2Value;
  XCTAssertEqual(vec2.x.type, DimensionType::FIXED, @"Expected width to be a fixed size");
  XCTAssertEqual(vec2.x.value, 300, @"Expected width to be the same size as the children");
  XCTAssertEqual(vec2.y.type, DimensionType::FIXED, @"Expected height to be a fixed size");
  XCTAssertEqual(vec2.y.value, 300, @"Expected height to be the same size as the children");
}

@end
