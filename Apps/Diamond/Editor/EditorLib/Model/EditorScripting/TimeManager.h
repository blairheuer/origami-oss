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

#include <memory>

#import <Foundation/Foundation.h>

namespace facebook::jsi {
class Runtime;
class Function;
}

namespace diamond::editor::scripting {
struct TimerCallback;

/// JavaScript  scripts commonly use certain time functions such as setTimeout
/// they are not part of the language.
/// those have to be provided by the environment the script is running. This class handles those.
///
/// Available methods:
/// * https://developer.mozilla.org/en-US/docs/Web/API/Window/setImmediate
/// * https://developer.mozilla.org/en-US/docs/Web/API/Window/clearImmediate
/// * https://developer.mozilla.org/en-US/docs/Web/API/setTimeout
/// * https://developer.mozilla.org/en-US/docs/Web/API/clearTimeout
/// * https://developer.mozilla.org/en-US/docs/Web/API/setInterval
/// * https://developer.mozilla.org/en-US/docs/Web/API/clearInterval
class TimeManager : public std::enable_shared_from_this<TimeManager> {
public:
  TimeManager()
    : storage_([NSMutableDictionary dictionary])
  {
  }

  ~TimeManager()
  {
    cancelAllPendingTasks();
  }

  /// Needs to call this method before starting to execute scripts to hook Time methods to this object.
  void installOnRuntime(facebook::jsi::Runtime &rt);

  /// Needed to check if there's a timer currently running.
  bool hasPendingTasks() const;

  /// End all pending timers.
  void cancelAllPendingTasks();

private:
  facebook::jsi::Function setImmediateFn(facebook::jsi::Runtime &);
  facebook::jsi::Function clearImmediateFn(facebook::jsi::Runtime &);
  facebook::jsi::Function setTimeoutFn(facebook::jsi::Runtime &);
  facebook::jsi::Function clearTimeoutFn(facebook::jsi::Runtime &);
  facebook::jsi::Function setIntervalFn(facebook::jsi::Runtime &);
  facebook::jsi::Function clearIntervalFn(facebook::jsi::Runtime &);

  int scheduleTimer(facebook::jsi::Runtime &, std::shared_ptr<TimerCallback>);
  void deleteTimer(const int timerId);

  int timerCount_ = 1;
  NSMutableDictionary<NSNumber *, NSTimer *> *storage_;
};
} // namespace diamond::editor::scripting
