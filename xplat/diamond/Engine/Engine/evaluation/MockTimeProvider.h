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

#include <diamond/foundation/types.h>
#include "ITimeProvider.h"

namespace diamond::engine {

/// @file MockTimeProvider.h
/// @brief Mock Time Provider for Deterministic Testing
///
/// This mock implementation of ITimeProvider enables deterministic testing of
/// time-dependent code by giving tests full control over time progression.
///
/// ## Key Features
///
/// - **Frame-rate aware**: Automatically calculates frame duration from frame
/// rate
/// - **Precise control**: Advance time by exact milliseconds or by frame
/// - **Reset capability**: Reset time to epoch for clean test isolation
///
/// ## Usage Examples
///
/// ### Basic Usage
/// ```cpp
/// auto mockTime = std::make_shared<MockTimeProvider>();
/// EvalFrameState state(mockTime);
///
/// // Set frame rate (affects advanceOneFrame duration)
/// state.setFrameRate(60.0f);  // Propagates to mockTime
///
/// // Advance time and step
/// mockTime->advanceOneFrame();  // Advances by 1/60 = 16.67ms
/// state.step();
///
/// // Or advance by exact duration
/// mockTime->advance(std::chrono::milliseconds(100));
/// state.step();
/// ```
///
/// ### Test Isolation
/// ```cpp
/// - (void)setUp {
///   mockTime_ = std::make_shared<MockTimeProvider>();
///   state_ = std::make_unique<EvalFrameState>(mockTime_);
/// }
///
/// - (void)resetMockTimeProviderAndState {
///   mockTime_->reset();
///   state_->reset();
/// }
/// ```
///
/// ## Why Mock Time?
///
/// Without mock time, tests would need `sleep()` calls:
/// - Slow: Real delays (e.g., 100ms × many tests = slow suite)
/// - Flaky: Timing variations cause intermittent failures
/// - Imprecise: Hard to test exact frame boundaries
///
/// With mock time:
/// - Fast: Time advances instantly
/// - Deterministic: Same input = same output, always
/// - Precise: Test exact timing scenarios
///
/// @see ITimeProvider for the interface definition
/// @see BuiltinTest for how tests inject this mock

/// Mock time provider for tests that advances time based on frame rate.
class MockTimeProvider final : public ITimeProvider {
 public:
  TimePoint now() const override {
    return currentTime_;
  }

  /// Sets the frame rate for frame-based time advancement.
  void setFrameRate(float frameRate) override {
    frameRate_ = frameRate;
  }

  /// Advances the mock time by one frame (1/frameRate seconds).
  void advanceOneFrame() {
    if (frameRate_ > 0) {
      auto frameDuration =
          std::chrono::duration<double>(1.0 / static_cast<double>(frameRate_));
      currentTime_ +=
          std::chrono::duration_cast<Clock::duration>(frameDuration);
    }
  }

  /// Advances the mock time by the specified duration.
  void advance(std::chrono::milliseconds duration) {
    currentTime_ += duration;
  }

  /// Resets the mock time to epoch.
  void reset() {
    currentTime_ = TimePoint{};
  }

 private:
  TimePoint currentTime_{};
  float frameRate_{60.0f}; // Default 60 FPS
};

} // namespace diamond::engine
