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

#include "../Engine/builtins/CompareEqualsApproxPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface CompareEqualsApproxTest : BuiltinTest
@end

@implementation CompareEqualsApproxTest

- (Builtin)builtin {
  return Builtin::COMPARE_EQ_APPROX;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<CompareEqualsApproxPatch>();
}

- (void)testWithSameValuesAndZeroThreshold {
  [self setInputValue:Value(1.0) forPortTag:CompareEqualsApproxPatch::Ports::A];
  [self setInputValue:Value(1.0) forPortTag:CompareEqualsApproxPatch::Ports::B];
  [self setInputValue:Value(0)
           forPortTag:CompareEqualsApproxPatch::Ports::TOLERANCE];

  [self evaluate];
  Bool outputValue =
      [self getOutputValueForPortTag:CompareEqualsApproxPatch::Ports::OUTPUT];

  XCTAssertTrue(outputValue);
}

- (void)testWithValuesWithinThreshold {
  [self setInputValue:Value(1.0) forPortTag:CompareEqualsApproxPatch::Ports::A];
  [self setInputValue:Value(1.1) forPortTag:CompareEqualsApproxPatch::Ports::B];
  [self setInputValue:Value(0.2)
           forPortTag:CompareEqualsApproxPatch::Ports::TOLERANCE];

  [self evaluate];
  Bool outputValue =
      [self getOutputValueForPortTag:CompareEqualsApproxPatch::Ports::OUTPUT];

  XCTAssertTrue(outputValue);
}

- (void)testWithValuesAtThreshold {
  [self setInputValue:Value(1.0) forPortTag:CompareEqualsApproxPatch::Ports::A];
  [self setInputValue:Value(1.1) forPortTag:CompareEqualsApproxPatch::Ports::B];
  [self setInputValue:Value(0.1)
           forPortTag:CompareEqualsApproxPatch::Ports::TOLERANCE];

  [self evaluate];
  Bool outputValue =
      [self getOutputValueForPortTag:CompareEqualsApproxPatch::Ports::OUTPUT];

  XCTAssertTrue(outputValue);
}

- (void)testWithValuesOverThreshold {
  [self setInputValue:Value(1.0) forPortTag:CompareEqualsApproxPatch::Ports::A];
  [self setInputValue:Value(1.2) forPortTag:CompareEqualsApproxPatch::Ports::B];
  [self setInputValue:Value(0.1)
           forPortTag:CompareEqualsApproxPatch::Ports::TOLERANCE];

  [self evaluate];
  Bool outputValue =
      [self getOutputValueForPortTag:CompareEqualsApproxPatch::Ports::OUTPUT];

  XCTAssertFalse(outputValue);
}

@end
