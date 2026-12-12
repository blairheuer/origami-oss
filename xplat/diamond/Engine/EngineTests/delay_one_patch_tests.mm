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

#include "../Engine/builtins/DelayOnePatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface DelayOneTest : BuiltinTest
@end

@implementation DelayOneTest

- (Builtin)builtin {
  return Builtin::DELAY_1;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<DelayOnePatch>();
}

- (void)testDelays {
  Float one = 1.0;
  Float two = 2.0;

  // Initial value set.
  [self setInputValue:one forPortTag:DelayOnePatch::Ports::INPUT];

  [self evaluate];
  Float output = [self getOutputValueForPortTag:DelayOnePatch::Ports::OUTPUT];

  XCTAssertEqual(output, 0.0); // Default value outputted.

  // Second value set.
  [self setInputValue:two forPortTag:DelayOnePatch::Ports::INPUT];

  [self evaluate];
  output = [self getOutputValueForPortTag:DelayOnePatch::Ports::OUTPUT];
  XCTAssertEqual(output, one); // First value now outputted.

  // No change to input.
  [self evaluate];
  output = [self getOutputValueForPortTag:DelayOnePatch::Ports::OUTPUT];
  XCTAssertEqual(output, two); // Second value now outputted.

  // No change to input.
  [self evaluate];
  output = [self getOutputValueForPortTag:DelayOnePatch::Ports::OUTPUT];
  XCTAssertEqual(output, two); // Second value still outputted.
}

@end
