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

#import <diamond/foundation/geometry.h>
#import <diamond/foundation/types.h>

using namespace diamond::engine;

@interface EngineGeometryTests : XCTestCase

@end

@implementation EngineGeometryTests

#pragma mark - rectangleContainsPoint

- (void)testPointInsideRect {
  const Rectangle rect = deRectangleMake(10, 10, 100, 100);
  const diamond::engine::Point point = dePointMake(40, 90);
  XCTAssertTrue(rectangleContainsPoint(rect, point));
}

- (void)testPointInsideRectAtEdge {
  const Rectangle rect = deRectangleMake(10, 10, 100, 100);
  const diamond::engine::Point point = dePointMake(110, 110);
  XCTAssertTrue(rectangleContainsPoint(rect, point));
}

- (void)testPointNotInsideRect {
  const Rectangle rect = deRectangleMake(10, 10, 100, 100);
  const diamond::engine::Point point = dePointMake(9.9, 90);
  XCTAssertFalse(rectangleContainsPoint(rect, point));
}

- (void)testPointNotInsideRectRightSide {
  const Rectangle rect = deRectangleMake(10, 10, 100, 100);
  const diamond::engine::Point point = dePointMake(111, 111);
  XCTAssertFalse(rectangleContainsPoint(rect, point));
}

- (void)testPointInsideNegativeValues {
  const Rectangle rect = deRectangleMake(-100, -100, 100, 100);
  const diamond::engine::Point point = dePointMake(-1, -1);
  XCTAssertTrue(rectangleContainsPoint(rect, point));
}

- (void)testPointInsideEmptyRect {
  const Rectangle rect = deRectangleMake(0, 0, 0, 0);
  const diamond::engine::Point point = dePointMake(0, 0);
  XCTAssertFalse(rectangleContainsPoint(rect, point));

  // Even if it has width or height but missing the other component should still
  // be an empty rect.
  const Rectangle rect2 = deRectangleMake(0, 0, 10, 0);
  XCTAssertFalse(rectangleContainsPoint(rect2, point));
}

- (void)testPointInsideInfRect {
  const Rectangle rect = deRectangleMake(0, 0, INFINITY, INFINITY);
  const diamond::engine::Point point = dePointMake(300, 1234);
  XCTAssertTrue(rectangleContainsPoint(rect, point));
}

#pragma mark - rectanglesIntersect

- (void)testEqualRectangleIntersect {
  const Rectangle rect = deRectangleMake(10, 10, 100, 100);
  XCTAssertTrue(rectanglesIntersect(rect, rect));
}

- (void)testRectangleIntersect {
  const Rectangle rect1 = deRectangleMake(10, 10, 100, 100);
  const Rectangle rect2 = deRectangleMake(75, 90, 50, 50);
  XCTAssertTrue(rectanglesIntersect(rect1, rect2));

  // Swapping the order should still produce the same result
  XCTAssertTrue(rectanglesIntersect(rect2, rect1));
}

- (void)testRectangleIntersectEdge {
  const Rectangle rect1 = deRectangleMake(10, 10, 100, 100);
  const Rectangle rect2 = deRectangleMake(110, 110, 50, 50);
  XCTAssertTrue(rectanglesIntersect(rect1, rect2));

  // Swapping the order should still produce the same result
  XCTAssertTrue(rectanglesIntersect(rect2, rect1));
}

- (void)testRectangleDontIntersect {
  const Rectangle rect1 = deRectangleMake(10, 10, 100, 100);
  const Rectangle rect2 = deRectangleMake(10, 120, 50, 50);
  XCTAssertFalse(rectanglesIntersect(rect1, rect2));

  // Swapping the order should still produce the same result
  XCTAssertFalse(rectanglesIntersect(rect2, rect1));
}

- (void)testRectangleNegativeValues {
  const Rectangle rect1 = deRectangleMake(-100, -100, 100, 100);
  const Rectangle rect2 = deRectangleMake(-1, -1, 50, 50);
  XCTAssertTrue(rectanglesIntersect(rect1, rect2));

  // Swapping the order should still produce the same result
  XCTAssertTrue(rectanglesIntersect(rect2, rect1));
}

- (void)testRectangleIntersectEmptyRectangles {
  const Rectangle rect1 = {};
  const Rectangle rect2 = {};
  XCTAssertTrue(rectanglesIntersect(rect1, rect2));

  // Swapping the order should still produce the same result
  XCTAssertTrue(rectanglesIntersect(rect2, rect1));
}

- (void)testRectangleIntersectInf {
  const Rectangle rect1 = deRectangleMake(0, 0, INFINITY, INFINITY);
  XCTAssertTrue(rectanglesIntersect(rect1, rect1));
}

@end
