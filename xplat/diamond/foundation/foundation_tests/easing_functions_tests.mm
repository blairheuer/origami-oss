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

#import <vector>

#import <XCTest/XCTest.h>

#import <diamond/foundation/easing_functions.h>

using namespace diamond::engine;

@interface EasingFunctionTest : XCTestCase

@end

@implementation EasingFunctionTest

- (void)testEaseConvergence:(enum EasingFunction)curve {
  // When we're 1.0E-8 away from and end, we should be at least 1.0E-7 away in
  // value

  const Float backoff = 1.0E-8;
  // Maximum slope going into 0 or 1
  const Float slopeAllowance = 1.0E2;

  const Float test0 = 0.0 + backoff;
  const Float test1 = 1.0 - backoff;

  const Float near0 = ease<Float>(curve, 0.0, 1.0, test0);
  XCTAssertEqualWithAccuracy(near0, 0.0, slopeAllowance * backoff);

  const Float near1 = ease<Float>(curve, 0.0, 1.0, test1);
  XCTAssertEqualWithAccuracy(near1, 1.0, slopeAllowance * backoff);
}

- (void)testEase:(enum EasingFunction)curve
         startValue:(Float)startValue
           endValue:(Float)endValue
    outputsAtTenths:(std::vector<Float>)outputsAtTenths {
  std::vector<Float> actual(11);
  for (int i = 0; i <= 10; i++) {
    actual[i] = ease(curve, startValue, endValue, i / 10.0);
  }

  for (int i = 0; i <= 10; i++) {
    Float expected = outputsAtTenths[i];
    Float result = actual[i];
    XCTAssertEqualWithAccuracy(expected, result, 0.00001);
  }
}

- (void)testCurveLinear {
  enum EasingFunction curve = EasingFunction::Linear;
  std::vector<Float> outputsAtTenths = {
      0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testQuadraticIn {
  enum EasingFunction curve = EasingFunction::QuadraticIn;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.010000,
      0.040000,
      0.090000,
      0.160000,
      0.250000,
      0.360000,
      0.490000,
      0.640000,
      0.810000,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testQuadraticOut {
  enum EasingFunction curve = EasingFunction::QuadraticOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.190000,
      0.360000,
      0.510000,
      0.640000,
      0.750000,
      0.840000,
      0.910000,
      0.960000,
      0.990000,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testQuadraticInOut {
  enum EasingFunction curve = EasingFunction::QuadraticInOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.020000,
      0.080000,
      0.180000,
      0.320000,
      0.500000,
      0.680000,
      0.820000,
      0.920000,
      0.980000,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testCubicIn {
  enum EasingFunction curve = EasingFunction::CubicIn;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.001000,
      0.008000,
      0.027000,
      0.064000,
      0.125000,
      0.216000,
      0.343000,
      0.512000,
      0.729000,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testCubicOut {
  enum EasingFunction curve = EasingFunction::CubicOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.271000,
      0.488000,
      0.657000,
      0.784000,
      0.875000,
      0.936000,
      0.973000,
      0.992000,
      0.999000,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testCubicInOut {
  enum EasingFunction curve = EasingFunction::CubicInOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.004000,
      0.032000,
      0.108000,
      0.256000,
      0.500000,
      0.744000,
      0.892000,
      0.968000,
      0.996000,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testExponentialIn {
  enum EasingFunction curve = EasingFunction::ExponentialIn;
  std::vector<Float> outputsAtTenths = {
      0,
      0.000977,
      0.002932,
      0.006842,
      0.014662,
      0.030303,
      0.061583,
      0.124144,
      0.249266,
      0.499511,
      1};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testExponentialOut {
  enum EasingFunction curve = EasingFunction::ExponentialOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.500488,
      0.750733,
      0.875855,
      0.938416,
      0.969696,
      0.985337,
      0.993157,
      0.997067,
      0.999022,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testExponentialInOut {
  enum EasingFunction curve = EasingFunction::ExponentialInOut;
  std::vector<Float> outputsAtTenths = {
      0,
      0.001466,
      0.007331,
      0.030791,
      0.124633,
      0.5,
      0.875366,
      0.969208,
      0.992668,
      0.998533,
      1};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testSinusoidalIn {
  enum EasingFunction curve = EasingFunction::SinusoidalIn;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.012312,
      0.048943,
      0.108993,
      0.190983,
      0.292893,
      0.412215,
      0.546009,
      0.690983,
      0.843566,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testSinusoidalOut {
  enum EasingFunction curve = EasingFunction::SinusoidalOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.156434,
      0.309017,
      0.453991,
      0.587785,
      0.707107,
      0.809017,
      0.891007,
      0.951057,
      0.987688,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testSinusoidalInOut {
  enum EasingFunction curve = EasingFunction::SinusoidalInOut;
  std::vector<Float> outputsAtTenths = {
      0.000000,
      0.024472,
      0.095491,
      0.206107,
      0.345492,
      0.500000,
      0.654509,
      0.793893,
      0.904509,
      0.975528,
      1.000000};
  [self testEase:curve
           startValue:0.0
             endValue:1.0
      outputsAtTenths:outputsAtTenths];
  [self testEaseConvergence:curve];
}

- (void)testInvalidCurveDefaultsToLinear {
  enum EasingFunction invalidCurve = static_cast<enum EasingFunction>(
      static_cast<Integer>(EasingFunction::SinusoidalInOut) + 1);
  const Float startValue = 0.0f;
  const Float endValue = 1.0f;
  const Float percent = 0.5f;

  const Float expected = easeLinear(startValue, endValue, percent);
  const Float result = ease(invalidCurve, startValue, endValue, percent);

  XCTAssertEqualWithAccuracy(expected, result, 0.00001);
}

@end
