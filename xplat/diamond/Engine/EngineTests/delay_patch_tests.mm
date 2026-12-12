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

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/Loop.h>
#include "../Engine/builtins/DelayPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface DelayTest : BuiltinTest
@end

@implementation DelayTest

- (Builtin)builtin {
  return Builtin::DELAY;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<DelayPatch>();
}

- (void)setUp {
  [super setUp];
  [self setFrameRate:1.]; // 1 second per frame for simpler testing
  [self setInputValue:0.0 forPortTag:DelayPatch::Ports::DURATION];
  [self evaluate];
}

- (void)expectOutputs:(Loop)outputs
            forInputs:(Loop)inputs
               delays:(Loop)delays
            withStyle:(enum DelayPatch::DelayStyle)style {
  XCTAssertEqual(inputs.size(), outputs.size());

  Loop::iterator inputIt = inputs.begin();
  Loop::iterator outputIt = outputs.begin();
  Loop::iterator delayIt = delays.begin();
  for (; inputIt != inputs.end() && outputIt != outputs.end() &&
       delayIt != delays.end();
       inputIt++, outputIt++, delayIt++) {
    [self setInputValue:style forPortTag:DelayPatch::Ports::STYLE];
    [self setInputValue:*delayIt forPortTag:DelayPatch::Ports::DURATION];
    [self setInputValue:*inputIt forPortTag:DelayPatch::Ports::INPUT];

    [self evaluate];
    Value output = [self getOutputValueForPortTag:DelayPatch::Ports::OUTPUT];

    XCTAssertEqual(*outputIt, output);
  }
}

- (void)testDelayAlwaysSimpleDelay {
  Loop inputs = {5.0, 5.0, 5.0, 5.0, 5.0, 5.0};
  Loop outputs = {0.0, 0.0, 0.0, 5.0, 5.0, 5.0};
  Loop delays = {3.0, 3.0, 3.0, 3.0, 3.0, 3.0};
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Always];
}

- (void)testDelayAlwaysMultiValueDelay {
  Loop inputs = {5.0, 10.0, 10.0, 1.0, 1.0, 1.0};
  Loop outputs = {0.0, 0.0, 5.0, 10.0, 10.0, 1.0};
  Loop delays = {2.0, 2.0, 2.0, 2.0, 2.0, 2.0};
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Always];
}

- (void)tetsDelayAlwaysDecreaseDelay {
  Loop inputs = {5.0, 5.0, 5.0, 5.0, 5.0, 5.0};
  Loop outputs = {0.0, 0.0, 0.0, 5.0, 5.0, 5.0};
  Loop delays = {10.0, 10.0, 10.0, 2.0, 2.0, 2.0};
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Always];
}

- (void)testDelayAlwaysIncreaseDelay {
  Loop inputs = {5.0, 5.0, 5.0, 5.0, 5.0, 5.0};
  Loop outputs = {0.0, 0.0, 0.0, 0.0, 5.0, 5.0};
  Loop delays = {3.0, 3.0, 3.0, 4.0, 4.0, 4.0};
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Always];
}

- (void)testDelayIncreasingSimpleDelay {
  Loop inputs = {-5.0, -6.0, -4.0, -4.0, -4.0, -5.0};
  Loop outputs = {-5.0, -6.0, -6.0, -6.0, -4.0, -5.0};
  Loop delays = {2.0, 2.0, 2.0, 2.0, 2.0, 2.0};
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Increasing];
}

- (void)testDelayDecreasingSimpleDelay {
  Loop inputs = {5.0, 6.0, 4.0, 4.0, 4.0, 5.0};
  Loop outputs = {5.0, 6.0, 6.0, 6.0, 4.0, 5.0};
  Loop delays = {2.0, 2.0, 2.0, 2.0, 2.0, 2.0};
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Decreasing];
}

- (void)testDelayIncreasingDifferentTypes {
  Loop inputs = {
      false,
      1.0,
      1.0,
      1.0,
  };
  Loop outputs = diamond::engine::preferences::forceTypesOnAllOutputPorts() ? Loop{
      0.0,
      0.0,
      0.0,
      1.0,
  } : Loop{
      false,
      false,
      false,
      1.0,
  };
  Loop delays = {
      2.0,
      2.0,
      2.0,
      2.0,
  };
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Increasing];
}

- (void)testDelayDecreasingDifferentTypes {
  Loop inputs = {
      1.0,
      false,
      false,
      false,
  };
  Loop outputs = diamond::engine::preferences::forceTypesOnAllOutputPorts() ? Loop{
      1.0,
      1.0,
      1.0,
      0.0,
  } : Loop{
      1.0,
      1.0,
      1.0,
      false,
  };
  Loop delays = {
      2.0,
      2.0,
      2.0,
      2.0,
  };
  [self expectOutputs:outputs
            forInputs:inputs
               delays:delays
            withStyle:DelayPatch::DelayStyle::Decreasing];
}

@end
