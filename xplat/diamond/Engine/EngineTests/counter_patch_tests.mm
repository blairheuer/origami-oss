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

#include "../Engine/builtins/CounterPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface CounterTests : BuiltinTest
@end

@implementation CounterTests

- (Builtin)builtin {
  return Builtin::COUNTER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<CounterPatch>();
}

- (Integer)output {
  Integer outputValue =
      [self getOutputValueForPortTag:CounterPatch::Ports::OUTPUT];
  return outputValue;
}

- (void)pulseAndEvaluate:(PortTag)port {
  [self setInputValue:true forPortTag:port];
  [self evaluate];
  [self setInputValue:false forPortTag:port];
  [self evaluate];
}

- (void)testIncrementDecrementUnbounded {
  // Increment 1
  [self pulseAndEvaluate:CounterPatch::Ports::INCREASE];
  XCTAssertEqual(1, [self output]);

  // Increment 1
  [self pulseAndEvaluate:CounterPatch::Ports::INCREASE];
  XCTAssertEqual(2, [self output]);

  // Increment to 100
  for (int i = 2; i < 100; i++) {
    [self pulseAndEvaluate:CounterPatch::Ports::INCREASE];
  }
  XCTAssertEqual(100, [self output]);

  // Decrement 1
  [self setInputValue:false forPortTag:CounterPatch::Ports::INCREASE];

  [self pulseAndEvaluate:CounterPatch::Ports::DECREASE];
  XCTAssertEqual(99, [self output]);

  for (int i = 99; i > -100; i--) {
    [self pulseAndEvaluate:CounterPatch::Ports::DECREASE];
  }
  XCTAssertEqual(-100, [self output]);
}

- (void)testIncrementDecrementBounded {
  // Increment up to 9, make sure that works, then increment to 10 and make sure
  // it wraps around
  [self setInputValue:10 forPortTag:CounterPatch::Ports::MAXIMUM];

  for (int i = 0; i < 9; i++) {
    [self pulseAndEvaluate:CounterPatch::Ports::INCREASE];
  }
  XCTAssertEqual(9, self.output);
  [self pulseAndEvaluate:CounterPatch::Ports::INCREASE];
  XCTAssertEqual(0, self.output);

  // Decrement down once and see it goes to 9
  [self pulseAndEvaluate:CounterPatch::Ports::DECREASE];
  XCTAssertEqual(9, self.output);
}

- (void)testIncrementJump {
  // Increment to 2, jump to 10
  for (int i = 0; i < 2; i++) {
    [self pulseAndEvaluate:CounterPatch::Ports::INCREASE];
  }
  XCTAssertEqual(2, self.output);

  [self setInputValue:true forPortTag:CounterPatch::Ports::JUMP];
  [self setInputValue:10 forPortTag:CounterPatch::Ports::JUMP_TO];

  [self evaluate];
  XCTAssertEqual(10, self.output);
}

@end
