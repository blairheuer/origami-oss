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

#include <diamond/foundation/easing_functions.h>
#include "../Engine/builtins/RepeatingMotionPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface RepeatingMotionTest : BuiltinTest
@end

@implementation RepeatingMotionTest

- (Builtin)builtin {
  return Builtin::REPEATING_MOTION;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<RepeatingMotionPatch>();
}

- (void)testCurveLinear {
  std::vector<Float> outputsAtTenths = {
      0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 0.8, 0.6, 0.4, 0.2, 0.0};

  [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:0.5 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Value result;
  Value expected;
  for (int frame = 0; frame <= frames; frame++) {
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];

    expected = outputsAtTenths[frame];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

- (void)testNegativeDuration {
  [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:-1.0 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Value result;
  Value expected = 0.0; // should stay at 0.0 due to negative duration
  for (int frame = 0; frame <= frames; frame++) {
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

- (void)testZeroDuration {
  [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:0.0 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Value result;
  Value expected = 0.0; // should stay at 0.0 due to zero duration
  for (int frame = 0; frame <= frames; frame++) {
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

- (void)testDisabled {
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:1.0 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Value result;
  Value expected = 0.0; // should stay at 0.0 due to being disabled
  for (int frame = 0; frame <= frames; frame++) {
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

- (void)testDisabledAndReEnabled {
  int disableAtFrame = 4;
  int reEnabledAtFrame = 6;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.2, 0.4, 0.6, 0.6, 0.6, 0.6, 0.8, 1.0, 0.8, 0.6};

  [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:0.5 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Float result;
  Float expected;
  for (int frame = 0; frame <= frames; frame++) {
    if (frame == disableAtFrame) {
      [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Enable];
    } else if (frame == reEnabledAtFrame) {
      [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
    }
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];
    expected = outputsAtTenths[frame];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

- (void)testReset {
  int resetAtFrame = 5;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.2, 0.4, 0.6, 0.8, 0.0, 0.2, 0.4, 0.6, 0.8, 1.0};

  [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:0.5 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Value result;
  Value expected;
  for (int frame = 0; frame <= frames; frame++) {
    if (frame == resetAtFrame) {
      [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Reset];
    }
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];
    expected = outputsAtTenths[frame];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

- (void)testUpdateDuration {
  int updateDurationAtFrame = 4;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.2, 0.4, 0.6, 0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6};

  [self setInputValue:true forPortTag:RepeatingMotionPatch::Ports::Enable];
  [self setInputValue:EasingFunction::Linear
           forPortTag:RepeatingMotionPatch::Ports::Curve];
  [self setInputValue:0.5 forPortTag:RepeatingMotionPatch::Ports::Duration];
  [self setInputValue:false forPortTag:RepeatingMotionPatch::Ports::Reset];

  int frames = 10;
  [self setFrameRate:frames];

  Value result;
  Value expected;
  for (int frame = 0; frame <= frames; frame++) {
    if (frame == updateDurationAtFrame) {
      [self setInputValue:1.0 forPortTag:RepeatingMotionPatch::Ports::Duration];
    }
    [self evaluate];
    result =
        [self getOutputValueForPortTag:RepeatingMotionPatch::Ports::Progress];
    expected = outputsAtTenths[frame];
    XCTAssertEqualWithAccuracy(Float(expected), Float(result), 0.00001);
  }
}

@end
