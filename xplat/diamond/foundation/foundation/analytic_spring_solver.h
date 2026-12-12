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

// Analytical, closed-form damped-harmonic-oscillator spring solver.
// Unlike the RK4 numerical integrator in spring_solver.h, this solver evaluates
// the exact closed-form solution of  m*x'' + c*x' + k*x = 0  over a single time
// step (x is the displacement from the spring's target). Because the closed
// form is exact and composable -- the state-transition satisfies
// Phi(t1 + t2) = Phi(t1) * Phi(t2) -- advancing by dt each frame produces the
// mathematically exact trajectory sampled at those frame times. The result is
// therefore independent of frame rate / timestep size, mirroring Apple's
// SwiftUI spring (which is also a closed-form solution).
// The per-frame update is the 2x2 state-transition matrix [[a11, a12],
// [a21, a22]] evaluated at t = dt, applied to (displacement, velocity). The
// matrix entries are scalars derived from the (scalar) natural frequency and
// damping ratio, so they are computed once and applied across all vector
// components.

#pragma once

#include <cmath>

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {

template <typename T>
struct AnalyticSpringState {
  T p; // displacement from target (value - target)
  T v; // velocity
};

using AnalyticSpringState2d = AnalyticSpringState<FloatVec2>;
using AnalyticSpringState3d = AnalyticSpringState<FloatVec3>;
using AnalyticSpringState4d = AnalyticSpringState<FloatVec4>;

template <typename T>
class AnalyticSpringSolver {
  double _k = 0.0; // stiffness (tension)
  double _b = 0.0; // damping coefficient (friction)
  double _m = 1.0; // mass

  // Derived from the constants above.
  double _omegaN = 0.0; // undamped natural frequency, sqrt(k/m)
  double _zeta = 0.0; // damping ratio, c / (2*sqrt(k*m))

  // Within this band around zeta == 1 we use the critically-damped solution to
  // avoid the underdamped branch dividing by a near-zero damped frequency.
  static constexpr double kCriticalEpsilon = 1e-6;

 public:
  AnalyticSpringSolver() = default;

  AnalyticSpringSolver(double k, double b, double m = 1.0) {
    setConstants(k, b, m);
  }

  void setConstants(double k, double b, double m) {
    _k = k;
    _b = b;
    _m = (m > 0.0) ? m : 1.0;
    _omegaN = std::sqrt(_k / _m);
    const double denom = 2.0 * std::sqrt(_k * _m);
    _zeta = (denom > 0.0) ? (_b / denom) : 0.0;
  }

  double omegaN() const {
    return _omegaN;
  }

  double zeta() const {
    return _zeta;
  }

  // Advances the state (displacement p, velocity v) forward by dt using the
  // exact closed-form state-transition. Mutates the state in place.
  void advance(AnalyticSpringState<T>& state, double dt) const {
    if (!(dt > 0.0) || _omegaN <= 0.0) {
      // Identity step: a zero/negative/NaN dt or a degenerate spring leaves the
      // state untouched.
      return;
    }

    double a11 = 0.0;
    double a12 = 0.0;
    double a21 = 0.0;
    double a22 = 0.0;
    computeTransition(dt, a11, a12, a21, a22);

    const T p0 = state.p;
    const T v0 = state.v;

    state.p = killNaNs(p0 * a11 + v0 * a12);
    state.v = killNaNs(p0 * a21 + v0 * a22);
  }

 private:
  // Fills the 2x2 state-transition matrix entries for a step of length dt.
  void computeTransition(
      double dt,
      double& a11,
      double& a12,
      double& a21,
      double& a22) const {
    const double wn = _omegaN;
    const double zeta = _zeta;

    if (zeta < 1.0 - kCriticalEpsilon) {
      // Underdamped.
      const double wd = wn * std::sqrt(1.0 - zeta * zeta);
      const double decay = std::exp(-zeta * wn * dt);
      const double c = std::cos(wd * dt);
      const double s = std::sin(wd * dt);
      const double sOverWd = s / wd;

      a11 = decay * (c + zeta * wn * sOverWd);
      a12 = decay * sOverWd;
      a21 = decay * (-(wn * wn) * sOverWd);
      a22 = decay * (c - zeta * wn * sOverWd);
    } else if (zeta <= 1.0 + kCriticalEpsilon) {
      // Critically damped.
      const double decay = std::exp(-wn * dt);

      a11 = decay * (1.0 + wn * dt);
      a12 = decay * dt;
      a21 = decay * (-(wn * wn) * dt);
      a22 = decay * (1.0 - wn * dt);
    } else {
      // Overdamped. Two distinct negative real roots r1 > r2.
      const double disc = wn * std::sqrt(zeta * zeta - 1.0);
      const double r1 = -zeta * wn + disc;
      const double r2 = -zeta * wn - disc;
      const double e1 = std::exp(r1 * dt);
      const double e2 = std::exp(r2 * dt);
      const double invDen = 1.0 / (r1 - r2); // r1 - r2 == 2*disc > 0

      a11 = (r1 * e2 - r2 * e1) * invDen;
      a12 = (e1 - e2) * invDen;
      a21 = (r1 * r2) * (e2 - e1) * invDen;
      a22 = (r1 * e1 - r2 * e2) * invDen;
    }
  }
};

using AnalyticSpringSolver2d = AnalyticSpringSolver<FloatVec2>;
using AnalyticSpringSolver3d = AnalyticSpringSolver<FloatVec3>;
using AnalyticSpringSolver4d = AnalyticSpringSolver<FloatVec4>;

} // namespace diamond::engine
