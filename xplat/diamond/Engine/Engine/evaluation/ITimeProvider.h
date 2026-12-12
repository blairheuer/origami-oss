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

namespace diamond::engine {

/// @file ITimeProvider.h
/// @brief Time Provider Pattern for Dependency Injection
///
/// This file defines the time provider abstraction used throughout the engine
/// to enable deterministic testing of time-dependent code.
///
/// ## Design Pattern
///
/// The Time Provider pattern is a form of dependency injection that abstracts
/// time access behind an interface. This allows:
///
/// 1. **Production code** to use real system time via `RealTimeProvider`
/// 2. **Test code** to use controllable mock time via `MockTimeProvider`
///
/// ## Usage
///
/// ### Production Code
/// ```cpp
/// // Default: uses RealTimeProvider (real system clock)
/// EvalFrameState state;
///
/// // Or explicitly:
/// auto evaluator = Evaluator(..., makeDefaultTimeProvider());
/// ```
///
/// ### Test Code
/// ```cpp
/// auto mockTime = std::make_shared<MockTimeProvider>();
/// EvalFrameState state(mockTime);
///
/// // Control time progression
/// mockTime->advanceOneFrame();  // Advance by 1/frameRate seconds
/// mockTime->advance(std::chrono::milliseconds(100));  // Advance by 100ms
/// ```
///
/// ## Benefits
///
/// - **Deterministic tests**: No flaky tests due to timing variations
/// - **Fast tests**: No need for `sleep()` calls; time advances instantly
/// - **Precise control**: Test exact timing scenarios (e.g., frame boundaries)
///
/// @see MockTimeProvider in EngineTests/MockTimeProvider.h for test
/// implementation

/// Interface for providing time, allowing tests to inject mock implementations.
class ITimeProvider {
 public:
  using Clock = std::chrono::steady_clock;
  using TimePoint = std::chrono::time_point<Clock>;

  virtual ~ITimeProvider() = default;

  /// Returns the current time.
  virtual TimePoint now() const = 0;

  /// Sets the frame rate (used by mock implementations).
  /// Default implementation does nothing.
  virtual void setFrameRate(float /*frameRate*/) {}
};

/// Production implementation that uses the real system clock.
class RealTimeProvider final : public ITimeProvider {
 public:
  TimePoint now() const override {
    return Clock::now();
  }
};

/// Creates a default time provider (RealTimeProvider).
inline std::shared_ptr<ITimeProvider> makeDefaultTimeProvider() {
  return std::make_shared<RealTimeProvider>();
}

} // namespace diamond::engine
