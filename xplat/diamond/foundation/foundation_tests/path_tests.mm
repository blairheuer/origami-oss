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
#import <diamond/foundation/path.h>
#import <diamond/foundation/path_builder.h>
#import <diamond/foundation/types.h>

using namespace diamond::engine;

@interface PathTests : XCTestCase

@end

@implementation PathTests

- (void)testEmptyPathSize {
  const Path path;
  const auto box = path.boundingBox();
  XCTAssertTrue(rectangleIsEmpty(box));
}

- (void)testPathWithoutLinesSize {
  const Path path = PathBuilder()
                        .moveTo({0.0, 0.0})
                        .moveTo({10.0, 0.0})
                        .moveTo({0.0, 10.0})
                        .moveTo({-40.0, 30.0})
                        .close()
                        .build();

  const Rectangle expectedBox = deRectangleMake(-40., 30., 0., 0.);
  const auto box = path.boundingBox();
  XCTAssertTrue(rectangleIsEmpty(box));
  XCTAssertEqual(box, expectedBox);
}

- (void)testCircleSize {
  const Path path = PathBuilder().circle({0.0, 0.0}, 35.0).build();

  const Rectangle expectedBox = deRectangleMake(-35., -35., 70., 70.);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testEllipseSize {
  const auto size = deSizeMake(50.0, 30.0);
  const Path path = PathBuilder().ellipse({0.0, 0.0}, size * 0.5).build();

  const Rectangle expectedBox = deRectangleMake(-25., -15., 50., 30.);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testPentagonSize {
  Path path = PathBuilder()
                  .moveTo({240.74, 0.0})
                  .lineTo({282.35, 28.75})
                  .lineTo({266.45, 75.27})
                  .lineTo({215.03, 75.27})
                  .lineTo({199.13, 28.75})
                  .lineTo({240.74, 0.0})
                  .close()
                  .build(0);

  const Rectangle expectedBox =
      deRectangleMake(199.13, 0, 83.220000000000027, 75.269999999999996);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testLineSize {
  Path path =
      PathBuilder().moveTo({110.50, 70.01}).lineTo({329.50, 23.99}).build(0);

  const Rectangle expectedBox =
      deRectangleMake(110.5, 23.99, 219.0, 46.02000000000001);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testBezierLineSize {
  Path path =
      PathBuilder()
          .moveTo({-3882.67, -3079.53})
          .curveTo(
              {-3923.51, -3211.02}, {-3895.70, -3237.21}, {-3799.24, -3158.10})
          .curveTo(
              {-3702.77, -3078.99}, {-3671.70, -3073.68}, {-3706.01, -3142.16})
          .build(0);

  const Rectangle expectedBox = deRectangleMake(
      -3895.8266333007814,
      -3171.9522656250001,
      189.81663330078118,
      92.422265624999909);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testPentagramSize {
  Path path = PathBuilder()
                  .moveTo({0.0, 106.0})
                  .lineTo({83.24, 0.0})
                  .lineTo({114.9, 127.08})
                  .lineTo({0., 0.})
                  .lineTo({166.5, 39.56})
                  .lineTo({0.00, 106.0})
                  .close()
                  .build(0);

  // Sketch gives the exact same bounding box.
  const Rectangle expectedBox = deRectangleMake(0., 0., 166.5, 127.08);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testStarSize {
  Path path = PathBuilder()
                  .moveTo({368.34, 78.69})
                  .lineTo({335.91, 94.90})
                  .lineTo({342.11, 60.57})
                  .lineTo({315.87, 36.25})
                  .lineTo({352.12, 31.24})
                  .lineTo({368.34, 0.})
                  .lineTo({384.55, 31.24})
                  .lineTo({420.80, 36.25})
                  .lineTo({394.57, 60.57})
                  .lineTo({400.76, 94.9})
                  .lineTo({368.34, 78.69})
                  .close()
                  .build(0);

  // Sketch size [110.32, 104.92]
  const Rectangle expectedBox =
      deRectangleMake(315.87, 0., 104.93, 94.90000000000001);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testBezierShapeSize {
  Path path = PathBuilder()
                  .moveTo({49.24, -0.})
                  .curveTo({49.24, 28.84}, {65.66, 46.52}, {98.49, 53.06})
                  .curveTo({131.32, 59.59}, {131.32, 89.73}, {98.49, 143.48})
                  .curveTo({67.72, 83.20}, {52.34, 53.06}, {52.34, 53.06})
                  .lineTo({-0., 143.48})
                  .curveTo({7.21, 99.80}, {16.76, 71.98}, {28.65, 60.00})
                  .curveTo({40.54, 48.03}, {47.41, 28.03}, {49.24, -0.00})
                  .close()
                  .build(0);

  const Rectangle expectedBox = deRectangleMake(0., 0., 123.1125, 143.48);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testBezierShape2Size {
  Path path =
      PathBuilder()
          .moveTo({63.57, -756.54})
          .curveTo({79.90, -782.99}, {101.09, -782.99}, {127.14, -756.54})
          .curveTo({153.20, -730.09}, {153.20, -716.87}, {127.14, -716.87})
          .lineTo({102.86, -652.68})
          .lineTo({94.72, -739.71})
          .curveTo({128.94, -701.67}, {113.89, -690.85}, {49.56, -707.25})
          .lineTo({0.0, -716.87})
          .lineTo({63.57, -756.54})
          .close()
          .build(0);

  const Rectangle expectedBox =
      deRectangleMake(0, -776.37750000000005, 146.685, 123.6975000000001);
  const auto box = path.boundingBox();
  XCTAssertEqual(box, expectedBox);
}

- (void)testDegenerateLineSize {
  const Path path =
      PathBuilder().moveTo({10.0, 0.0}).lineTo({10.0, 0.0}).close().build();

  const Rectangle expectedBox = deRectangleMake(10., 0., 0., 0.);
  const auto box = path.boundingBox();
  XCTAssertTrue(rectangleIsEmpty(box));
  XCTAssertEqual(box, expectedBox);
}

- (void)testDegenerateCurveSize {
  const Path path = PathBuilder()
                        .moveTo({10.0, 0.0})
                        .curveTo({10.0, 0.0}, {10.0, 0.0}, {10.0, 0.0})
                        .close()
                        .build();

  const Rectangle expectedBox = deRectangleMake(10., 0., 0., 0.);
  const auto box = path.boundingBox();
  XCTAssertTrue(rectangleIsEmpty(box));
  XCTAssertEqual(box, expectedBox);
}

- (void)testFlatCurveSize {
  const Path curvePath =
      PathBuilder()
          .moveTo({0.0, 0.0})
          .curveTo({0., 10. / 3.}, {20. / 3., 10.0}, {10.0, 10.0})
          .close()
          .build();

  const Path linePath =
      PathBuilder().moveTo({0.0, 0.0}).lineTo({10.0, 10.0}).close().build();

  const Rectangle expectedBox = deRectangleMake(0., 0., 10., 10.);
  const auto curveBox = curvePath.boundingBox();
  const auto lineBox = linePath.boundingBox();

  XCTAssertEqual(curveBox, lineBox);
  XCTAssertEqual(curveBox, expectedBox);
}

@end
