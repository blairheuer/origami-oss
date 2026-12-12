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

#include <memory>
#include <vector>

#include <hermes/hermes.h>

namespace diamond::js {

struct PendingTimer {
  int id;
  facebook::jsi::Function callback;
  std::vector<facebook::jsi::Value> args;
  double delaySeconds;
  double elapsedSeconds;
  bool repeat;

  PendingTimer(
      int id,
      facebook::jsi::Function callback,
      std::vector<facebook::jsi::Value> args,
      double delaySeconds,
      bool repeat)
      : id(id),
        callback(std::move(callback)),
        args(std::move(args)),
        delaySeconds(delaySeconds),
        elapsedSeconds(0.0),
        repeat(repeat) {}
};

/// Frame-driven timer manager for setTimeout/setInterval/setImmediate in the
/// Origami JS engine. Timer callbacks fire synchronously during evaluate()
/// using accumulated frameDeltaTime, ensuring all JS execution stays on the
/// engine thread under the existing mutex lock.
class JSTimeManager {
 public:
  /// Install setTimeout, clearTimeout, setInterval, clearInterval,
  /// setImmediate, clearImmediate on the runtime global object.
  void installOnRuntime(facebook::jsi::Runtime& rt);

  /// Called once per frame (inside JSIRuntime::evaluate) with the frame's delta
  /// time in seconds. Advances all pending timers and invokes any that are
  /// ready. Returns true if there are still pending timers after ticking.
  bool tick(facebook::jsi::Runtime& rt, double frameDeltaTime);

  /// Returns true if any timers are pending.
  bool hasPendingTimers() const;

  /// Cancel all pending timers (cleanup on patch unload).
  void cancelAll();

 private:
  int nextId_ = 1;
  std::vector<std::shared_ptr<PendingTimer>> timers_;

  int addTimer(
      facebook::jsi::Runtime& rt,
      facebook::jsi::Function callback,
      std::vector<facebook::jsi::Value> args,
      double delayMs,
      bool repeat);
  void removeTimer(int id);
};

} // namespace diamond::js
