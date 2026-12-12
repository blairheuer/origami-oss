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

#include "../Engine/builtins/ClipPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface RangeTest : BuiltinTest
@end

@implementation RangeTest

- (Builtin)builtin {
  return Builtin::CLIP;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ClipPatch>();
}

- (void)testRangeWithExpectedOuputs:(Float)value
                            minimum:(Float)minimum
                            maximum:(Float)maximum
                           expected:(Float)expectedClipped {
  [self setInputValue:value forPortTag:ClipPatch::Ports::VALUE];
  [self setInputValue:minimum forPortTag:ClipPatch::Ports::MINIMUM];
  [self setInputValue:maximum forPortTag:ClipPatch::Ports::MAXIMUM];

  [self evaluate];
  Float clippedOutput =
      [self getOutputValueForPortTag:ClipPatch::Ports::CLIPPED];
  XCTAssertEqual(expectedClipped, clippedOutput);
}

- (void)testRangeValueAtMinimum {
  /*
   Float minimum = 10.0;
   Float maximum = 20.0;

   Float value = minimum;
   Float expectedClipped = value;
   Float expectedRolledOver = value;

   testRangeWithExpectedOuputs(value, minimum, maximum, expectedClipped,
   expectedRolledOver);
   */
}

- (void)testRangeValueAtMaximum {
  Float minimum = 10.0;
  Float maximum = 20.0;

  Float value = maximum;
  Float expectedClipped = value;

  [self testRangeWithExpectedOuputs:value
                            minimum:minimum
                            maximum:maximum
                           expected:expectedClipped];
}

- (void)testRangeValueWithinRange {
  Float minimum = 10.0;
  Float maximum = 20.0;

  Float value = 15.0;
  Float expectedClipped = value;

  [self testRangeWithExpectedOuputs:value
                            minimum:minimum
                            maximum:maximum
                           expected:expectedClipped];
}

- (void)testRangeValueBelowMinimum {
  Float minimum = 10.0;
  Float maximum = 20.0;

  Float value = 5.0;
  Float expectedClipped = minimum;

  [self testRangeWithExpectedOuputs:value
                            minimum:minimum
                            maximum:maximum
                           expected:expectedClipped];
}

- (void)testRangeValueAboveMaximum {
  Float minimum = 10.0;
  Float maximum = 20.0;

  Float value = 25.0;
  Float expectedClipped = maximum;

  [self testRangeWithExpectedOuputs:value
                            minimum:minimum
                            maximum:maximum
                           expected:expectedClipped];
}

- (void)testRangeWithMinimumAboveMaximumKeepsReleaseBehavior {
  // Documents can set Min above Max. Release builds have always returned Min
  // for values below Min and Max otherwise.
  [self testRangeWithExpectedOuputs:5.0
                            minimum:20.0
                            maximum:10.0
                           expected:20.0];
  [self testRangeWithExpectedOuputs:15.0
                            minimum:20.0
                            maximum:10.0
                           expected:20.0];
  [self testRangeWithExpectedOuputs:20.0
                            minimum:20.0
                            maximum:10.0
                           expected:10.0];
  [self testRangeWithExpectedOuputs:25.0
                            minimum:20.0
                            maximum:10.0
                           expected:10.0];
}

@end
