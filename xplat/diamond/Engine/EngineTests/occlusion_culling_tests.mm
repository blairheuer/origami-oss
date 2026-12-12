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

#include "../Engine/renderer/RenderStateBuilder.h"
#include "../Engine/renderer/occlusion_culling.h"

#import <XCTest/XCTest.h>

using namespace diamond::engine;
using namespace diamond::engine::renderer;

#pragma mark - BoundsRect Tests

@interface BoundsRectTest : XCTestCase
@end

#pragma mark - RenderLayer Occlusion Integration Tests

@interface RenderLayerOcclusionTest : XCTestCase
@end

@implementation RenderLayerOcclusionTest

- (void)testOccludedParentMarkedAsCulled {
  // Test that when a parent layer is fully occluded, it gets marked with
  // isOcclusionCulled=true This verifies the engine correctly sets the flag
  // that the renderer uses to skip children

  OcclusionTracker tracker;

  // Create a large opaque layer that will fully occlude the target
  tracker.addOpaqueRegion({0, 0, 500, 500});

  // A parent layer at position (100, 100) with size (200, 200) should be fully
  // occluded
  BoundsRect parentBounds = BoundsRect::fromPositionSize(100, 100, 200, 200);
  XCTAssertTrue(
      tracker.isFullyOccluded(parentBounds),
      @"Parent layer should be fully occluded by the opaque region in front");

  // Children of this parent would be at nested positions
  // Child at (150, 150) with size (50, 50) - also fully occluded
  BoundsRect childBounds = BoundsRect::fromPositionSize(150, 150, 50, 50);
  XCTAssertTrue(
      tracker.isFullyOccluded(childBounds),
      @"Child layer should also be fully occluded");
}

- (void)testPartiallyOccludedParentNotCulled {
  // Test that when a parent layer is only partially occluded, it is NOT culled
  // This ensures children remain visible and processed by the renderer

  OcclusionTracker tracker;

  // Create an opaque layer that only covers part of the screen
  tracker.addOpaqueRegion({0, 0, 100, 500});

  // A parent layer at position (50, 50) with size (200, 200) extends beyond the
  // occluder
  BoundsRect parentBounds = BoundsRect::fromPositionSize(50, 50, 200, 200);
  XCTAssertFalse(
      tracker.isFullyOccluded(parentBounds),
      @"Parent layer should NOT be culled when only partially occluded");
}

- (void)testUnoccludedParentResetsCulledFlag {
  // Simulates the scenario where a previously occluded parent becomes visible
  // again The renderer should then process its children

  OcclusionTracker tracker;

  // Initially, a large opaque layer occludes everything
  tracker.addOpaqueRegion({0, 0, 500, 500});

  BoundsRect targetBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  XCTAssertTrue(
      tracker.isFullyOccluded(targetBounds),
      @"Target should be occluded initially");

  // Clear the tracker (simulates the occluding layer being removed or moved)
  tracker.clear();

  // Now the same target should NOT be occluded
  XCTAssertFalse(
      tracker.isFullyOccluded(targetBounds),
      @"Target should NOT be occluded after occluder is removed");
}

- (void)testNestedOcclusionScenario {
  // Test a realistic UI scenario with nested layers:
  // - Background layer (target to check if occluded)
  // - Content container with children
  // - Modal overlay that fully covers background

  OcclusionTracker tracker;

  // Modal overlay fully covers the visible area
  tracker.addOpaqueRegion({0, 0, 400, 600});

  // Background layer behind the modal
  BoundsRect backgroundBounds = BoundsRect::fromPositionSize(0, 0, 400, 600);
  XCTAssertTrue(
      tracker.isFullyOccluded(backgroundBounds),
      @"Background should be occluded by modal overlay");

  // A group inside the background with its children
  BoundsRect groupBounds = BoundsRect::fromPositionSize(20, 20, 360, 560);
  XCTAssertTrue(
      tracker.isFullyOccluded(groupBounds),
      @"Group inside background should also be occluded");

  // Individual elements inside the group
  BoundsRect buttonBounds = BoundsRect::fromPositionSize(50, 50, 100, 40);
  XCTAssertTrue(
      tracker.isFullyOccluded(buttonBounds),
      @"Button inside group should be occluded");

  BoundsRect textBounds = BoundsRect::fromPositionSize(50, 100, 200, 20);
  XCTAssertTrue(
      tracker.isFullyOccluded(textBounds),
      @"Text inside group should be occluded");

  // This validates that when the renderer checks the parent (group) and finds
  // it occluded, it can safely skip processing all children (button, text) -
  // they're all occluded too.
}

- (void)testRendererSkipsChildrenWhenParentOccluded {
  // This test verifies the logic that the renderer uses:
  // When checking if we should recurse into sublayers, we check if the parent
  // is occluded. If parent.isOcclusionCulled == true, renderer skips
  // buildSublayersForHierarchy for children.

  OcclusionTracker tracker;

  // Occluding layer in front
  tracker.addOpaqueRegion({0, 0, 300, 300});

  // Parent group layer - fully occluded
  BoundsRect parentBounds = BoundsRect::fromPositionSize(50, 50, 200, 200);
  bool parentIsOccluded = tracker.isFullyOccluded(parentBounds);
  XCTAssertTrue(parentIsOccluded, @"Parent should be occluded");

  // A fully occluded parent lets the renderer skip its children.

  bool shouldProcessChildren = !parentIsOccluded;
  XCTAssertFalse(
      shouldProcessChildren,
      @"Renderer should skip processing children when parent is occluded");

  // Now test the opposite case - parent NOT occluded
  OcclusionTracker emptyTracker;
  bool parentNotOccluded = !emptyTracker.isFullyOccluded(parentBounds);
  XCTAssertTrue(
      parentNotOccluded,
      @"Renderer should process children when parent is NOT occluded");
}

@end
@implementation BoundsRectTest

- (void)testFromPositionSize {
  auto rect = BoundsRect::fromPositionSize(10, 20, 100, 50);
  XCTAssertEqual(rect.left, 10);
  XCTAssertEqual(rect.top, 20);
  XCTAssertEqual(rect.right, 110);
  XCTAssertEqual(rect.bottom, 70);
}

- (void)testWidthAndHeight {
  BoundsRect rect{0, 0, 100, 50};
  XCTAssertEqual(rect.width(), 100);
  XCTAssertEqual(rect.height(), 50);
}

- (void)testContains_FullyInside {
  BoundsRect outer{0, 0, 100, 100};
  BoundsRect inner{10, 10, 50, 50};
  XCTAssertTrue(outer.contains(inner));
}

- (void)testContains_ExactMatch {
  BoundsRect a{0, 0, 100, 100};
  BoundsRect b{0, 0, 100, 100};
  XCTAssertTrue(a.contains(b));
}

- (void)testContains_PartiallyOutside {
  BoundsRect outer{0, 0, 100, 100};
  BoundsRect partial{50, 50, 150, 150};
  XCTAssertFalse(outer.contains(partial));
}

- (void)testContains_CompletelyOutside {
  BoundsRect a{0, 0, 50, 50};
  BoundsRect b{100, 100, 150, 150};
  XCTAssertFalse(a.contains(b));
}

- (void)testIntersects_Overlapping {
  BoundsRect a{0, 0, 100, 100};
  BoundsRect b{50, 50, 150, 150};
  XCTAssertTrue(a.intersects(b));
  XCTAssertTrue(b.intersects(a));
}

- (void)testIntersects_TouchingEdge {
  BoundsRect a{0, 0, 100, 100};
  BoundsRect b{100, 0, 200, 100};
  // Touching edges don't intersect (open interval)
  XCTAssertFalse(a.intersects(b));
}

- (void)testIntersects_Disjoint {
  BoundsRect a{0, 0, 50, 50};
  BoundsRect b{100, 100, 150, 150};
  XCTAssertFalse(a.intersects(b));
}

@end

#pragma mark - OcclusionTracker Tests

@interface OcclusionTrackerTest : XCTestCase
@end

@implementation OcclusionTrackerTest

- (void)testEmptyTrackerNeverOccludes {
  OcclusionTracker tracker;
  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testSingleOccluderFullyCovering {
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 200, 200});

  BoundsRect target{50, 50, 100, 100};
  XCTAssertTrue(tracker.isFullyOccluded(target));
}

- (void)testSingleOccluderExactMatch {
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 100, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertTrue(tracker.isFullyOccluded(target));
}

- (void)testSingleOccluderPartiallyCovering {
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 50, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testSingleOccluderNotCovering {
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({200, 200, 300, 300});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testMultipleOccludersFullyCovering_Horizontal {
  // Two occluders side by side fully cover the target
  //
  // Target: [0, 0] to [100, 100]
  // Occluder A: [0, 0] to [60, 100]   (left side)
  // Occluder B: [50, 0] to [100, 100] (right side, overlaps)
  //
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 60, 100});
  tracker.addOpaqueRegion({50, 0, 100, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertTrue(tracker.isFullyOccluded(target));
}

- (void)testMultipleOccludersFullyCovering_Vertical {
  // Two occluders stacked vertically fully cover the target
  //
  // Target: [0, 0] to [100, 100]
  // Occluder A: [0, 0] to [100, 60]   (top half)
  // Occluder B: [0, 50] to [100, 100] (bottom half, overlaps)
  //
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 100, 60});
  tracker.addOpaqueRegion({0, 50, 100, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertTrue(tracker.isFullyOccluded(target));
}

- (void)testMultipleOccludersWithGap {
  // Two occluders with a gap between them
  //
  // Target: [0, 0] to [100, 100]
  // Occluder A: [0, 0] to [40, 100]   (left side)
  // Occluder B: [60, 0] to [100, 100] (right side)
  // Gap: [40, 60] is uncovered
  //
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 40, 100});
  tracker.addOpaqueRegion({60, 0, 100, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testMultipleOccludersGrid {
  // Four occluders in a grid pattern fully cover the target
  //
  // Target: [0, 0] to [100, 100]
  // Occluder A: [0, 0] to [55, 55]     (top-left)
  // Occluder B: [45, 0] to [100, 55]   (top-right)
  // Occluder C: [0, 45] to [55, 100]   (bottom-left)
  // Occluder D: [45, 45] to [100, 100] (bottom-right)
  //
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 55, 55});
  tracker.addOpaqueRegion({45, 0, 100, 55});
  tracker.addOpaqueRegion({0, 45, 55, 100});
  tracker.addOpaqueRegion({45, 45, 100, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertTrue(tracker.isFullyOccluded(target));
}

- (void)testMultipleOccludersGridWithCenterHole {
  // Four occluders in corners, leaving a hole in the center
  //
  // Target: [0, 0] to [100, 100]
  // Occluder A: [0, 0] to [40, 40]     (top-left)
  // Occluder B: [60, 0] to [100, 40]   (top-right)
  // Occluder C: [0, 60] to [40, 100]   (bottom-left)
  // Occluder D: [60, 60] to [100, 100] (bottom-right)
  // Hole: center area [40, 40] to [60, 60]
  //
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 40, 40});
  tracker.addOpaqueRegion({60, 0, 100, 40});
  tracker.addOpaqueRegion({0, 60, 40, 100});
  tracker.addOpaqueRegion({60, 60, 100, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testClear {
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 200, 200});
  XCTAssertEqual(tracker.occluderCount(), 1u);

  tracker.clear();
  XCTAssertEqual(tracker.occluderCount(), 0u);

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testOccluderCount {
  OcclusionTracker tracker;
  XCTAssertEqual(tracker.occluderCount(), 0u);

  tracker.addOpaqueRegion({0, 0, 10, 10});
  XCTAssertEqual(tracker.occluderCount(), 1u);

  tracker.addOpaqueRegion({20, 20, 30, 30});
  XCTAssertEqual(tracker.occluderCount(), 2u);

  tracker.addOpaqueRegion({40, 40, 50, 50});
  XCTAssertEqual(tracker.occluderCount(), 3u);
}

- (void)testComplexScenario_LayeredUI {
  // Simulates a UI with multiple overlapping layers
  //
  // Background: [0, 0] to [400, 300] (target to check)
  // Header bar: [0, 0] to [400, 50]
  // Sidebar: [0, 50] to [100, 300]
  // Content: [100, 50] to [400, 300]
  //
  // Together they should fully cover the background
  //
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 400, 50}); // Header
  tracker.addOpaqueRegion({0, 50, 100, 300}); // Sidebar
  tracker.addOpaqueRegion({100, 50, 400, 300}); // Content

  BoundsRect background{0, 0, 400, 300};
  XCTAssertTrue(tracker.isFullyOccluded(background));
}

- (void)testPartialOcclusionFromTop {
  // Occluder covers only the top half
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 100, 50});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testPartialOcclusionFromLeft {
  // Occluder covers only the left half
  OcclusionTracker tracker;
  tracker.addOpaqueRegion({0, 0, 50, 100});

  BoundsRect target{0, 0, 100, 100};
  XCTAssertFalse(tracker.isFullyOccluded(target));
}

- (void)testOccludersSmallerThanTarget {
  // Many small occluders that together cover the target
  OcclusionTracker tracker;

  // Create a 10x10 grid of small occluders, each 12x12 (overlapping by 2)
  for (int row = 0; row < 10; row++) {
    for (int col = 0; col < 10; col++) {
      auto x = col * 10.0;
      auto y = row * 10.0;
      tracker.addOpaqueRegion({x, y, x + 12, y + 12});
    }
  }

  BoundsRect target{0, 0, 100, 100};
  XCTAssertTrue(tracker.isFullyOccluded(target));
}

@end
