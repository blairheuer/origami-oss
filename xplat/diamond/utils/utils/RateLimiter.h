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
#include <queue>

namespace diamond {

// RateLimiter can be used to limit the rate of calls to something to a certain
// number of times in a given time window.
class RateLimiter {
 public:
  RateLimiter(
      const size_t maxCallsInTimeWindow,
      const std::chrono::seconds timeWindowInSeconds);
  ~RateLimiter() = default;

  /// Call this whenever you want to make a call. If that call is rate limited,
  /// this will return false. If it is allowed, it will record the call being
  /// made for future rate limiting and return true.
  bool allowCall(void);

 private:
  size_t maxCallsInTimeWindow_;
  std::chrono::seconds timeWindowInSeconds_;
  std::queue<std::chrono::time_point<std::chrono::steady_clock>> callTimes_;
};

} // namespace diamond
