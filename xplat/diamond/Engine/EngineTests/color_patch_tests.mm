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

#include "../Engine/builtins/color_patches.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

#pragma mark - ColorFromRGB

@interface ColorFromRGBTest : BuiltinTest
@end

@implementation ColorFromRGBTest

- (Builtin)builtin {
  return Builtin::RGB_COLOR;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ColorFromRGB>();
}

- (void)testSimpleRGB {
  [self setInputValue:Value(1.0) forPortTag:ColorFromRGB::Ports::R];
  [self setInputValue:Value(0.2) forPortTag:ColorFromRGB::Ports::G];
  [self setInputValue:Value(0.5) forPortTag:ColorFromRGB::Ports::B];
  [self setInputValue:Value(0.25) forPortTag:ColorFromRGB::Ports::A];

  [self evaluate];
  GradientColor outputValue =
      [self getOutputValueForPortTag:ColorFromRGB::Ports::COLOR];

  XCTAssertEqual(1.0, outputValue.getFirstColor().x);
  XCTAssertEqual(0.2, outputValue.getFirstColor().y);
  XCTAssertEqual(0.5, outputValue.getFirstColor().z);
  XCTAssertEqual(0.25, outputValue.getFirstColor().w);
}

@end

#pragma mark - ColorFromHex

@interface ColorFromHexTest : BuiltinTest
@end

@implementation ColorFromHexTest

- (Builtin)builtin {
  return Builtin::HEX_COLOR;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ColorFromHex>();
}

- (void)testHex:(Value)hex toColor:(FloatVec4)color {
  [self setInputValue:hex forPortTag:ColorFromHex::Ports::HEX];

  [self evaluate];
  GradientColor outputValue =
      [self getOutputValueForPortTag:ColorFromRGB::Ports::COLOR];

  XCTAssertEqualWithAccuracy(color.x, outputValue.getFirstColor().x, 0.001);
  XCTAssertEqualWithAccuracy(color.y, outputValue.getFirstColor().y, 0.001);
  XCTAssertEqualWithAccuracy(color.z, outputValue.getFirstColor().z, 0.001);
  XCTAssertEqualWithAccuracy(color.w, outputValue.getFirstColor().w, 0.001);
}

- (void)testHexToColorBlack {
  [self testHex:Value("#000000") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("#000") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("000000") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("000") toColor:{0.0, 0.0, 0.0, 1.0}];
}

- (void)testHexToColorWhite {
  [self testHex:Value("#FFFFFFFF") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("#ffffffff") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("#FFFFFF") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("#ffffff") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("#FFF") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("#fff") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("FFFFFF") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("ffffff") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("FFF") toColor:{1.0, 1.0, 1.0, 1.0}];
  [self testHex:Value("fff") toColor:{1.0, 1.0, 1.0, 1.0}];
}

- (void)testHexToColorFacebookBlue {
  [self testHex:Value("#3B5998") toColor:{0.231, 0.349, 0.596, 1.0}];
  [self testHex:Value("#3b5998") toColor:{0.231, 0.349, 0.596, 1.0}];
  [self testHex:Value("3B5998") toColor:{0.231, 0.349, 0.596, 1.0}];
  [self testHex:Value("3b5998") toColor:{0.231, 0.349, 0.596, 1.0}];
}

- (void)testHexToColorInvalidString {
  [self testHex:Value("") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value(" ") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("#FFFF") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("#FFFFF") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("#FFFFFG") toColor:{0.0, 0.0, 0.0, 1.0}];
  [self testHex:Value("blairheuer") toColor:{0.0, 0.0, 0.0, 1.0}];
}

@end

#pragma mark - ColorToHex

@interface ColorToHexTest : BuiltinTest
@end

@implementation ColorToHexTest

- (Builtin)builtin {
  return Builtin::COLOR_TO_HEX;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ColorToHex>();
}

- (void)testColor:(FloatVec4)color toHex:(std::string)hex {
  [self setInputValue:GradientColor(Color{color.x, color.y, color.z, color.w})
           forPortTag:ColorToHex::Ports::COLOR];
  [self evaluate];

  std::string outputValue =
      [self getOutputValueForPortTag:ColorToHex::Ports::HEX];

  XCTAssertTrue(hex == outputValue);
}

- (void)testColorToHexWhite {
  [self testColor:{1.0, 1.0, 1.0, 1.0} toHex:"#FFFFFF"];
}

- (void)testColorToHexBlack {
  [self testColor:{0.0, 0.0, 0.0, 1.0} toHex:"#000000"];
}

- (void)testColorToHexFacebookBlue {
  [self testColor:{0.231, 0.349, 0.596, 1.0} toHex:"#3B5998"];
}

- (void)testColorToHexGreaterThanOne {
  [self testColor:{1.1, 1.1, 1.1, 1.0} toHex:"#FFFFFF"];
  [self testColor:{1000.0, 1000.0, 1000.0, 1.0} toHex:"#FFFFFF"];
}

- (void)testColorToHexLessThanOne {
  [self testColor:{-0.1, -0.1, -0.1, 1.0} toHex:"#000000"];
  [self testColor:{-1000.0, -1000.0, -1000.0, 1.0} toHex:"#000000"];
}

@end
