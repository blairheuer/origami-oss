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

#include "../Engine/builtins/RoundPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface RoundPatchTests : BuiltinTest
@end

@implementation RoundPatchTests

- (Builtin)builtin {
  return Builtin::ROUND;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<RoundPatch>();
}

- (void)testNumber:(Float)input
        expectedRounded:(Float)expectedRounded
    expectedRoundedDown:(Float)expectedRoundedDown
      expectedRoundedUp:(Float)expectedRoundedUp {
  [self setInputValue:input forPortTag:RoundPatch::Ports::INPUT];

  [self evaluate];
  Float rounded = [self getOutputValueForPortTag:RoundPatch::Ports::ROUNDED];
  Float floored = [self getOutputValueForPortTag:RoundPatch::Ports::FLOORED];
  Float ceiled = [self getOutputValueForPortTag:RoundPatch::Ports::CEILED];
  XCTAssertEqual(expectedRounded, rounded);
  XCTAssertEqual(expectedRoundedDown, floored);
  XCTAssertEqual(expectedRoundedUp, ceiled);
}

- (void)testTestZero {
  [self testNumber:0.0
          expectedRounded:0
      expectedRoundedDown:0
        expectedRoundedUp:0];
}

- (void)testSmall {
  [self testNumber:0.01
          expectedRounded:0
      expectedRoundedDown:0
        expectedRoundedUp:1];
}

- (void)testSmallNeg {
  [self testNumber:-0.01
          expectedRounded:0
      expectedRoundedDown:-1
        expectedRoundedUp:0];
}

- (void)testHalf {
  [self testNumber:0.5
          expectedRounded:1
      expectedRoundedDown:0
        expectedRoundedUp:1];
}

- (void)testHalfNeg {
  [self testNumber:-0.5
          expectedRounded:-1
      expectedRoundedDown:-1
        expectedRoundedUp:0];
}

#if 0 // NaN and +/-Inf has been removed from the language for now
TEST_F(RoundPatchTests, TestInf) {
  testNumber(INFINITY, INFINITY, INFINITY, INFINITY);
};
TEST_F(RoundPatchTests, TestInfNeg) {
  testNumber(-INFINITY, -INFINITY, -INFINITY, -INFINITY);
};
TEST_F(RoundPatchTests, TestNan) {
  Float NaN = std::numeric_limits<Float>::quiet_NaN();
  setInputValue(RoundPatch::Ports::INPUT, NaN);
  doEvaluation();
  Float rounded = getOutputValue(RoundPatch::Ports::ROUNDED);
  Float floored = getOutputValue(RoundPatch::Ports::FLOORED);
  Float ceiled = getOutputValue(RoundPatch::Ports::CEILED);

  // NaN isn't equal to itself
  EXPECT_TRUE(std::isnan(rounded));
  EXPECT_TRUE(std::isnan(floored));
  EXPECT_TRUE(std::isnan(ceiled));
};
#endif

@end
