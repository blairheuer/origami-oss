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

#include "RateLimiter.h"

#include <chrono>
#include <queue>

namespace diamond {

RateLimiter::RateLimiter(
    const size_t maxCallsInTimeWindow,
    const std::chrono::seconds timeWindowInSeconds)
    : maxCallsInTimeWindow_(maxCallsInTimeWindow),
      timeWindowInSeconds_(timeWindowInSeconds) {}

bool RateLimiter::allowCall(void) {
  // If max calls or time window is set to zero, then we allow everything.
  if (maxCallsInTimeWindow_ == 0 ||
      timeWindowInSeconds_ == std::chrono::seconds::zero()) {
    return true;
  }

  // Remove all calls that are outside the time window.
  const auto now = std::chrono::steady_clock::now();
  while (!callTimes_.empty() &&
         (now - callTimes_.front()) > timeWindowInSeconds_) {
    callTimes_.pop();
  }

  // If max calls still in time window, then fail.
  if (callTimes_.size() >= maxCallsInTimeWindow_) {
    return false;
  }

  // Able to make call, so add this time and succeed.
  callTimes_.push(now);
  return true;
}

} // namespace diamond
