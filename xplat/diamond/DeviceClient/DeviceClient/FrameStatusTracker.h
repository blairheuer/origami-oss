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
#include <condition_variable>
#include <memory>
#include <mutex>

namespace diamond::client {

enum class FrameStatus {
  computingInEngine = 0,
  renderingInRenderer = 1,
  rendered = 2,
};

/// Class that tracks the lifecycle of a frame.
class FrameStatusTracker final {
 public:
  FrameStatusTracker();

  /// Returns the current status of the frame.
  [[nodiscard]] FrameStatus status(void) const;

  /// Sets the current status of the frame.
  void setStatus(const FrameStatus);

  /// Returns whether this frame is late (meaning that took longer than the next
  /// "tick" to complete).
  [[nodiscard]] bool isLate(void) const;

  /// Marks the frame as late.
  void markFrameAsLate();

  /// Use this to block the current thread and wait.
  void blockAndWaitUntilFinishedUsingStatusLock(std::unique_lock<std::mutex>&);

  /// Notify the frame has finished an unblock any thread that is waiting on its
  /// lock.
  void notifyThatFrameIsFinishedAndLockIsNoLongerHeld(void);

  /// The time the frame took to finish.
  [[nodiscard]] double frameDuration(void) const;

 private:
  std::condition_variable waitForFrameFinishedSignal_;
  FrameStatus status_{FrameStatus::computingInEngine};
  bool isLate_{false};
  std::chrono::high_resolution_clock::time_point overallTime_;
  double frameDuration_{0};
};

} // namespace diamond::client
