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

#include "../Engine/builtins/FluidSpringAnimationPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface FluidSpringAnimationTest : BuiltinTest
@end

@implementation FluidSpringAnimationTest

- (Builtin)builtin {
  return Builtin::FLUID_SPRING_ANIMATION;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<FluidSpringAnimationPatch>();
}

#pragma mark - Helpers

// Seeds a fresh FLOAT spring at `from`, then sets `to` as the target and steps
// `frames` frames at `fps`, returning the resulting output value.
- (Float)floatSpringFrom:(Float)from
                      to:(Float)to
                response:(Float)response
                 damping:(Float)damping
                     fps:(Float)fps
                  frames:(int)frames {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setFrameRate:fps];
  [self setInputValue:Value(response)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(damping)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];

  [self setInputValue:Value(from)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate]; // first frame jumps to the input value

  [self setInputValue:Value(to)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  for (int i = 0; i < frames; ++i) {
    [self evaluate];
  }
  return (Float)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
}

#pragma mark - Settling

- (void)testFirstFrameJumpsToValue {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setInputValue:Value(42.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];
  Float output = (Float)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertEqualWithAccuracy(output, 42.0, 1e-9);
}

- (void)testSettlesToTarget {
  const Float settled = [self floatSpringFrom:0.0
                                           to:100.0
                                     response:0.5
                                      damping:0.825
                                          fps:60
                                       frames:600];
  XCTAssertEqualWithAccuracy(settled, 100.0, 1e-3);
}

- (void)testUnderdampedOvershootsThenSettles {
  // Low damping should overshoot the target before settling.
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.4)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(0.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];
  [self setInputValue:Value(1.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];

  Float maximum = 0.0;
  for (int i = 0; i < 600; ++i) {
    [self evaluate];
    maximum = std::max(
        maximum,
        (Float)[self
            getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output]);
  }
  XCTAssertGreaterThan(maximum, 1.0); // overshot the target
  Float settled = (Float)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertEqualWithAccuracy(settled, 1.0, 1e-3);
}

#pragma mark - Frame-rate independence

// Independent closed-form evaluation of an underdamped spring's value at time
// `t`, used to prove the patch lands on the exact analytic value regardless of
// frame rate.
- (Float)expectedUnderdampedValueFrom:(Float)from
                                   to:(Float)to
                             response:(Float)response
                              damping:(Float)damping
                               atTime:(Float)t {
  const double wn = 2.0 * M_PI / response;
  const double zeta = damping;
  const double x0 = from - to; // displacement from target
  const double v0 = 0.0;
  const double wd = wn * std::sqrt(1.0 - zeta * zeta);
  const double decay = std::exp(-zeta * wn * t);
  const double A = x0;
  const double B = (v0 + zeta * wn * x0) / wd;
  const double x = decay * (A * std::cos(wd * t) + B * std::sin(wd * t));
  return to + x;
}

// At 60fps and 120fps the patch must land on the SAME exact analytic value at
// the same elapsed time (0.3s), because the closed-form solver is exact for any
// dt. These are separate test methods so each gets fresh patch state.
- (void)testMatchesAnalyticValueAt60fps {
  const Float value = [self floatSpringFrom:0.0
                                         to:1.0
                                   response:0.5
                                    damping:0.825
                                        fps:60
                                     frames:18]; // 0.3s
  const Float expected = [self expectedUnderdampedValueFrom:0.0
                                                         to:1.0
                                                   response:0.5
                                                    damping:0.825
                                                     atTime:0.3];
  XCTAssertEqualWithAccuracy(value, expected, 1e-3);
}

- (void)testMatchesAnalyticValueAt120fps {
  const Float value = [self floatSpringFrom:0.0
                                         to:1.0
                                   response:0.5
                                    damping:0.825
                                        fps:120
                                     frames:36]; // 0.3s
  const Float expected = [self expectedUnderdampedValueFrom:0.0
                                                         to:1.0
                                                   response:0.5
                                                    damping:0.825
                                                     atTime:0.3];
  XCTAssertEqualWithAccuracy(value, expected, 1e-3);
}

#pragma mark - Retargeting / interruption

- (void)testRetargetingMidFlight {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.825)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(0.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];

  // Animate toward 100, but only part way.
  [self setInputValue:Value(100.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  for (int i = 0; i < 6; ++i) {
    [self evaluate];
  }
  Float midFlight = (Float)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertGreaterThan(midFlight, 0.0);
  XCTAssertLessThan(midFlight, 100.0);

  // Retarget to 50 while in flight; it should settle there.
  [self setInputValue:Value(50.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  for (int i = 0; i < 600; ++i) {
    [self evaluate];
  }
  Float settled = (Float)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertEqualWithAccuracy(settled, 50.0, 1e-3);
}

#pragma mark - Gesture velocity handoff

- (void)testGestureVelocityHandoff {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.825)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(0.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];

  // Gesture is active and held at 0 with a positive lift-off velocity.
  [self setInputValue:Value(true)
           forPortTag:FluidSpringAnimationPatch::Ports::GestureActive];
  [self setInputValue:Value(800.0)
           forPortTag:FluidSpringAnimationPatch::Ports::GestureVelocity];
  [self evaluate];

  // Release the gesture; the spring keeps the lift-off velocity, so it carries
  // past the target (0) before springing back.
  [self setInputValue:Value(false)
           forPortTag:FluidSpringAnimationPatch::Ports::GestureActive];

  Float maximum = 0.0;
  for (int i = 0; i < 600; ++i) {
    [self evaluate];
    maximum = std::max(
        maximum,
        (Float)[self
            getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output]);
  }
  XCTAssertGreaterThan(maximum, 0.0); // lift-off velocity moved it past target
  Float settled = (Float)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertEqualWithAccuracy(settled, 0.0, 1e-3); // returns to target
}

#pragma mark - Type variants

- (void)testSettlesVec2 {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::VEC2>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.825)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(FloatVec2{0.0, 0.0})
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];
  [self setInputValue:Value(FloatVec2{100.0, 200.0})
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  for (int i = 0; i < 600; ++i) {
    [self evaluate];
  }
  FloatVec2 settled = (FloatVec2)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertEqualWithAccuracy(settled.x, 100.0, 1e-3);
  XCTAssertEqualWithAccuracy(settled.y, 200.0, 1e-3);
}

- (void)testSettlesVec4 {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::VEC4>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.825)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(FloatVec4{0.0, 0.0, 0.0, 0.0})
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];
  [self setInputValue:Value(FloatVec4{1.0, 2.0, 3.0, 4.0})
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  for (int i = 0; i < 600; ++i) {
    [self evaluate];
  }
  FloatVec4 settled = (FloatVec4)
      [self getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Output];
  XCTAssertEqualWithAccuracy(settled.x, 1.0, 1e-3);
  XCTAssertEqualWithAccuracy(settled.y, 2.0, 1e-3);
  XCTAssertEqualWithAccuracy(settled.z, 3.0, 1e-3);
  XCTAssertEqualWithAccuracy(settled.w, 4.0, 1e-3);
}

#pragma mark - Settled output

- (void)testSettledOutput {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.825)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(0.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];

  // First frame jumps to the value and is at rest: settled.
  [self evaluate];
  XCTAssertTrue((bool)[self
      getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Settled]);

  // Retarget: the spring is now in flight, so it is not settled.
  [self setInputValue:Value(100.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];
  XCTAssertFalse((bool)[self
      getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Settled]);

  // Once it has come to rest at the target, it is settled again.
  for (int i = 0; i < 600; ++i) {
    [self evaluate];
  }
  XCTAssertTrue((bool)[self
      getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Settled]);
}

- (void)testNotSettledWhileGestureActive {
  [self setPatch:*FluidSpringAnimationPatch().prototypeByType<Type::FLOAT>()];
  [self setFrameRate:60];
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringAnimationPatch::Ports::Response];
  [self setInputValue:Value(0.825)
           forPortTag:FluidSpringAnimationPatch::Ports::Damping];
  [self setInputValue:Value(0.0)
           forPortTag:FluidSpringAnimationPatch::Ports::Number];
  [self evaluate];

  // An active gesture is driving the value, so it is not settled.
  [self setInputValue:Value(true)
           forPortTag:FluidSpringAnimationPatch::Ports::GestureActive];
  [self evaluate];
  XCTAssertFalse((bool)[self
      getOutputValueForPortTag:FluidSpringAnimationPatch::Ports::Settled]);
}

@end
