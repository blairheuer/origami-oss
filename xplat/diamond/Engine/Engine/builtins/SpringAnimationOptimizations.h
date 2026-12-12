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

#pragma once

#include <algorithm>
#include <array>
#include <cmath>

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>

#ifdef __ARM_NEON
#include <arm_neon.h>
#endif

namespace diamond::engine {

// Fast spring physics solver optimized for mobile performance
class FastSpringPhysics {
 private:
  // Spring constants
  double k_, b_, m_;
  double k_over_m_, b_over_m_;

  // Solver parameters
  static constexpr float SOLVER_DT = 0.001f;
  static constexpr float MAX_SOLVER_DT = 30.0f;
  static constexpr int MAX_STEPS_PER_FRAME = 50;

  // State arrays aligned for SIMD
  alignas(16) float position_[4];
  alignas(16) float velocity_[4];
  alignas(16) float target_[4];
  float accumulated_time_;

 public:
  FastSpringPhysics() : k_(0.0), b_(0.0), m_(1.0), accumulated_time_(0.0f) {
    updateConstants();
    reset();
  }

  void setConstants(double k, double b, double m) {
    k_ = k;
    b_ = b;
    m_ = m;
    updateConstants();
  }

  void reset() {
    std::fill_n(position_, 4, 0.0f);
    std::fill_n(velocity_, 4, 0.0f);
    std::fill_n(target_, 4, 0.0f);
    accumulated_time_ = 0.0f;
  }

  // Main solve function - optimized for FloatVec4
  void solve(
      const FloatVec4& target,
      const FloatVec4& current,
      const FloatVec4& velocity,
      float dt) {
    // Update target
    target_[0] = target.x;
    target_[1] = target.y;
    target_[2] = target.z;
    target_[3] = target.w;

    // Set displacement from target
    position_[0] = target.x - current.x;
    position_[1] = target.y - current.y;
    position_[2] = target.z - current.z;
    position_[3] = target.w - current.w;

    // Set velocity
    velocity_[0] = velocity.x;
    velocity_[1] = velocity.y;
    velocity_[2] = velocity.z;
    velocity_[3] = velocity.w;

    // Advance simulation
    advance(dt);
  }

  FloatVec4 getPosition() const {
    std::array<float, 4> result{};

#ifdef __ARM_NEON
    float32x4_t target_vec = vld1q_f32(target_);
    float32x4_t position_vec = vld1q_f32(position_);
    float32x4_t result_vec = vsubq_f32(target_vec, position_vec);
    vst1q_f32(result.data(), result_vec);
#else
    result[0] = target_[0] - position_[0];
    result[1] = target_[1] - position_[1];
    result[2] = target_[2] - position_[2];
    result[3] = target_[3] - position_[3];
#endif

    // Handle numerical issues
    for (int i = 0; i < 4; ++i) {
      if (!std::isfinite(result[i])) {
        result[i] = target_[i];
      }
    }

    return FloatVec4{result[0], result[1], result[2], result[3]};
  }

  FloatVec4 getVelocity() const {
    return FloatVec4{velocity_[0], velocity_[1], velocity_[2], velocity_[3]};
  }

 private:
  void updateConstants() {
    if (m_ > 0.0) {
      k_over_m_ = k_ / m_;
      b_over_m_ = b_ / m_;
    } else {
      k_over_m_ = 0.0;
      b_over_m_ = 0.0;
    }
  }

  void advance(float dt) {
    if (dt > MAX_SOLVER_DT) {
      reset();
      return;
    }

    accumulated_time_ += dt;

    // Adaptive stepping
    const int steps = std::min(
        static_cast<int>(accumulated_time_ / SOLVER_DT), MAX_STEPS_PER_FRAME);

    if (steps > 0) {
      const float step_dt = accumulated_time_ / steps;

      for (int i = 0; i < steps; ++i) {
        integrateEuler(step_dt);
      }

      accumulated_time_ -= steps * step_dt;
    }
  }

  void integrateEuler(float dt) {
#ifdef __ARM_NEON
    float32x4_t pos_vec = vld1q_f32(position_);
    float32x4_t vel_vec = vld1q_f32(velocity_);

    // Constants
    float32x4_t k_over_m_vec = vdupq_n_f32(static_cast<float>(k_over_m_));
    float32x4_t b_over_m_vec = vdupq_n_f32(static_cast<float>(b_over_m_));
    float32x4_t dt_vec = vdupq_n_f32(dt);

    // Compute acceleration: a = -k/m * p - b/m * v
    float32x4_t spring_force = vmulq_f32(k_over_m_vec, pos_vec);
    float32x4_t damping_force = vmulq_f32(b_over_m_vec, vel_vec);
    float32x4_t accel = vsubq_f32(vnegq_f32(spring_force), damping_force);

    // Euler integration
    vel_vec = vmlaq_f32(vel_vec, accel, dt_vec);
    pos_vec = vmlaq_f32(pos_vec, vel_vec, dt_vec);

    vst1q_f32(velocity_, vel_vec);
    vst1q_f32(position_, pos_vec);
#else
    // Scalar fallback
    for (int i = 0; i < 4; ++i) {
      float accel = -k_over_m_ * position_[i] - b_over_m_ * velocity_[i];
      velocity_[i] += accel * dt;
      position_[i] += velocity_[i] * dt;
    }
#endif
  }
};

// Optimized spring animation wrapper that replaces SpringAnimationWrapper
class OptimizedSpringAnimationWrapper {
 private:
  FastSpringPhysics physics_;
  Value velocity_ = 0.;
  Value value_ = 0.;

 public:
  void setConstants(double k, double b, double m) {
    physics_.setConstants(k, b, m);
  }

  void solve(
      const Value& target,
      const Value& value,
      const Value& velocity,
      const Float time,
      const Float dt) {
    FloatVec4 vecTarget = target;
    FloatVec4 vecValue = value;
    FloatVec4 vecVelocity = velocity;

    physics_.solve(vecTarget, vecValue, vecVelocity, dt);

    value_ = physics_.getPosition();
    velocity_ = physics_.getVelocity();

    // Apply NaN protection
    velocity_ = killNaNs(velocity_);
    value_ = killNaNs(value_);
  }

  Value velocity() const {
    return velocity_;
  }

  Value value() const {
    return value_;
  }
};

} // namespace diamond::engine
