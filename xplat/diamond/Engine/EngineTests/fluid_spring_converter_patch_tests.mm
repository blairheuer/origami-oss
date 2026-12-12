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

#include "../Engine/builtins/FluidSpringConverterPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface FluidSpringConverterTest : BuiltinTest
@end

@implementation FluidSpringConverterTest

- (Builtin)builtin {
  return Builtin::FLUID_SPRING_CONVERTER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<FluidSpringConverterPatch>();
}

- (void)convertDuration:(Float)duration
                 bounce:(Float)bounce
       expectedResponse:(Float)expectedResponse
        expectedDamping:(Float)expectedDamping {
  [self setInputValue:Value(duration)
           forPortTag:FluidSpringConverterPatch::Ports::Duration];
  [self setInputValue:Value(bounce)
           forPortTag:FluidSpringConverterPatch::Ports::Bounce];
  [self evaluate];

  const Float response = (Float)[self
      getOutputValueForPortTag:FluidSpringConverterPatch::Ports::Response];
  const Float damping = (Float)
      [self getOutputValueForPortTag:FluidSpringConverterPatch::Ports::Damping];

  XCTAssertEqualWithAccuracy(response, expectedResponse, 1e-6);
  XCTAssertEqualWithAccuracy(damping, expectedDamping, 1e-6);
}

// Response always equals duration; bounce == 0 is critically damped (zeta = 1).
- (void)testNoBounceIsCriticallyDamped {
  [self convertDuration:0.5
                 bounce:0.0
       expectedResponse:0.5
        expectedDamping:1.0];
}

// Positive bounce reduces damping: damping = 1 - bounce.
- (void)testPositiveBounce {
  [self convertDuration:0.4
                 bounce:0.3
       expectedResponse:0.4
        expectedDamping:0.7];
}

// Negative bounce is overdamped: damping = 1 / (1 + bounce).
- (void)testNegativeBounceIsOverdamped {
  [self convertDuration:0.6
                 bounce:-0.5
       expectedResponse:0.6
        expectedDamping:2.0];
}

// Bounce of 1 is undamped (zeta = 0).
- (void)testMaxBounceIsUndamped {
  [self convertDuration:0.5
                 bounce:1.0
       expectedResponse:0.5
        expectedDamping:0.0];
}

// Bounce above 1 is clamped to 1.
- (void)testBounceClampedHigh {
  [self convertDuration:0.5
                 bounce:2.0
       expectedResponse:0.5
        expectedDamping:0.0];
}

// Bounce at/below -1 is clamped; the denominator is floored so the (very
// overdamped) result stays finite rather than infinite.
- (void)testBounceClampedLow {
  [self setInputValue:Value(0.5)
           forPortTag:FluidSpringConverterPatch::Ports::Duration];
  [self setInputValue:Value(-2.0)
           forPortTag:FluidSpringConverterPatch::Ports::Bounce];
  [self evaluate];
  const Float damping = (Float)
      [self getOutputValueForPortTag:FluidSpringConverterPatch::Ports::Damping];
  XCTAssertGreaterThan(damping, 100.0); // strongly overdamped
  XCTAssertTrue(std::isfinite(damping)); // and finite, not infinite
}

// Negative duration is clamped to zero.
- (void)testNegativeDurationClampedToZero {
  [self convertDuration:-1.0
                 bounce:0.0
       expectedResponse:0.0
        expectedDamping:1.0];
}

@end
