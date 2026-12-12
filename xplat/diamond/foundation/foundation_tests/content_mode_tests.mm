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

#import <diamond/foundation/content_mode.h>
#import <diamond/foundation/geometry.h>
#import <diamond/foundation/types.h>

using namespace diamond::engine;
using namespace diamond::foundation;

static const double kContentModeTestTolerance = 0.0001;

@interface ContentModeTests : XCTestCase

@end

@implementation ContentModeTests

- (void)testAspectFill_Same {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto expectedRect = deRectangleMake(0., 0., 1920., 1080.);
  const auto rect = aspectFillRectFromSize(naturalSize, naturalSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_Zero {
  const auto size = deSizeMake(1920., 1080.);
  {
    const auto rect = aspectFillRectFromSize(size, SizeZero);
    XCTAssertTrue(rectangleIsEmpty(rect));
  }
  {
    const auto rect = aspectFillRectFromSize(SizeZero, size);
    XCTAssertTrue(rectangleIsEmpty(rect));
  }
}

- (void)testAspectFill_LandscapeToSquare {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto targetSize = deSizeMake(250., 250.);
  const auto expectedRect = deRectangleMake(-97.5, 0., 445., 250.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_PortraitToSquare {
  const auto naturalSize = deSizeMake(1000., 2000.);
  const auto targetSize = deSizeMake(500., 500.);
  const auto expectedRect = deRectangleMake(0., -250., 500., 1000.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_LandscapePreserveAR {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto targetSize = deSizeMake(640., 360.);
  const auto expectedRect = deRectangleMake(0., 0., 640., 360.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_PortraitPreserveAR {
  const auto naturalSize = deSizeMake(1000., 2000.);
  const auto targetSize = deSizeMake(500., 1000.);
  const auto expectedRect = deRectangleMake(0., 0., 500., 1000.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_BiggerPreserveAR {
  const auto naturalSize = deSizeMake(640., 360.);
  const auto targetSize = deSizeMake(1920., 1080.);
  const auto expectedRect = deRectangleMake(0., 0., 1920., 1080.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_BiggerDifferentAR {
  const auto naturalSize = deSizeMake(640., 360.);
  const auto targetSize = deSizeMake(1000., 2000.);
  const auto expectedRect = deRectangleMake(-1278., 0., 3556., 2000.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFill_InvertedAR {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto targetSize = deSizeMake(1080., 1920.);
  const auto expectedRect = deRectangleMake(-1167., 0., 3414., 1920.);
  const auto rect = aspectFillRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_Same {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto expectedRect = deRectangleMake(0., 0., 1920., 1080.);
  const auto rect = aspectFitRectFromSize(naturalSize, naturalSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_Zero {
  const auto size = deSizeMake(1920., 1080.);
  {
    const auto rect = aspectFitRectFromSize(size, SizeZero);
    XCTAssertTrue(rectangleIsEmpty(rect));
  }
  {
    const auto rect = aspectFitRectFromSize(SizeZero, size);
    XCTAssertTrue(rectangleIsEmpty(rect));
  }
}

- (void)testAspectFit_LandscapeToSquare {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto targetSize = deSizeMake(250., 250.);
  const auto expectedRect = deRectangleMake(0., 54.5, 250., 141.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_PortraitToSquare {
  const auto naturalSize = deSizeMake(1000., 2000.);
  const auto targetSize = deSizeMake(500., 500.);
  const auto expectedRect = deRectangleMake(125., 0., 250., 500.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_LandscapePreserveAR {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto targetSize = deSizeMake(640., 360.);
  const auto expectedRect = deRectangleMake(0., 0., 640., 360.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_PortraitPreserveAR {
  const auto naturalSize = deSizeMake(1000., 2000.);
  const auto targetSize = deSizeMake(500., 1000.);
  const auto expectedRect = deRectangleMake(0., 0., 500., 1000.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_BiggerPreserveAR {
  const auto naturalSize = deSizeMake(640., 360.);
  const auto targetSize = deSizeMake(1920., 1080.);
  const auto expectedRect = deRectangleMake(0., 0., 1920., 1080.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_BiggerDifferentAR {
  const auto naturalSize = deSizeMake(640., 360.);
  const auto targetSize = deSizeMake(1000., 2000.);
  const auto expectedRect = deRectangleMake(0, 718.5, 1000., 563.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFit_InvertedAR {
  const auto naturalSize = deSizeMake(1920., 1080.);
  const auto targetSize = deSizeMake(1080., 1920.);
  const auto expectedRect = deRectangleMake(0., 656., 1080., 608.);
  const auto rect = aspectFitRectFromSize(naturalSize, targetSize);
  XCTAssertEqual(rect, expectedRect);
}

- (void)testAspectFitScaleFactor_ZoomIn {
  const auto naturalSize = deSizeMake(375., 812.);
  const auto targetSize = deSizeMake(412., 867.);
  const diamond::engine::Float expectedScale = 1.067733;
  const auto scale = aspectFitScaleFactor(naturalSize, targetSize);
  XCTAssertTrue(
      diamond::math::FloatsEqualWithTolerance(
          scale, expectedScale, kContentModeTestTolerance));
}

- (void)testAspectFitScaleFactor_ZoomOut {
  const auto naturalSize = deSizeMake(412., 867.);
  const auto targetSize = deSizeMake(375., 812.);
  const Float expectedScale = 0.91019;
  const auto scale = aspectFitScaleFactor(naturalSize, targetSize);
  XCTAssertTrue(
      diamond::math::FloatsEqualWithTolerance(
          scale, expectedScale, kContentModeTestTolerance));
}

- (void)testAspectFitScaleFactor_Zero {
  const auto naturalSize = SizeZero;
  const auto targetSize = deSizeMake(375., 812.);
  const Float expectedScale = 1.0;
  const auto scale = aspectFitScaleFactor(naturalSize, targetSize);
  XCTAssertTrue(
      diamond::math::FloatsEqualWithTolerance(
          scale, expectedScale, kContentModeTestTolerance));
}

- (void)testAspectFitScaleFactor_Same {
  const auto naturalSize = deSizeMake(412., 867.);
  const auto targetSize = naturalSize;
  const Float expectedScale = 1.0;
  const auto scale = aspectFitScaleFactor(naturalSize, targetSize);
  XCTAssertTrue(
      diamond::math::FloatsEqualWithTolerance(
          scale, expectedScale, kContentModeTestTolerance));
}
@end
