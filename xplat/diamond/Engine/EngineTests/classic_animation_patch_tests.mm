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
#include "../Engine/builtins/ClassicAnimationPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface ClassicAnimationTest : BuiltinTest
@end

@implementation ClassicAnimationTest

- (Builtin)builtin {
  return Builtin::CLASSIC_ANIMATION;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ClassicAnimationPatch>();
}

- (void)testCurveLinear {
  enum EasingFunction curve = EasingFunction::Linear;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0};
  Value startValue = 0.0;
  Value endValue = 1.0;

  [self setInputValue:curve forPortTag:ClassicAnimationPatch::Ports::Curve];
  [self setInputValue:startValue
           forPortTag:ClassicAnimationPatch::Ports::Number];
  [self setInputValue:1.0 forPortTag:ClassicAnimationPatch::Ports::Duration];

  int frameCount = 10;
  [self setFrameRate:frameCount];

  for (int frame = 0; frame < frameCount; frame++) {
    [self evaluate];
  }

  Float outputValue =
      [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

  XCTAssertEqualWithAccuracy(Float(startValue), outputValue, 0.00001);

  [self setInputValue:endValue forPortTag:ClassicAnimationPatch::Ports::Number];
  for (int frame = 0; frame <= frameCount; frame++) {
    [self evaluate];
    outputValue =
        [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

    XCTAssertEqualWithAccuracy(outputsAtTenths[frame], outputValue, 0.00001);
  }
}

- (void)testInvalidCurveDefaultsToLinear {
  enum EasingFunction invalidCurve = static_cast<enum EasingFunction>(
      static_cast<Integer>(EasingFunction::SinusoidalInOut) + 1);
  std::vector<Float> outputsAtTenths = {
      0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0};
  Value startValue = 0.0;
  Value endValue = 1.0;

  [self setInputValue:invalidCurve
           forPortTag:ClassicAnimationPatch::Ports::Curve];
  [self setInputValue:startValue
           forPortTag:ClassicAnimationPatch::Ports::Number];
  [self setInputValue:1.0 forPortTag:ClassicAnimationPatch::Ports::Duration];

  int frameCount = 10;
  [self setFrameRate:frameCount];

  for (int frame = 0; frame < frameCount; frame++) {
    [self evaluate];
  }

  [self setInputValue:endValue forPortTag:ClassicAnimationPatch::Ports::Number];
  for (int frame = 0; frame <= frameCount; frame++) {
    [self evaluate];
    const Float outputValue =
        [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

    const Float expected = outputsAtTenths[frame];
    XCTAssertEqualWithAccuracy(expected, outputValue, 0.00001);
  }
}

- (void)testVec2TypeAnimation {
  auto proto = ClassicAnimationPatch();

  [self setPatch:*proto.prototypeByType<Type::VEC2>()];

  enum EasingFunction curve = EasingFunction::Linear;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0};
  Value startValue = FloatVec2{0.0, 0.0};
  Value endValue = FloatVec2{1.0, 1.0};

  [self setInputValue:curve forPortTag:ClassicAnimationPatch::Ports::Curve];
  [self setInputValue:startValue
           forPortTag:ClassicAnimationPatch::Ports::Number];
  [self setInputValue:1.0 forPortTag:ClassicAnimationPatch::Ports::Duration];

  int frameCount = 10;
  [self setFrameRate:frameCount];

  for (int frame = 0; frame < frameCount; frame++) {
    [self evaluate];
  }

  FloatVec2 outputValue =
      [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

  XCTAssertEqual(FloatVec2(startValue), outputValue);

  [self setInputValue:endValue forPortTag:ClassicAnimationPatch::Ports::Number];
  for (int frame = 0; frame <= frameCount; frame++) {
    [self evaluate];
    outputValue =
        [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

    XCTAssertEqualWithAccuracy(outputsAtTenths[frame], outputValue.x, 0.00001);
    XCTAssertEqualWithAccuracy(outputsAtTenths[frame], outputValue.y, 0.00001);
  }
}

- (void)testVecTypeAnimationStaticComponent {
  auto proto = ClassicAnimationPatch();

  [self setPatch:*proto.prototypeByType<Type::VEC3>()];

  enum EasingFunction curve = EasingFunction::Linear;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0};

  // From start to end, the only change comes from Y component.
  Value startValue = FloatVec3{1.0, 0.0, 1.0};
  Value endValue = FloatVec3{1.0, 1.0, 1.0};

  [self setInputValue:curve forPortTag:ClassicAnimationPatch::Ports::Curve];
  [self setInputValue:startValue
           forPortTag:ClassicAnimationPatch::Ports::Number];
  [self setInputValue:1.0 forPortTag:ClassicAnimationPatch::Ports::Duration];

  int frameCount = 10;
  [self setFrameRate:frameCount];

  for (int frame = 0; frame < frameCount; frame++) {
    [self evaluate];
  }

  FloatVec3 outputValue =
      [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

  XCTAssertEqual(FloatVec3(startValue), outputValue);

  [self setInputValue:endValue forPortTag:ClassicAnimationPatch::Ports::Number];
  for (int frame = 0; frame <= frameCount; frame++) {
    [self evaluate];
    outputValue =
        [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];

    XCTAssertEqualWithAccuracy(1.0, outputValue.x, 0.00001);
    XCTAssertEqualWithAccuracy(outputsAtTenths[frame], outputValue.y, 0.00001);
    XCTAssertEqualWithAccuracy(1.0, outputValue.z, 0.00001);
  }
}

- (void)testNegativeDuration {
  Value startValue = 1.0;
  [self setInputValue:EasingFunction::Linear
           forPortTag:ClassicAnimationPatch::Ports::Curve];
  [self setInputValue:startValue
           forPortTag:ClassicAnimationPatch::Ports::Number];
  [self setInputValue:-1.0 forPortTag:ClassicAnimationPatch::Ports::Duration];

  [self evaluate];

  Float outputValue =
      [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];
  XCTAssertEqualWithAccuracy(Float(startValue), outputValue, 0.00001);
}

- (void)testZeroDuration {
  Value startValue = 1.0;
  [self setInputValue:EasingFunction::Linear
           forPortTag:ClassicAnimationPatch::Ports::Curve];
  [self setInputValue:startValue
           forPortTag:ClassicAnimationPatch::Ports::Number];
  [self setInputValue:0.0 forPortTag:ClassicAnimationPatch::Ports::Duration];

  [self evaluate];

  Float outputValue =
      [self getOutputValueForPortTag:ClassicAnimationPatch::Ports::Progress];
  XCTAssertEqualWithAccuracy(Float(startValue), outputValue, 0.00001);
}

@end
