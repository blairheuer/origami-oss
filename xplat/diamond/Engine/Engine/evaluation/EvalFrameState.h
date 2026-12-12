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

#include <chrono>
#include <memory>

#include <diamond/foundation/types.h>
#include "ITimeProvider.h"

namespace diamond::engine {

/// @class EvalFrameState
/// @brief Tracks frame timing and state for the evaluation loop.
///
/// This class manages frame timing, including frame number, frame rate,
/// frame time, and delta time calculations.
///
/// ## Time Provider Integration
///
/// EvalFrameState uses the Time Provider pattern for dependency injection,
/// allowing tests to control time deterministically without sleep delays.
///
/// ### Production Usage (Real Time)
/// ```cpp
/// // Uses RealTimeProvider by default
/// EvalFrameState state;
/// state.setFrameRate(60.0f);
///
/// while (running) {
///   state.step();  // Uses real system clock for delta time
///   evaluateFrame(state.frameDeltaTime());
/// }
/// ```
///
/// ### Test Usage (Mock Time)
/// ```cpp
/// auto mockTime = std::make_shared<MockTimeProvider>();
/// EvalFrameState state(mockTime);
/// state.setFrameRate(60.0f);
///
/// // Advance mock time before stepping for deterministic delta times
/// mockTime->advanceOneFrame();  // Advances by 1/60 seconds
/// state.step();
/// EXPECT_EQ(state.frameDeltaTime(), 1.0f/60.0f);
/// ```
///
/// @see ITimeProvider for the time abstraction interface
/// @see MockTimeProvider for the test implementation

class EvalFrameState final {
 public:
  /// Constructor with optional time provider.
  /// If not provided, uses the real system clock (RealTimeProvider).
  explicit EvalFrameState(
      std::shared_ptr<ITimeProvider> timeProvider = nullptr);

#pragma mark - Getters

  // The current frame number.
  FrameNumber frameNumber(void) const;

  // The current frame rate.
  Float frameRate(void) const;

  // The current frame time.
  Float frameTime(void) const;

  // The current frame delta time.
  Float frameDeltaTime(void) const;

#pragma mark - Setters

  // Advances state to the next frame.
  void step(void);

  // Resets state to initial state.
  void reset(void);

  // Updates with the desired frame rate.
  void setFrameRate(Float frameRate);

  // Set paused state.
  void setIsPaused(bool paused);

  // Replaces the time provider (used by tests to inject MockTimeProvider).
  void setTimeProvider(std::shared_ptr<ITimeProvider> timeProvider);

 private:
  // Time provider for getting current time (allows mocking in tests).
  std::shared_ptr<ITimeProvider> timeProvider_;

  // The current frame number. Initial will be 1 because we always increment at
  // the start of a frame.
  FrameNumber frameNumber_ = 0;

  // The frame rate, i.e. how many frames per second we attempt to evaluate.
  Float frameRate_ = 60.;

  // The current frame time.
  Float frameTime_ = 0.0;

  // Paused state
  bool isPaused_ = false;

  // Track when it's resuming from pause
  bool wasPaused_ = false;

  // The amount of time per frame.
  Float frameDeltaTime_ = 1. / frameRate_;

  // Time tracking for accurate frame deltas.
  ITimeProvider::TimePoint lastStepTime_{};
};
} // namespace diamond::engine
