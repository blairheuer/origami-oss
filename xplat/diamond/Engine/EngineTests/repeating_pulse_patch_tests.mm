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

#include "../Engine/builtins/RepeatingPulsePatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface RepeatingPulsePatchTests : BuiltinTest
@end

@implementation RepeatingPulsePatchTests

- (Builtin)builtin {
  return Builtin::REPEATING_PULSE;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<RepeatingPulsePatch>();
}

- (void)testSimpleRGB {
  [self setFrameRate:1.]; // 1 second per frame for simpler testing

  [self setInputValue:2.0 forPortTag:RepeatingPulsePatch::Ports::FREQUENCY];

  bool expected[] = {
      true, // 1 second, first evaluation, so pulses
      false, // 2 seconds, less than frequency, so no pulse
      true, // 3 seconds, at frequency, so pulses
      false, // 4 seconds, less than frequency, so no pulse
      true // 5 seconds, at frequency, so pulses
  };

  for (int i = 0; i < 5; i++) {
    [self evaluate];
    bool pulse = [self getOutputValueForPortTag:RepeatingPulsePatch::PULSE];

    XCTAssertEqual(expected[i], pulse);
  }
}

@end
;
