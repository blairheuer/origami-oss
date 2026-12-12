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

#include "../Engine/renderer/occlusion_culling.h"

#import <XCTest/XCTest.h>

using namespace diamond::engine::renderer;

#pragma mark - Inscribed Bounds Calculation Tests

@interface InscribedBoundsTest : XCTestCase
@end

@implementation InscribedBoundsTest

- (void)testUniformCornerRadius {
  // 100x100 rect with 10px corner radius on all corners
  // Inscribed bounds should be 80x80 centered
  BoundsRect bounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(bounds, 10, 10, 10, 10);

  XCTAssertEqual(inscribed.left, 110);
  XCTAssertEqual(inscribed.top, 110);
  XCTAssertEqual(inscribed.right, 190);
  XCTAssertEqual(inscribed.bottom, 190);
  XCTAssertEqual(inscribed.width(), 80);
  XCTAssertEqual(inscribed.height(), 80);
}

- (void)testAsymmetricCornerRadius_TopLeftOnly {
  // 100x100 rect with only top-left corner = 20
  // leftInset = max(20, 0) = 20
  // topInset = max(20, 0) = 20
  // rightInset = max(0, 0) = 0
  // bottomInset = max(0, 0) = 0
  BoundsRect bounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(bounds, 20, 0, 0, 0);

  XCTAssertEqual(inscribed.left, 120);
  XCTAssertEqual(inscribed.top, 120);
  XCTAssertEqual(inscribed.right, 200);
  XCTAssertEqual(inscribed.bottom, 200);
  XCTAssertEqual(inscribed.width(), 80);
  XCTAssertEqual(inscribed.height(), 80);
}

- (void)testAsymmetricCornerRadius_DiagonalCorners {
  // top-left = 15, bottom-right = 25
  // leftInset = max(15, 0) = 15
  // topInset = max(15, 0) = 15
  // rightInset = max(0, 25) = 25
  // bottomInset = max(0, 25) = 25
  BoundsRect bounds = BoundsRect::fromPositionSize(0, 0, 100, 100);
  auto inscribed = getInscribedBounds(bounds, 15, 0, 0, 25);

  XCTAssertEqual(inscribed.left, 15);
  XCTAssertEqual(inscribed.top, 15);
  XCTAssertEqual(inscribed.right, 75);
  XCTAssertEqual(inscribed.bottom, 75);
}

- (void)testAsymmetricCornerRadius_TopCornersLarger {
  // top-left = 20, top-right = 30, bottom-left = 5, bottom-right = 10
  // leftInset = max(20, 5) = 20
  // topInset = max(20, 30) = 30
  // rightInset = max(30, 10) = 30
  // bottomInset = max(5, 10) = 10
  BoundsRect bounds = BoundsRect::fromPositionSize(0, 0, 200, 200);
  auto inscribed = getInscribedBounds(bounds, 20, 30, 5, 10);

  XCTAssertEqual(inscribed.left, 20);
  XCTAssertEqual(inscribed.top, 30);
  XCTAssertEqual(inscribed.right, 170);
  XCTAssertEqual(inscribed.bottom, 190);
}

- (void)testZeroCornerRadius {
  // No corner radius - inscribed bounds should match original
  BoundsRect bounds = BoundsRect::fromPositionSize(50, 50, 200, 200);
  auto inscribed = getInscribedBounds(bounds, 0, 0, 0, 0);

  XCTAssertEqual(inscribed.left, bounds.left);
  XCTAssertEqual(inscribed.top, bounds.top);
  XCTAssertEqual(inscribed.right, bounds.right);
  XCTAssertEqual(inscribed.bottom, bounds.bottom);
}

- (void)testLargeCornerRadius {
  // Corner radius = 40 on 100x100 rect
  // Inscribed bounds = 20x20
  BoundsRect bounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(bounds, 40, 40, 40, 40);

  XCTAssertEqual(inscribed.left, 140);
  XCTAssertEqual(inscribed.top, 140);
  XCTAssertEqual(inscribed.right, 160);
  XCTAssertEqual(inscribed.bottom, 160);
  XCTAssertEqual(inscribed.width(), 20);
  XCTAssertEqual(inscribed.height(), 20);
}

- (void)testCornerRadiusEqualToHalfSize {
  // Corner radius = 50 on 100x100 rect (fully rounded / pill shape)
  // Inscribed bounds collapses to a point
  BoundsRect bounds = BoundsRect::fromPositionSize(0, 0, 100, 100);
  auto inscribed = getInscribedBounds(bounds, 50, 50, 50, 50);

  XCTAssertEqual(inscribed.width(), 0);
  XCTAssertEqual(inscribed.height(), 0);
}

@end

#pragma mark - Corner Radius Occlusion Integration Tests

@interface CornerRadiusOcclusionTest : XCTestCase
@end

@implementation CornerRadiusOcclusionTest

- (void)testUniformCornerRadius_TargetWithinInscribedBounds {
  // Test Case 1: Uniform Corner Radius Occlusion
  // Occluder: 100x100 at (100, 100), corner radius 10 on all corners
  // Target: 60x60 at (120, 120) - centered within 80x80 inscribed bounds
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 10, 10, 10, 10);
  tracker.addOpaqueRegion(inscribed);

  BoundsRect target = BoundsRect::fromPositionSize(120, 120, 60, 60);
  XCTAssertTrue(
      tracker.isFullyOccluded(target),
      @"Target within inscribed bounds should be fully occluded");
}

- (void)testUniformCornerRadius_TargetExactlyMatchesInscribedBounds {
  // Target exactly matches the inscribed bounds
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 10, 10, 10, 10);
  tracker.addOpaqueRegion(inscribed);

  // Inscribed bounds: (110, 110) to (190, 190) = 80x80
  BoundsRect target = BoundsRect::fromPositionSize(110, 110, 80, 80);
  XCTAssertTrue(
      tracker.isFullyOccluded(target),
      @"Target matching inscribed bounds exactly should be fully occluded");
}

- (void)testAsymmetricCornerRadius_TargetInSafeArea {
  // Test Case 2: Asymmetric Corner Radius Occlusion
  // Occluder: 100x100 at (100, 100), only top-left corner = 20
  // Target: 40x40 at (150, 150) - in bottom-right quadrant (safe area)
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 20, 0, 0, 0);
  // inscribed: (120, 120) to (200, 200)
  tracker.addOpaqueRegion(inscribed);

  BoundsRect target = BoundsRect::fromPositionSize(150, 150, 40, 40);
  XCTAssertTrue(
      tracker.isFullyOccluded(target),
      @"Target in bottom-right of asymmetrically rounded rect should be occluded");
}

- (void)testAsymmetricCornerRadius_TargetNearRoundedCorner {
  // Target near the top-left corner (where radius = 20)
  // Should NOT be occluded because it's outside inscribed bounds
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 20, 0, 0, 0);
  // inscribed: (120, 120) to (200, 200)
  tracker.addOpaqueRegion(inscribed);

  // Target at (105, 105) is within occluder bounds but outside inscribed bounds
  BoundsRect target = BoundsRect::fromPositionSize(105, 105, 10, 10);
  XCTAssertFalse(
      tracker.isFullyOccluded(target),
      @"Target near rounded corner should NOT be occluded");
}

- (void)testLayerNearRoundedCorner_NoCulling {
  // Test Case 3: Layer Near Rounded Corner (No Culling)
  // Occluder: 100x100 at (100, 100), corner radius 30 on all corners
  // Target: 20x20 at (105, 105) - near top-left corner
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 30, 30, 30, 30);
  // inscribed: (130, 130) to (170, 170) = 40x40
  tracker.addOpaqueRegion(inscribed);

  BoundsRect target = BoundsRect::fromPositionSize(105, 105, 20, 20);
  XCTAssertFalse(
      tracker.isFullyOccluded(target),
      @"Target near rounded corner should NOT be occluded (corner cutout area)");
}

- (void)testLayerNearRoundedCorner_AllCorners {
  // Verify all four corners are excluded from occlusion
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 20, 20, 20, 20);
  // inscribed: (120, 120) to (180, 180) = 60x60
  tracker.addOpaqueRegion(inscribed);

  // Top-left corner area
  BoundsRect topLeft = BoundsRect::fromPositionSize(100, 100, 15, 15);
  XCTAssertFalse(
      tracker.isFullyOccluded(topLeft),
      @"Target near top-left corner should NOT be occluded");

  // Top-right corner area
  BoundsRect topRight = BoundsRect::fromPositionSize(185, 100, 15, 15);
  XCTAssertFalse(
      tracker.isFullyOccluded(topRight),
      @"Target near top-right corner should NOT be occluded");

  // Bottom-left corner area
  BoundsRect bottomLeft = BoundsRect::fromPositionSize(100, 185, 15, 15);
  XCTAssertFalse(
      tracker.isFullyOccluded(bottomLeft),
      @"Target near bottom-left corner should NOT be occluded");

  // Bottom-right corner area
  BoundsRect bottomRight = BoundsRect::fromPositionSize(185, 185, 15, 15);
  XCTAssertFalse(
      tracker.isFullyOccluded(bottomRight),
      @"Target near bottom-right corner should NOT be occluded");
}

- (void)testLargeCornerRadius_ReducesOcclusionArea {
  // Test Case 4: Large Corner Radius Reduces Occlusion Area
  // Occluder: 100x100 at (100, 100), corner radius 40 (inscribed = 20x20)
  // Target: 30x30 at (135, 135) - larger than inscribed bounds
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 40, 40, 40, 40);
  // inscribed: (140, 140) to (160, 160) = 20x20
  tracker.addOpaqueRegion(inscribed);

  BoundsRect target = BoundsRect::fromPositionSize(135, 135, 30, 30);
  XCTAssertFalse(
      tracker.isFullyOccluded(target),
      @"Target larger than inscribed bounds should NOT be occluded");
}

- (void)testLargeCornerRadius_SmallTargetStillOccluded {
  // A small target that fits within the reduced inscribed bounds
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 40, 40, 40, 40);
  // inscribed: (140, 140) to (160, 160) = 20x20
  tracker.addOpaqueRegion(inscribed);

  BoundsRect target = BoundsRect::fromPositionSize(145, 145, 10, 10);
  XCTAssertTrue(
      tracker.isFullyOccluded(target),
      @"Small target within reduced inscribed bounds should be occluded");
}

- (void)testTargetPartiallyOutsideInscribedBounds {
  // Target overlaps inscribed bounds but extends beyond it
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(100, 100, 100, 100);
  auto inscribed = getInscribedBounds(occluderBounds, 10, 10, 10, 10);
  // inscribed: (110, 110) to (190, 190) = 80x80
  tracker.addOpaqueRegion(inscribed);

  // Target extends 5px beyond inscribed bounds on right and bottom
  BoundsRect target = BoundsRect::fromPositionSize(150, 150, 45, 45);
  XCTAssertFalse(
      tracker.isFullyOccluded(target),
      @"Target extending beyond inscribed bounds should NOT be occluded");
}

- (void)testMultipleRoundedOccludersCoveringTarget {
  // Two rounded occluders whose inscribed bounds together cover a target
  OcclusionTracker tracker;

  // Left occluder: 80x100 at (0, 0), corner radius 5
  BoundsRect leftBounds = BoundsRect::fromPositionSize(0, 0, 80, 100);
  auto leftInscribed = getInscribedBounds(leftBounds, 5, 5, 5, 5);
  // inscribed: (5, 5) to (75, 95)
  tracker.addOpaqueRegion(leftInscribed);

  // Right occluder: 80x100 at (70, 0), corner radius 5
  BoundsRect rightBounds = BoundsRect::fromPositionSize(70, 0, 80, 100);
  auto rightInscribed = getInscribedBounds(rightBounds, 5, 5, 5, 5);
  // inscribed: (75, 5) to (145, 95)
  tracker.addOpaqueRegion(rightInscribed);

  // Target in the center, covered by both inscribed regions
  BoundsRect target = BoundsRect::fromPositionSize(20, 20, 100, 60);
  XCTAssertTrue(
      tracker.isFullyOccluded(target),
      @"Target covered by multiple rounded occluders' inscribed bounds should be occluded");
}

- (void)testZeroCornerRadius_BehavesLikeSharpCorners {
  // Zero corner radius should produce inscribed bounds equal to original bounds
  OcclusionTracker tracker;

  BoundsRect occluderBounds = BoundsRect::fromPositionSize(0, 0, 200, 200);
  auto inscribed = getInscribedBounds(occluderBounds, 0, 0, 0, 0);
  tracker.addOpaqueRegion(inscribed);

  BoundsRect target = BoundsRect::fromPositionSize(10, 10, 180, 180);
  XCTAssertTrue(
      tracker.isFullyOccluded(target),
      @"Zero corner radius should occlude identically to a sharp-cornered rect");
}

@end
