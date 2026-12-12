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

#include <diamond/foundation/color_utils.h>

using namespace diamond::engine;

@interface ColorUtilsTest : XCTestCase

@end

@implementation ColorUtilsTest

- (void)testConvertRGBAToHSVA {
  const rgba testColor = {
      187.0f / 255.0f, 38.0f / 255.0f, 26.0f / 255.0f, 1.0f};
  const hsva convertedColor = RGBATOHSVA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.h, 0.012f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.s, 0.861f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.v, 0.733f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testConvertHSVAToRGBA {
  const hsva testColor = {0.012f, 0.861f, 0.733f, 1.0f};
  const rgba convertedColor = HSVATORGBA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.r, 0.733f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.g, 0.147f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.b, 0.102f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testConvertRGBAToLABA {
  const rgba testColor = {
      187.0f / 255.0f, 38.0f / 255.0f, 26.0f / 255.0f, 1.0f};
  const laba convertedColor = RGBATOLABA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.l, 41.257f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 57.254f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.b, 44.478f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a_, 1.0f, 0.001f);
}

- (void)testConvertRGBAToHSLA {
  const rgba testColor = {
      187.0f / 255.0f, 38.0f / 255.0f, 26.0f / 255.0f, 1.0f};
  const hsla convertedColor = RGBATOHSLA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.h, 0.0124f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.s, 0.7558f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.l, 0.4176f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testConvertHSLAToRGBA {
  const hsla testColor = {0.0124f, 0.7558f, 0.4176f, 1.0f};
  const rgba convertedColor = HSLATORGBA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.r, 187.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.g, 38.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.b, 26.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testConvertRGBAToHex {
  const rgba testColor = {187.0f / 255.0f, .0f, 26.0f / 255.0f, 1.0f};
  const std::string hex = RGBATOHEX(testColor);

  XCTAssertEqual(hex, "BB001AFF");
}

- (void)testConvertHexToRGBA {
  const std::string testColor = "BB001AFF";
  const rgba convertedColor = HEXTORGBA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.r, 187.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.g, 0.f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.b, 26.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testInvalidHexStrToRGBA {
  const std::string testColor = "Hello World";
  const rgba convertedColor = HEXTORGBA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.r, 0.f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.g, 0.f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.b, 0.f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testShortHexToRGBA {
  const std::string testColor = "b9a";
  const rgba convertedColor = HEXTORGBA(testColor);

  XCTAssertEqualWithAccuracy(convertedColor.r, 187.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.g, 153.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.b, 170.0f / 255.0f, 0.001f);
  XCTAssertEqualWithAccuracy(convertedColor.a, 1.0f, 0.001f);
}

- (void)testIsBrownOrange {
  const hsva brownOrange = {0.067f, 0.595f, 0.824f, 1.0f};
  const hsva notBrownOrange = {0.012f, 0.861f, 0.733f, 1.0f};

  XCTAssertTrue(isBrownOrange(brownOrange));
  XCTAssertFalse(isBrownOrange(notBrownOrange));
}

- (void)testIsColorful {
  const hsva colorfulColor = {0.012f, 0.861f, 0.733f, 1.0f};
  const hsva nonColorfulColor = {0.0f, 0.0f, 0.0f, 1.0f};

  XCTAssertTrue(isColorful(colorfulColor));
  XCTAssertFalse(isColorful(nonColorfulColor));
}

- (void)testContrastRatio {
  const rgba color1 = {210.0f / 255.0f, 135.0f / 255.0f, 84.0f / 255.0f, 1.0f};
  const rgba color2 = {187.0f / 255.0f, 38.0f / 255.0f, 26.0f / 255.0f, 1.0f};

  XCTAssertEqualWithAccuracy(
      contrastRatioForColors(color1, color2), 2.153f, 0.001f);
}

- (void)testRelativeLuminance {
  const rgba testColor = {
      210.0f / 255.0f, 135.0f / 255.0f, 84.0f / 255.0f, 1.0f};

  XCTAssertEqualWithAccuracy(
      relativeLuminanceForColor(testColor), 0.317f, 0.001f);
}

@end
