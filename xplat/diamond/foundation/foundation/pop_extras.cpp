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

#include "pop_extras.h"

namespace diamond::engine {
static const Float b3_normalizationRange = 20.0;
static const Float b3_normalizationScale = 1.7;
static const Float b3_bouncinessNormalizedMin = 0.0;
static const Float b3_bouncinessNormalizedMax = 0.8;
static const Float b3_speedNormalizedMin = 0.5;
static const Float b3_speedNormalizedMax = 200;
static const Float b3_frictionInterpolationMax = 0.01;

static double normalize(Float value, Float startValue, Float endValue) {
  return (value - startValue) / (endValue - startValue);
}

static double projectNormal(Float n, Float start, Float end) {
  return start + (n * (end - start));
}

static double linear_interpolation(Float t, Float start, Float end) {
  return t * end + (1.f - t) * start;
}

static double quadraticOutInterpolation(Float t, Float start, Float end) {
  return linear_interpolation(2 * t - t * t, start, end);
}

static void quadraticSolve(
    const Float a,
    const Float b,
    const Float c,
    Float& x1,
    Float& x2) {
  Float discriminant = sqrt(b * b - 4 * a * c);
  x1 = (-b + discriminant) / (2 * a);
  x2 = (-b - discriminant) / (2 * a);
}

static double b3_friction1(Float x) {
  return (0.0007 * pow(x, 3)) - (0.031 * pow(x, 2)) + 0.64 * x + 1.28;
}

static double b3_friction2(Float x) {
  return (0.000044 * pow(x, 3)) - (0.006 * pow(x, 2)) + 0.36 * x + 2.;
}

static double b3_friction3(Float x) {
  return (0.00000045 * pow(x, 3)) - (0.000332 * pow(x, 2)) + 0.1078 * x + 5.84;
}

static double b3_nobounce(Float tension) {
  Float friction = 0;
  if (tension <= 18.) {
    friction = b3_friction1(tension);
  } else if (tension > 18 && tension <= 44) {
    friction = b3_friction2(tension);
  } else if (tension > 44) {
    friction = b3_friction3(tension);
  } else {
    assert(false);
  }
  return friction;
}

static const Float fromQCFriction(Float qcFriction) {
  return (25.0 + (((qcFriction - 8.0) / 2.0) * (25.0 - 19.0)));
}

static const Float fromQCTension(Float qcTension) {
  return (194.0 + (((qcTension - 30.0) / 50.0) * (375.0 - 194.0)));
}

static const Float fromPOPFriction(Float fbFriction) {
  return (8.0 + 2.0 * ((fbFriction - 25.0) / (25.0 - 19.0)));
}

static const Float fromPOPTension(Float fbTension) {
  return (30.0 + 50.0 * ((fbTension - 194.0) / (375.0 - 194.0)));
}

void convertSpeedAndBouncinessToFrictionAndTension(
    const Float speed,
    const Float bounciness,
    Float& friction,
    Float& tension) {
  Float b =
      normalize(bounciness / b3_normalizationScale, 0, b3_normalizationRange);
  b = projectNormal(b, b3_bouncinessNormalizedMin, b3_bouncinessNormalizedMax);

  Float s = normalize(speed / b3_normalizationScale, 0, b3_normalizationRange);

  tension = projectNormal(s, b3_speedNormalizedMin, b3_speedNormalizedMax);
  friction = quadraticOutInterpolation(
      b, b3_nobounce(tension), b3_frictionInterpolationMax);

  tension = fromQCTension(tension);
  friction = fromQCFriction(friction);
}

void convertTensionAndFrictionToBouncinessAndSpeed(
    const Float tension,
    const Float friction,
    Float& bounciness,
    Float& speed) {
  Float qcFriction = fromPOPFriction(friction);
  Float qcTension = fromPOPTension(tension);

  // Friction is a function of bounciness and tension, according to the
  // following: friction = quadraticOutInterpolation(b, b3_nobounce(tension),
  // b3_frictionInterpolationMax); Solve for bounciness, given a tension and
  // friction.

  Float nobounceTension = b3_nobounce(qcTension);
  Float bounciness1, bounciness2;

  quadraticSolve(
      (nobounceTension - b3_frictionInterpolationMax), // a
      2 * (b3_frictionInterpolationMax - nobounceTension), // b
      (nobounceTension - qcFriction), // c
      bounciness1, // x1
      bounciness2); // x2

  // Choose the quadratic solution within the normalized bounciness range
  Float projectedNormalizedBounciness =
      (bounciness2 < b3_bouncinessNormalizedMax) ? bounciness2 : bounciness1;
  Float projectedNormalizedSpeed = qcTension;

  // Reverse projection + normalization
  bounciness = ((b3_normalizationRange * b3_normalizationScale) /
                (b3_bouncinessNormalizedMax - b3_bouncinessNormalizedMin)) *
      (projectedNormalizedBounciness - b3_bouncinessNormalizedMin);
  speed = ((b3_normalizationRange * b3_normalizationScale) /
           (b3_speedNormalizedMax - b3_speedNormalizedMin)) *
      (projectedNormalizedSpeed - b3_speedNormalizedMin);
}

void convertResponseAndDampingFraction(
    const Float response,
    const Float dampingFraction,
    const Float mass,
    Float& tension,
    Float& friction,
    Float& bounciness,
    Float& speed) {
  // Zero response means there's no springiness at all.
  if (math::FloatIsZero(response)) {
    tension = 0.0;
    friction = 0.0;
    bounciness = 0.0;
    speed = 0.0;
    return;
  }

  tension = pow(2.0 * M_PI / response, 2.0) * mass;
  friction = 4.0 * M_PI * dampingFraction * mass / response;

  bounciness = 0.0;
  speed = 0.0;
  convertTensionAndFrictionToBouncinessAndSpeed(
      tension, friction, bounciness, speed);
}
} // namespace diamond::engine
