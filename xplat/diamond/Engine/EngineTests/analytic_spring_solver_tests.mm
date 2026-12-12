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

#import <XCTest/XCTest.h>

#include <algorithm>
#include <cmath>

#include <diamond/foundation/analytic_spring_solver.h>
#include <diamond/foundation/types.h>

using namespace diamond::engine;

namespace {
constexpr double kTol = 1e-6;

FloatVec4 vec(double value) {
  return FloatVec4{value, value, value, value};
}

AnalyticSpringState4d makeState(double p, double v) {
  AnalyticSpringState4d state;
  state.p = vec(p);
  state.v = vec(v);
  return state;
}
} // namespace

@interface AnalyticSpringSolverTest : XCTestCase
@end

@implementation AnalyticSpringSolverTest

#pragma mark - Closed-form correctness (matrix form vs direct formula)

- (void)testUnderdampedMatchesDirectClosedForm {
  const double k = 100.0;
  const double b = 10.0; // zeta = 0.5
  const double m = 1.0;
  const double x0 = 1.0;
  const double v0 = 0.0;
  const double dt = 0.1;

  AnalyticSpringSolver4d solver(k, b, m);
  AnalyticSpringState4d state = makeState(x0, v0);
  solver.advance(state, dt);

  // Independent direct evaluation of the underdamped closed form (a different
  // algebraic arrangement than the state-transition matrix the solver uses).
  const double wn = std::sqrt(k / m);
  const double zeta = b / (2.0 * std::sqrt(k * m));
  const double wd = wn * std::sqrt(1.0 - zeta * zeta);
  const double decay = std::exp(-zeta * wn * dt);
  const double A = x0;
  const double B = (v0 + zeta * wn * x0) / wd;
  const double expectedP =
      decay * (A * std::cos(wd * dt) + B * std::sin(wd * dt));
  const double expectedV = decay *
      ((B * wd - zeta * wn * A) * std::cos(wd * dt) -
       (A * wd + zeta * wn * B) * std::sin(wd * dt));

  XCTAssertEqualWithAccuracy(state.p.x, expectedP, kTol);
  XCTAssertEqualWithAccuracy(state.v.x, expectedV, kTol);
}

- (void)testCriticallyDampedMatchesDirectClosedForm {
  const double k = 100.0;
  const double m = 1.0;
  const double b = 2.0 * std::sqrt(k * m); // zeta = 1
  const double x0 = 1.0;
  const double v0 = 0.5;
  const double dt = 0.1;

  AnalyticSpringSolver4d solver(k, b, m);
  AnalyticSpringState4d state = makeState(x0, v0);
  solver.advance(state, dt);

  const double wn = std::sqrt(k / m);
  const double decay = std::exp(-wn * dt);
  const double expectedP = decay * (x0 + (v0 + wn * x0) * dt);
  const double expectedV = decay * (v0 - wn * (v0 + wn * x0) * dt);

  XCTAssertEqualWithAccuracy(state.p.x, expectedP, kTol);
  XCTAssertEqualWithAccuracy(state.v.x, expectedV, kTol);
}

- (void)testOverdampedMatchesDirectClosedForm {
  const double k = 100.0;
  const double b = 30.0; // zeta = 1.5
  const double m = 1.0;
  const double x0 = 1.0;
  const double v0 = -2.0;
  const double dt = 0.1;

  AnalyticSpringSolver4d solver(k, b, m);
  AnalyticSpringState4d state = makeState(x0, v0);
  solver.advance(state, dt);

  const double wn = std::sqrt(k / m);
  const double zeta = b / (2.0 * std::sqrt(k * m));
  const double disc = wn * std::sqrt(zeta * zeta - 1.0);
  const double r1 = -zeta * wn + disc;
  const double r2 = -zeta * wn - disc;
  const double c1 = (v0 - r2 * x0) / (r1 - r2);
  const double c2 = x0 - c1;
  const double expectedP = c1 * std::exp(r1 * dt) + c2 * std::exp(r2 * dt);
  const double expectedV =
      c1 * r1 * std::exp(r1 * dt) + c2 * r2 * std::exp(r2 * dt);

  XCTAssertEqualWithAccuracy(state.p.x, expectedP, kTol);
  XCTAssertEqualWithAccuracy(state.v.x, expectedV, kTol);
}

#pragma mark - Frame-rate independence (the core property)

- (void)testFrameRateIndependenceUnderdamped {
  AnalyticSpringSolver4d solver(200.0, 12.0, 1.0); // underdamped

  // One big step vs two half steps must land in the same place because the
  // closed-form state-transition is exact and composable.
  AnalyticSpringState4d single = makeState(1.0, 0.0);
  solver.advance(single, 0.1);

  AnalyticSpringState4d split = makeState(1.0, 0.0);
  solver.advance(split, 0.05);
  solver.advance(split, 0.05);

  XCTAssertEqualWithAccuracy(single.p.x, split.p.x, kTol);
  XCTAssertEqualWithAccuracy(single.v.x, split.v.x, kTol);
}

- (void)testFrameRateIndependenceWithIrregularSteps {
  AnalyticSpringSolver4d solver(200.0, 12.0, 1.0);

  // One step of 0.024 vs three irregular steps summing to 0.024.
  AnalyticSpringState4d single = makeState(1.0, 5.0);
  solver.advance(single, 0.024);

  AnalyticSpringState4d irregular = makeState(1.0, 5.0);
  solver.advance(irregular, 0.008);
  solver.advance(irregular, 0.010);
  solver.advance(irregular, 0.006);

  XCTAssertEqualWithAccuracy(single.p.x, irregular.p.x, kTol);
  XCTAssertEqualWithAccuracy(single.v.x, irregular.v.x, kTol);
}

#pragma mark - Physical behavior

- (void)testZeroDtIsIdentity {
  AnalyticSpringSolver4d solver(200.0, 20.0, 1.0);
  AnalyticSpringState4d state = makeState(1.0, 2.0);
  solver.advance(state, 0.0);
  XCTAssertEqualWithAccuracy(state.p.x, 1.0, kTol);
  XCTAssertEqualWithAccuracy(state.v.x, 2.0, kTol);
}

- (void)testCriticallyDampedDoesNotOvershoot {
  const double k = 200.0;
  const double m = 1.0;
  const double b = 2.0 * std::sqrt(k * m); // zeta = 1
  AnalyticSpringSolver4d solver(k, b, m);

  AnalyticSpringState4d state = makeState(1.0, 0.0);
  double previous = 1.0;
  for (int frame = 0; frame < 600; ++frame) {
    solver.advance(state, 1.0 / 240.0);
    // A critically damped spring released from rest decays monotonically and
    // never crosses past the target.
    XCTAssertGreaterThanOrEqual(state.p.x, -kTol);
    XCTAssertLessThanOrEqual(state.p.x, previous + kTol);
    previous = state.p.x;
  }
  XCTAssertEqualWithAccuracy(state.p.x, 0.0, 1e-3);
  XCTAssertEqualWithAccuracy(state.v.x, 0.0, 1e-3);
}

- (void)testUnderdampedOvershootsTarget {
  AnalyticSpringSolver4d solver(200.0, 8.0, 1.0); // low damping

  AnalyticSpringState4d state = makeState(1.0, 0.0);
  double minimum = 1.0;
  for (int frame = 0; frame < 1000; ++frame) {
    solver.advance(state, 1.0 / 240.0);
    minimum = std::min(minimum, state.p.x);
  }
  // An underdamped spring overshoots the target (displacement crosses below 0).
  XCTAssertLessThan(minimum, 0.0);
  // And still settles eventually.
  XCTAssertEqualWithAccuracy(state.p.x, 0.0, 1e-3);
}

- (void)testDegenerateSpringIsIdentity {
  // Zero stiffness => no restoring force => omegaN == 0 => identity step.
  AnalyticSpringSolver4d solver(0.0, 0.0, 1.0);
  AnalyticSpringState4d state = makeState(3.0, 1.0);
  solver.advance(state, 0.1);
  XCTAssertEqualWithAccuracy(state.p.x, 3.0, kTol);
  XCTAssertEqualWithAccuracy(state.v.x, 1.0, kTol);
}

#pragma mark - Vector components are solved independently

- (void)testPerComponentIndependence {
  AnalyticSpringSolver4d solver(150.0, 12.0, 1.0);
  const double dt = 0.1;
  const double positions[4] = {1.0, 2.0, -1.0, 0.5};
  const double velocities[4] = {0.0, -3.0, 4.0, 1.0};

  AnalyticSpringState4d full;
  full.p = FloatVec4{positions[0], positions[1], positions[2], positions[3]};
  full.v =
      FloatVec4{velocities[0], velocities[1], velocities[2], velocities[3]};
  solver.advance(full, dt);

  for (int i = 0; i < 4; ++i) {
    AnalyticSpringState4d one = makeState(positions[i], velocities[i]);
    solver.advance(one, dt);
    XCTAssertEqualWithAccuracy(full.p.valueForComponent(i), one.p.x, kTol);
    XCTAssertEqualWithAccuracy(full.v.valueForComponent(i), one.v.x, kTol);
  }
}

@end
