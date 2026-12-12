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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <DYLayout/DYContainer+Internal.h>
#import <DYLayout/DYLayout.h>
#import <Utils/DRunLoopObserver.h>

#import "DYTestView.h"

#if TARGET_OS_IPHONE
#define DYFrameAssert(frame1, frame2, ...)                                                                             \
  XCTAssertTrue(CGRectEqualToRect(frame1, frame2), @"%@", NSStringFromCGRect(frame1))
#else
#define DYFrameAssert(frame1, frame2, ...)                                                                             \
  XCTAssertTrue(CGRectEqualToRect(frame1, frame2), @"%@", NSStringFromRect(frame1))
#endif

#if TARGET_OS_IPHONE
#define DYSizeAssert(size1, size2, ...) XCTAssertTrue(CGSizeEqualToSize(size1, size2), @"%@", NSStringFromCGSize(size1))
#else
#define DYSizeAssert(size1, size2, ...) XCTAssertTrue(CGSizeEqualToSize(size1, size2), @"%@", NSStringFromSize(size1))
#endif

@interface DYLayoutTests : XCTestCase
@end

@implementation DYLayoutTests

- (void)setUp
{
  [super setUp];

  // Avoid any attempt to perform the layout pass onto the "next" run loop
  // as that concept does not apply in tests.
  id runLoopObs = OCMClassMock([DRunLoopObserver class]);
  OCMExpect([runLoopObs performOnNextRunloop:[OCMArg checkWithBlock:^BOOL(void (^passedBlock)()) {
                          return YES;
                        }]]);
}

- (void)test_RootLayer
{
  auto v = [DYTestView new];
  auto root = [DYContainer newWithView:v];
  root.size = [DYSize W:[DYDimension Fixed:100] H:[DYDimension Fixed:100]];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  XCTAssertTrue(CGRectEqualToRect(v.frame, CGRectMake(0, 0, 100, 100)));
}

// This test creates a simple layout of a left side view and a right main controller view.
- (void)test_MainDetailLayout
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;

  auto sideView = [DYTestView new];
  auto sideLayer = [DYNode newWithView:sideView];
  sideLayer.size = [DYSize W:[DYDimension Fixed:120] H:DYDimension.Grow];
  [root addChild:sideLayer];

  auto mainView = [DYTestView new];
  auto mainLayer = [DYNode newWithView:mainView];
  mainLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root addChild:mainLayer];

  // We must have two children.
  XCTAssertEqual(root.children.count, 2);

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 800, 600);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 120, 600);
    DYFrameAssert(sideView.frame, expectedFrame);
    DYFrameAssert(sideLayer.computedFrame, expectedFrame);
  }
  {
    const CGRect expectedFrame = CGRectMake(120, 0, 680, 600);
    DYFrameAssert(mainView.frame, expectedFrame);
    DYFrameAssert(mainLayer.computedFrame, expectedFrame);
  }

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:1000] H:[DYDimension Fixed:400]];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  // side view must keep the same width
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 120, 400);
    DYFrameAssert(sideView.frame, expectedFrame);
    DYFrameAssert(sideLayer.computedFrame, expectedFrame);
  }
  {
    const CGRect expectedFrame = CGRectMake(120, 0, 880, 400);
    DYFrameAssert(mainView.frame, expectedFrame);
    DYFrameAssert(mainLayer.computedFrame, expectedFrame);
  }
}

// This test creates a simple layout using percentages.
- (void)test_PercentageLayout
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;

  auto leftView = [DYTestView new];
  auto leftLayer = [DYNode newWithView:leftView];
  leftLayer.size = [DYSize W:[DYDimension Percentage:20] H:[DYDimension Percentage:100]];
  [root addChild:leftLayer];

  auto rightView = [DYTestView new];
  auto rightLayer = [DYNode newWithView:rightView];
  rightLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root addChild:rightLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  // Grow and 100% Height should yield the same results in this case.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 160, 600));
  DYFrameAssert(rightView.frame, CGRectMake(160, 0, 640, 600));

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:1000] H:[DYDimension Fixed:800]];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  // side view must keep the same width
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 200, 800));
  DYFrameAssert(rightView.frame, CGRectMake(200, 0, 800, 800));
}

// This test creates a row like view
- (void)test_VerticalLayoutWithSpacing
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:500]];
  root.direction = DYContainerDirectionVertical;
  root.verticalSpacing = [DYSpacing Fixed:10];

  // Create 5 rows of 40pts. Each will be spaced by 10pts
  for (int i = 0; i < 5; i++) {
    auto row = [DYNode newWithView:[DYTestView new]];
    row.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:40.]];
    [root addChild:row];
  }

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 500));
  // There must be 5 subviews.
  XCTAssertEqual(rootView.subViews.count, 5);

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 50, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 100, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 150, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:4].frame, CGRectMake(0, 200, 800, 40));

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:350]];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  // After this resizing everything should stay exactly the same.
  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 50, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 100, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 150, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:4].frame, CGRectMake(0, 200, 800, 40));
}

// This test creates a row like view
- (void)test_VerticalLayoutWithEvenlySpacing
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:500]];
  root.direction = DYContainerDirectionVertical;
  root.verticalSpacing = DYSpacing.Evenly;

  // Create 5 rows of 40pts. Evenly distributed
  for (int i = 0; i < 5; i++) {
    auto row = [DYNode newWithView:[DYTestView new]];
    row.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:40.]];
    [root addChild:row];
  }

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 500));
  // There must be 5 subviews.
  XCTAssertEqual(rootView.subViews.count, 5);

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 50, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 140, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 230, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 320, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:4].frame, CGRectMake(0, 410, 800, 40));

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:350]];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 25, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 90, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 155, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 220, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:4].frame, CGRectMake(0, 285, 800, 40));
}

// This test checks that the default size of a DYContainer is auto.
- (void)test_ContainerDefaultAutoSize
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // NOTE: Not setting size on root!

  auto childView = [DYTestView new];
  auto childLayer = [DYNode newWithView:childView];
  childLayer.size = [DYSize W:[DYDimension Fixed:100] H:[DYDimension Fixed:200]];
  [root addChild:childLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 100, 200);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }
}

// This test creates a row like view but with an absolute positioned element at the end using anchor
- (void)test_RelativePositioningWithAnchor
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:500]];
  root.direction = DYContainerDirectionVertical;
  root.verticalSpacing = [DYSpacing Fixed:10];

  // Create 5 rows of 40pts. Each will be spaced by 10pts
  for (int i = 0; i < 5; i++) {
    auto row = [DYNode newWithView:[DYTestView new]];
    row.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:40.]];
    [root addChild:row];
  }

  // Add one view that is at the bottom right always.
  auto brLayer = [DYNode newWithView:[DYTestView new]];
  brLayer.origin = [DYPosition X:0 Y:0 alignment:DYAlignmentBottomRight];
  brLayer.size = [DYSize W:[DYDimension Fixed:60.] H:[DYDimension Fixed:60.]];
  [root addChild:brLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 500));

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 50, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 100, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 150, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:4].frame, CGRectMake(0, 200, 800, 40));
  // this is at the bottom right.
  DYFrameAssert([rootView.subViews objectAtIndex:5].frame, CGRectMake(740, 440, 60, 60));

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:350]];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  // After this resizing rows should stay exactly the same but the view pinned at the bottom right must've moved.
  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 50, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 100, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 150, 800, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:4].frame, CGRectMake(0, 200, 800, 40));
  // this is at the bottom right.
  DYFrameAssert([rootView.subViews objectAtIndex:5].frame, CGRectMake(740, 290, 60, 60));
}

// This test has 2 horizontal aligned views, where the right one has auto-sizing.
- (void)test_AutosizingView
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;

  auto leftView = [DYTestView new];
  auto leftLayer = [DYNode newWithView:leftView];
  leftLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root addChild:leftLayer];

  // Right view is the auto sizing view.
  auto rightView = [[DYTestAutoSizingView alloc] initWithSize:CGSizeMake(600, 400)];
  auto rightLayer = [DYNode newWithView:rightView];
  rightLayer.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [root addChild:rightLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 200, 600));
  DYFrameAssert(rightView.frame, CGRectMake(200, 0, 600, 400));

  // Now simulating a change in the auto-sizing view.
  [rightView changeIntrinsicSize:CGSizeMake(700, 700)];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 100, 600));
  DYFrameAssert(rightView.frame, CGRectMake(100, 0, 700, 700));
}

// This test has 2 horizontal aligned views, where the right one has auto-sizing.
// The auto-sizing values can be overridden.
- (void)test_AutosizingViewOverriddenValues
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;

  auto leftView = [DYTestView new];
  auto leftLayer = [DYNode newWithView:leftView];
  leftLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root addChild:leftLayer];

  // Right view is the auto sizing view.
  auto rightView = [[DYTestAutoSizingView alloc] initWithSize:CGSizeMake(600, 400)];
  auto rightLayer = [DYNode newWithView:rightView];
  rightLayer.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  [root addChild:rightLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 200, 600));
  DYFrameAssert(rightView.frame, CGRectMake(200, 0, 600, 600));

  // Now simulating a change in the auto-sizing view.
  [rightView changeIntrinsicSize:CGSizeMake(700, 700)];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 100, 600));
  DYFrameAssert(rightView.frame, CGRectMake(100, 0, 700, 600));

  // Change the size of the auto-sizing view to just grow/grow
  rightLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 400, 600));
  DYFrameAssert(rightView.frame, CGRectMake(400, 0, 400, 600));
}

// This test has 2 horizontal aligned views, where the right one has fixed size.
- (void)test_FixedSizeView
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;

  auto leftView = [DYTestView new];
  auto leftLayer = [DYNode newWithView:leftView];
  leftLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root addChild:leftLayer];

  // Right view is the auto sizing view.
  auto rightView = [[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(600, 400)];
  auto rightLayer = [DYNode newWithView:rightView];
  // No matter what values are set for size for a fixed size view it should always be AUTO.
  rightLayer.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  [root addChild:rightLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 200, 600));
  DYFrameAssert(rightView.frame, CGRectMake(200, 0, 600, 400));

  // Change the size of the fixed size view will be ignored
  rightLayer.size = [DYSize W:[DYDimension Fixed:200] H:DYDimension.Auto];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(leftView.frame, CGRectMake(0, 0, 200, 600));
  DYFrameAssert(rightView.frame, CGRectMake(200, 0, 600, 400));
}

- (void)test_PaddingConstructors
{
  {
    auto *const insets = [DYEdgeInsets Zero];
    XCTAssertEqual(insets.top, 0);
    XCTAssertEqual(insets.right, 0);
    XCTAssertEqual(insets.bottom, 0);
    XCTAssertEqual(insets.left, 0);
  }

  {
    auto *const insets = [DYEdgeInsets T:1 R:2 B:3 L:4];
    XCTAssertEqual(insets.top, 1);
    XCTAssertEqual(insets.right, 2);
    XCTAssertEqual(insets.bottom, 3);
    XCTAssertEqual(insets.left, 4);
  }

  {
    auto *const insets = [DYEdgeInsets Same:1];
    XCTAssertEqual(insets.top, 1);
    XCTAssertEqual(insets.right, 1);
    XCTAssertEqual(insets.bottom, 1);
    XCTAssertEqual(insets.left, 1);
  }

  {
    auto *const insets = [DYEdgeInsets Top:1];
    XCTAssertEqual(insets.top, 1);
    XCTAssertEqual(insets.right, 0);
    XCTAssertEqual(insets.bottom, 0);
    XCTAssertEqual(insets.left, 0);
  }

  {
    auto *const insets = [DYEdgeInsets Right:1];
    XCTAssertEqual(insets.top, 0);
    XCTAssertEqual(insets.right, 1);
    XCTAssertEqual(insets.bottom, 0);
    XCTAssertEqual(insets.left, 0);
  }

  {
    auto *const insets = [DYEdgeInsets Bottom:1];
    XCTAssertEqual(insets.top, 0);
    XCTAssertEqual(insets.right, 0);
    XCTAssertEqual(insets.bottom, 1);
    XCTAssertEqual(insets.left, 0);
  }

  {
    auto *const insets = [DYEdgeInsets Left:1];
    XCTAssertEqual(insets.top, 0);
    XCTAssertEqual(insets.right, 0);
    XCTAssertEqual(insets.bottom, 0);
    XCTAssertEqual(insets.left, 1);
  }

  {
    auto *const insets = [DYEdgeInsets Horizontal:1];
    XCTAssertEqual(insets.top, 0);
    XCTAssertEqual(insets.right, 1);
    XCTAssertEqual(insets.bottom, 0);
    XCTAssertEqual(insets.left, 1);
  }

  {
    auto *const insets = [DYEdgeInsets Vertical:1];
    XCTAssertEqual(insets.top, 1);
    XCTAssertEqual(insets.right, 0);
    XCTAssertEqual(insets.bottom, 1);
    XCTAssertEqual(insets.left, 0);
  }
}

- (void)test_Paddings
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;
  root.paddings = [DYEdgeInsets T:10 R:10 B:20 L:20];

  auto contentView = [DYTestView new];
  auto contentLayer = [DYNode newWithView:contentView];
  contentLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [root addChild:contentLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(contentView.frame, CGRectMake(20, 10, 770, 570));

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:1000] H:[DYDimension Fixed:800]];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(contentView.frame, CGRectMake(20, 10, 970, 770));
}

- (void)test_Margins
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:600]];
  root.direction = DYContainerDirectionHorizontal;

  auto contentView = [DYTestView new];
  auto contentLayer = [DYNode newWithView:contentView];
  contentLayer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  contentLayer.margins = [DYEdgeInsets T:10 R:10 B:20 L:20];
  [root addChild:contentLayer];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 800, 600));
  DYFrameAssert(contentView.frame, CGRectMake(20, 10, 770, 570));

  // Now simulating a resizing event.
  root.size = [DYSize W:[DYDimension Fixed:1000] H:[DYDimension Fixed:800]];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert(contentView.frame, CGRectMake(20, 10, 970, 770));
}

- (void)test_GridView
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:200] H:[DYDimension Fixed:200]];
  root.direction = DYContainerDirectionGrid;
  root.alignment = DYAlignmentCenter;
  root.horizontalSpacing = [DYSpacing Fixed:50];
  root.verticalSpacing = [DYSpacing Fixed:10];

  // Create 4 rows of 40pts.
  for (int i = 0; i < 4; i++) {
    auto row = [DYNode newWithView:[[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(40, 40)]];
    row.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [root addChild:row];
  }

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 200, 200));

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(35, 55, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(125, 55, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(35, 105, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(125, 105, 40, 40));

  // Now simulating a resizing event.
  // This size basically converts the grid layout into a vertical row layout.
  root.size = [DYSize W:[DYDimension Fixed:120] H:[DYDimension Fixed:240]];
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(40, 25, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(40, 75, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(40, 125, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(40, 175, 40, 40));
}

- (void)test_NegativeHorizontalSpacing
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:200] H:[DYDimension Fixed:200]];
  root.direction = DYContainerDirectionHorizontal;
  root.alignment = DYAlignmentTopLeft;
  root.horizontalSpacing = [DYSpacing Fixed:-10];

  // Create 4 nodes with size 40x40.
  for (int i = 0; i < 4; i++) {
    auto row = [DYNode newWithView:[[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(40, 40)]];
    row.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [root addChild:row];
  }

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 200, 200));

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(30, 0, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(60, 0, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(90, 0, 40, 40));
}

- (void)test_NegativeVerticalSpacing
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:200] H:[DYDimension Fixed:200]];
  root.direction = DYContainerDirectionVertical;
  root.alignment = DYAlignmentTopLeft;
  root.verticalSpacing = [DYSpacing Fixed:-10];

  // Create 4 nodes with size 40x40.
  for (int i = 0; i < 4; i++) {
    auto row = [DYNode newWithView:[[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(40, 40)]];
    row.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [root addChild:row];
  }

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 200, 200));

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 30, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(0, 60, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(0, 90, 40, 40));
}

- (void)test_DisableView
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:200] H:[DYDimension Fixed:200]];
  root.direction = DYContainerDirectionGrid;
  root.alignment = DYAlignmentCenter;
  root.horizontalSpacing = [DYSpacing Fixed:50];
  root.verticalSpacing = [DYSpacing Fixed:10];

  // Create 4 rows of 40pts.
  for (int i = 0; i < 4; i++) {
    auto row = [DYNode newWithView:[[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(40, 40)]];
    row.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [root addChild:row];
  }

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 200, 200));
  XCTAssertEqual(root.children.count, 4);
  XCTAssertEqual(rootView.subViews.count, 4);
  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(35, 55, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(125, 55, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(35, 105, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(125, 105, 40, 40));

  // Disable the 2nd element.
  [[root.children objectAtIndex:1] setEnable:NO];
  XCTAssertEqual([rootView.subViews objectAtIndex:1].hidden, NO, @"Not hidden until layout pass.");
  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.

  XCTAssertEqual([rootView.subViews objectAtIndex:1].hidden, YES, @"Hidden after layout pass.");

  // After disabling a layer we should still have 4 views and 4 layout nodes. It's just that one is not visible.
  XCTAssertEqual(root.children.count, 4);
  XCTAssertEqual(rootView.subViews.count, 4);

  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(35, 55, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:2].frame, CGRectMake(125, 55, 40, 40));
  DYFrameAssert([rootView.subViews objectAtIndex:3].frame, CGRectMake(80, 105, 40, 40));
}

// This test confirms we can calculate the root size up front.
- (void)test_RootSizeComputingIfNecessary
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  root.direction = DYContainerDirectionVertical;
  root.verticalSpacing = DYSpacing.Evenly;

  // Create 5 rows of 40pts. Evenly distributed
  for (int i = 0; i < 5; i++) {
    auto row = [DYNode newWithView:[DYTestView new]];
    row.size = [DYSize W:[DYDimension Fixed:400.] H:[DYDimension Fixed:40.]];
    [root addChild:row];
  }

  // Success with Fixed Sizes
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Fixed:800]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeMake(800, 800));

  // Success with Auto Sizes
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Auto]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeMake(800, 200));
  root.size = [DYSize W:[DYDimension Auto] H:[DYDimension Fixed:800]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeMake(400, 800));
  root.size = [DYSize W:[DYDimension Auto] H:[DYDimension Auto]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeMake(400, 200));

  // Fails with Grow Sizes
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Grow]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeZero);
  root.size = [DYSize W:[DYDimension Grow] H:[DYDimension Fixed:800]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeZero);
  root.size = [DYSize W:[DYDimension Grow] H:[DYDimension Grow]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeZero);

  // Fails with Percentage Sizes
  root.size = [DYSize W:[DYDimension Fixed:800] H:[DYDimension Percentage:1]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeZero);
  root.size = [DYSize W:[DYDimension Percentage:1] H:[DYDimension Fixed:800]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeZero);
  root.size = [DYSize W:[DYDimension Percentage:1] H:[DYDimension Percentage:1]];
  DYSizeAssert([root rootSizeComputingIfNecessary], CGSizeZero);
}

// This test confirms we can force layout with layoutIfNeeded.
- (void)test_LayoutIfNeeded
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];

  auto childView = [DYTestView new];
  auto child = [DYContainer newWithView:childView];
  [root addChild:child];

  auto grandchildView = [DYTestView new];
  auto grandchild = [DYContainer newWithView:grandchildView];
  [child addChild:grandchild];

  // Set sizes on nodes and confirm not updated on views before any layout performed.
  DYSize *const size100x100 = [DYSize W:[DYDimension Fixed:100] H:[DYDimension Fixed:100]];
  root.size = size100x100;
  child.size = size100x100;
  grandchild.size = size100x100;
  DYFrameAssert(rootView.frame, CGRectZero);
  DYFrameAssert(childView.frame, CGRectZero);
  DYFrameAssert(grandchildView.frame, CGRectZero);

  // Force layout on root and confirm applied to views.
  [root layoutIfNeeded];
  const CGRect rect100x100 = CGRectMake(0, 0, 100, 100);
  DYFrameAssert(rootView.frame, rect100x100);
  DYFrameAssert(childView.frame, rect100x100);
  DYFrameAssert(grandchildView.frame, rect100x100);

  // Update sizes on nodes and confirm not updated on views before any layout performed.
  DYSize *const size10x10 = [DYSize W:[DYDimension Fixed:10] H:[DYDimension Fixed:10]];
  root.size = size10x10;
  child.size = size10x10;
  grandchild.size = size10x10;
  DYFrameAssert(rootView.frame, rect100x100);
  DYFrameAssert(childView.frame, rect100x100);
  DYFrameAssert(grandchildView.frame, rect100x100);

  // Force layout on grandchild and confirm it ends up applying to up to root to apply.
  [grandchild layoutIfNeeded];
  const CGRect rect10x10 = CGRectMake(0, 0, 10, 10);
  DYFrameAssert(rootView.frame, rect10x10);
  DYFrameAssert(childView.frame, rect10x10);
  DYFrameAssert(grandchildView.frame, rect10x10);
}

- (void)test_AddRemoveChild
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];
  // Root always needs to have a known (fixed) size.
  root.size = [DYSize W:[DYDimension Fixed:100] H:[DYDimension Fixed:100]];

  // Add one row initially.
  auto row1View = [[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(100, 25)];
  auto row1 = [DYNode newWithView:row1View];
  row1.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [root addChild:row1];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 100, 100));
  XCTAssertEqual(root.children.count, 1);
  XCTAssertEqual(rootView.subViews.count, 1);
  XCTAssertEqual([rootView.subViews objectAtIndex:0], row1View);
  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 100, 25));

  // Add another row.
  auto row2View = [[DYTestFixedSizeView alloc] initWithSize:CGSizeMake(100, 25)];
  auto row2 = [DYNode newWithView:row2View];
  row2.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [root addChild:row2];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 100, 100));
  XCTAssertEqual(root.children.count, 2);
  XCTAssertEqual(rootView.subViews.count, 2);
  XCTAssertEqual([rootView.subViews objectAtIndex:0], row1View);
  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 100, 25));
  XCTAssertEqual([rootView.subViews objectAtIndex:1], row2View);
  DYFrameAssert([rootView.subViews objectAtIndex:1].frame, CGRectMake(0, 25, 100, 25));

  // Remove the first row
  [root removeChild:row1];

  [root performLayoutPass]; // In the real implementation use setNeedsLayout instead.
  DYFrameAssert(rootView.frame, CGRectMake(0, 0, 100, 100));
  XCTAssertEqual(root.children.count, 1);
  XCTAssertEqual(rootView.subViews.count, 1);
  XCTAssertEqual([rootView.subViews objectAtIndex:0], row2View);
  DYFrameAssert([rootView.subViews objectAtIndex:0].frame, CGRectMake(0, 0, 100, 25));
}

- (void)test_AddNodeToMultipleContainers
{
  auto container1 = [DYContainer newWithView:[DYTestView new]];
  auto container2 = [DYContainer newWithView:[DYTestView new]];
  auto child = [DYNode newWithView:[DYTestView new]];

  // Add child to first container.
  [container1 addChild:child];
  XCTAssertEqual(container1.children.count, 1);
  XCTAssertEqual(container1.children[0], child);
  XCTAssertEqual(container2.children.count, 0);

  // Attempt to add child to second container (shouldn't do anything).
  [container2 addChild:child];
  XCTAssertEqual(container1.children.count, 1);
  XCTAssertEqual(container1.children[0], child);
  XCTAssertEqual(container2.children.count, 0);

  // Remove and then add and should be moved.
  [container1 removeChild:child];
  [container2 addChild:child];
  XCTAssertEqual(container1.children.count, 0);
  XCTAssertEqual(container2.children.count, 1);
  XCTAssertEqual(container2.children[0], child);
}

- (void)test_minDimensionWithAutoSize
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];

  // Testing min only for width
  root.size = [DYSize W:[[DYDimension Auto] withMinValue:100] H:[DYDimension Auto]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertTrue([root.size.width.minValue isEqual:@100]);
  XCTAssertNil(root.size.height.minValue);
  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 100, 0);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  // Testing min only for height
  root.size = [DYSize W:[DYDimension Auto] H:[[DYDimension Auto] withMinValue:200]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertNil(root.size.width.minValue);
  XCTAssertTrue([root.size.height.minValue isEqual:@200]);
  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 0, 200);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  // Testing both width and height set to min
  root.size = [DYSize W:[[DYDimension Auto] withMinValue:100] H:[[DYDimension Auto] withMinValue:200]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertTrue([root.size.width.minValue isEqual:@100]);
  XCTAssertTrue([root.size.height.minValue isEqual:@200]);

  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 100, 200);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }
}

- (void)test_maxDimensionWithAutoSize
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];

  // Testing width max size only
  root.size = [DYSize W:[[DYDimension Auto] withMaxValue:100] H:[DYDimension Auto]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertTrue([root.size.width.maxValue isEqual:@100]);
  XCTAssertNil(root.size.height.maxValue);

  auto childView = [DYTestView new];
  auto childLayer = [DYNode newWithView:childView];
  childLayer.size = [DYSize W:[DYDimension Fixed:500] H:[DYDimension Fixed:500]];
  [root addChild:childLayer];

  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 100, 500);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  // Testing height max size only
  root.size = [DYSize W:[DYDimension Auto] H:[[DYDimension Auto] withMaxValue:200]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertNil(root.size.width.maxValue);
  XCTAssertTrue([root.size.height.maxValue isEqual:@200]);

  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 500, 200);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  // Testing root max values for both width and height
  root.size = [DYSize W:[[DYDimension Auto] withMaxValue:100] H:[[DYDimension Auto] withMaxValue:200]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertTrue([root.size.width.maxValue isEqual:@100]);
  XCTAssertTrue([root.size.height.maxValue isEqual:@200]);

  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 100, 200);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }
}

- (void)test_minMaxDimensionWithAutoSize
{
  auto rootView = [DYTestView new];
  auto root = [DYContainer newWithView:rootView];

  // Test min and max on width
  root.size = [DYSize W:[[[DYDimension Auto] withMinValue:100] withMaxValue:200] H:[DYDimension Auto]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertTrue([root.size.width.minValue isEqual:@100]);
  XCTAssertTrue([root.size.width.maxValue isEqual:@200]);

  auto childView = [DYTestView new];
  auto childLayer = [DYNode newWithView:childView];
  childLayer.size = [DYSize W:[DYDimension Fixed:500] H:[DYDimension Fixed:500]];
  [root addChild:childLayer];

  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 200, 500);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  childLayer.size = [DYSize W:[DYDimension Fixed:50] H:[DYDimension Fixed:500]];
  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 100, 500);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  // Test min and max on height

  root.size = [DYSize W:DYDimension.Auto H:[[[DYDimension Auto] withMinValue:100] withMaxValue:200]];
  XCTAssertTrue(root.size.width.isAuto);
  XCTAssertTrue(root.size.height.isAuto);
  XCTAssertTrue([root.size.height.minValue isEqual:@100]);
  XCTAssertTrue([root.size.height.maxValue isEqual:@200]);

  childLayer.size = [DYSize W:[DYDimension Fixed:500] H:[DYDimension Fixed:500]];

  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 500, 200);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }

  childLayer.size = [DYSize W:[DYDimension Fixed:500] H:[DYDimension Fixed:50]];
  [root performLayoutPass];
  {
    const CGRect expectedFrame = CGRectMake(0, 0, 500, 100);
    DYFrameAssert(rootView.frame, expectedFrame);
    DYFrameAssert(root.computedFrame, expectedFrame);
  }
}

- (void)testDimensionMinMaxEquality
{
  DYDimension *autoDim = [DYDimension Auto];
  DYDimension *autoDimWithMax = [[DYDimension Auto] withMaxValue:100];
  DYDimension *autoDimWithMin = [[DYDimension Auto] withMinValue:200];

  XCTAssertFalse([autoDim isEqual:autoDimWithMax]);
  XCTAssertFalse([autoDim isEqual:autoDimWithMin]);
  XCTAssertFalse([autoDimWithMax isEqual:autoDimWithMin]);
  XCTAssertTrue([autoDimWithMax isEqual:[[DYDimension Auto] withMaxValue:100]]);
  XCTAssertTrue([autoDimWithMin isEqual:[[DYDimension Auto] withMinValue:200]]);
}

@end
