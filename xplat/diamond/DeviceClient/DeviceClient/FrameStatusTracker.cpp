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

#include "FrameStatusTracker.h"

using namespace diamond::client;

FrameStatusTracker::FrameStatusTracker()
    : overallTime_(std::chrono::high_resolution_clock::now()) {}

FrameStatus FrameStatusTracker::status(void) const {
  return status_;
}

void FrameStatusTracker::setStatus(const FrameStatus status) {
  status_ = status;
  const auto now = std::chrono::high_resolution_clock::now();
  if (status == FrameStatus::rendered) {
    frameDuration_ = std::chrono::duration_cast<std::chrono::microseconds>(
                         now - overallTime_)
                         .count() /
        1000.0;
  }
}

bool FrameStatusTracker::isLate(void) const {
  return isLate_;
}

void FrameStatusTracker::markFrameAsLate() {
  isLate_ = true;
}

void FrameStatusTracker::blockAndWaitUntilFinishedUsingStatusLock(
    std::unique_lock<std::mutex>& statusLock) {
  if (status_ != FrameStatus::rendered) {
    // This will wait until the frame signals it has been rendered. It releases
    // the lock and re-acquires it when appropriate
    waitForFrameFinishedSignal_.wait(statusLock, [&] {
      // If the thread is woken up spuriously, it checks that this is true. If
      // it still isn't true, it goes back to sleep waiting for the signal.
      return status_ == FrameStatus::rendered;
    });
  }
}

void FrameStatusTracker::notifyThatFrameIsFinishedAndLockIsNoLongerHeld(void) {
  waitForFrameFinishedSignal_.notify_all();
}
