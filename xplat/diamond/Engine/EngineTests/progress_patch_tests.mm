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

#include "../Engine/builtins/progress_patch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

#pragma mark - ProgressTest

@interface ProgressTest : BuiltinTest
@end

@implementation ProgressTest

- (Builtin)builtin {
  return Builtin::PROGRESS;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ProgressPatch>();
}

- (void)testProgressZeroAtMinimum {
  [self setInputValue:Value(0.0) forPortTag:ProgressPatch::Ports::MINIMUM];
  [self setInputValue:Value(1.0) forPortTag:ProgressPatch::Ports::MAXIMUM];
  [self setInputValue:Value(0.0) forPortTag:ProgressPatch::Ports::VALUE];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:ProgressPatch::Ports::OUTPUT];

  XCTAssertEqual(0.0, (Float)outputValue);
}

- (void)testProgressOneAtMinimum {
  [self setInputValue:Value(0.0) forPortTag:ProgressPatch::Ports::MINIMUM];
  [self setInputValue:Value(1.0) forPortTag:ProgressPatch::Ports::MAXIMUM];
  [self setInputValue:Value(1.0) forPortTag:ProgressPatch::Ports::VALUE];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:ProgressPatch::Ports::OUTPUT];

  XCTAssertEqual(1.0, (Float)outputValue);
}

- (void)testProgressHalfAtMidpoint {
  [self setInputValue:Value(0.0) forPortTag:ProgressPatch::Ports::MINIMUM];
  [self setInputValue:Value(1.0) forPortTag:ProgressPatch::Ports::MAXIMUM];
  [self setInputValue:Value(0.5) forPortTag:ProgressPatch::Ports::VALUE];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:ProgressPatch::Ports::OUTPUT];

  XCTAssertEqual(0.5, (Float)outputValue);
}

@end

#pragma mark - ReverseProgressTest

@interface ReverseProgressTest : BuiltinTest
@end

@implementation ReverseProgressTest

- (Builtin)builtin {
  return Builtin::REVERSE_PROGRESS;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ReverseProgressPatch>();
}

- (void)testReverseProgressZeroToOne {
  [self setInputValue:Value(0.0) forPortTag:ReverseProgressPatch::Ports::INPUT];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:ReverseProgressPatch::Ports::OUTPUT];

  XCTAssertEqual(1.0, (Float)outputValue);
}

- (void)testReverseProgressOneToZero {
  [self setInputValue:Value(1.0) forPortTag:ReverseProgressPatch::Ports::INPUT];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:ReverseProgressPatch::Ports::OUTPUT];

  XCTAssertEqual(0.0, (Float)outputValue);
}

- (void)testReverseProgressOther {
  [self setInputValue:Value(0.3) forPortTag:ReverseProgressPatch::Ports::INPUT];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:ReverseProgressPatch::Ports::OUTPUT];

  XCTAssertEqual(0.7, (Float)outputValue);
}

@end
