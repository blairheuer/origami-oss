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

#import "TimeManager.h"

#import <Foundation/Foundation.h>

#include <hermes/hermes.h>

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::editor::scripting {
/// Wraps a jsi::Function to make it copyable so we can pass it around.
struct TimerCallback {
  TimerCallback(TimerCallback &&) = default;

  TimerCallback(Function callback, std::vector<Value> args, double delay = 0, bool repeat = false)
    : delay(delay)
    , repeat(repeat)
    , callback_(std::move(callback))
    , args_(std::move(args))
  {
  }

  void invoke(Runtime &runtime)
  {
    callback_.call(runtime, args_.data(), args_.size());
  }

  double delay;
  bool repeat;

private:
  Function callback_;
  const std::vector<Value> args_;
};

bool TimeManager::hasPendingTasks() const
{
  return storage_.count > 0;
}

void TimeManager::cancelAllPendingTasks()
{
  for (NSTimer *timer in storage_.allValues) {
    [timer invalidate];
  }
  [storage_ removeAllObjects];
}

int TimeManager::scheduleTimer(facebook::jsi::Runtime &runtime, std::shared_ptr<TimerCallback> objectRef)
{
  const NSInteger timerId = timerCount_++;
  const BOOL repeats = objectRef->repeat;
  const double delay = objectRef->delay;
  std::weak_ptr<TimeManager> weakThis = weak_from_this();
  NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:delay
                                                   repeats:repeats
                                                     block:^(NSTimer *_Nonnull t) {
                                                       if (!repeats) {
                                                         [t invalidate];
                                                       }
                                                       dispatch_async(dispatch_get_main_queue(), ^{
                                                         // TODO: Avoid accessing runtime ref inside a block.
                                                         objectRef->invoke(runtime);
                                                         if (auto strongThis = weakThis.lock()) {
                                                           strongThis->deleteTimer(timerId);
                                                         }
                                                       });
                                                     }];

  [storage_ setObject:timer forKey:@(timerId)];
  return timerId;
}

void TimeManager::deleteTimer(const int timerId)
{
  NSTimer *timer = [storage_ objectForKey:@(timerId)];
  if (timer) {
    [timer invalidate];
    [storage_ removeObjectForKey:@(timerId)];
  }
}

Function TimeManager::setImmediateFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "setImmediate"),
    2, // Function, ...args
    [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count == 0) {
        throw JSError(rt, "setImmediate must be called with at least one argument (a function to call)");
      }

      if (!args[0].isObject() || !args[0].asObject(rt).isFunction(rt)) {
        throw JSError(rt, "The first argument to setImmediate must be a function.");
      }
      auto callback = args[0].getObject(rt).getFunction(rt);

      // Package up the remaining argument values into one place.
      std::vector<Value> moreArgs;
      for (size_t extraArgNum = 1; extraArgNum < count; extraArgNum++) {
        moreArgs.emplace_back(rt, args[extraArgNum]);
      }

      auto sharedCallback = std::make_shared<TimerCallback>(std::move(callback), std::move(moreArgs), 0, false);

      // Use a timer (for now) to also get the setImmediate.
      const int timerId = this->scheduleTimer(rt, sharedCallback);
      // return an id for the timer.
      return Value(timerId);
    });
}

Function TimeManager::clearImmediateFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(runtime,
                                          PropNameID::forAscii(runtime, "clearImmediate"),
                                          1, // handle
                                          [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
                                            if (count == 0 || !args[0].isNumber()) {
                                              return Value::undefined();
                                            }

                                            const auto timerId = args[0].getNumber();
                                            this->deleteTimer(timerId);
                                            return Value::undefined();
                                          });
}

Function TimeManager::setTimeoutFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "setTimeout"),
    3, // Function, delay, ...args
    [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count == 0) {
        throw JSError(rt, "setTimeout must be called with at least one argument (the function to call).");
      }

      if (!args[0].isObject() || !args[0].asObject(rt).isFunction(rt)) {
        throw JSError(rt, "The first argument to setTimeout must be a function.");
      }

      auto callback = args[0].getObject(rt).getFunction(rt);

      if (count > 1 && !args[1].isNumber() && !args[1].isUndefined()) {
        throw JSError(rt, "The second argument to setTimeout must be a number or undefined.");
      }
      auto delay = count > 1 && args[1].isNumber() ? args[1].getNumber() : 0;

      // Package up the remaining argument values into one place.
      std::vector<Value> moreArgs;
      for (size_t extraArgNum = 2; extraArgNum < count; extraArgNum++) {
        moreArgs.emplace_back(rt, args[extraArgNum]);
      }

      auto sharedCallback =
        std::make_shared<TimerCallback>(std::move(callback), std::move(moreArgs), delay / 1000.0, false);

      const int timerId = this->scheduleTimer(rt, sharedCallback);
      // return an id for the timer.
      return Value(timerId);
    });
}

Function TimeManager::clearTimeoutFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(runtime,
                                          PropNameID::forAscii(runtime, "clearTimeout"),
                                          1, // timerID
                                          [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
                                            if (count == 0 || !args[0].isNumber()) {
                                              return Value::undefined();
                                            }

                                            const auto timerId = args[0].getNumber();
                                            this->deleteTimer(timerId);
                                            return Value::undefined();
                                          });
}

Function TimeManager::setIntervalFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "setInterval"),
    3, // Function, delay, ...args
    [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count < 2) {
        throw JSError(rt,
                      "setInterval must be called with at least two arguments (the function to call and the delay).");
      }

      if (!args[0].isObject() || !args[0].asObject(rt).isFunction(rt)) {
        throw JSError(rt, "The first argument to setInterval must be a function.");
      }

      auto callback = args[0].getObject(rt).getFunction(rt);

      if (count > 1 && !args[1].isNumber()) {
        throw JSError(rt, "The second argument to setInterval must be a number.");
      }
      auto delay = count > 1 && args[1].isNumber() ? args[1].getNumber() : 0;

      // Package up the remaining argument values into one place.
      std::vector<Value> moreArgs;
      for (size_t extraArgNum = 2; extraArgNum < count; extraArgNum++) {
        moreArgs.emplace_back(rt, args[extraArgNum]);
      }

      auto sharedCallback =
        std::make_shared<TimerCallback>(std::move(callback), std::move(moreArgs), delay / 1000.0, true);

      const int timerId = this->scheduleTimer(rt, sharedCallback);
      // return an id for the timer.
      return Value(timerId);
    });
}

Function TimeManager::clearIntervalFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(runtime,
                                          PropNameID::forAscii(runtime, "clearInterval"),
                                          1, // timerID
                                          [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
                                            if (count == 0 || !args[0].isNumber()) {
                                              return Value::undefined();
                                            }

                                            const auto timerId = args[0].getNumber();
                                            this->deleteTimer(timerId);
                                            return Value::undefined();
                                          });
}

void TimeManager::installOnRuntime(facebook::jsi::Runtime &runtime)
{
  runtime.global().setProperty(runtime, "setImmediate", setImmediateFn(runtime));
  runtime.global().setProperty(runtime, "clearImmediate", clearImmediateFn(runtime));

  runtime.global().setProperty(runtime, "setTimeout", setTimeoutFn(runtime));
  runtime.global().setProperty(runtime, "clearTimeout", clearTimeoutFn(runtime));

  runtime.global().setProperty(runtime, "setInterval", setIntervalFn(runtime));
  runtime.global().setProperty(runtime, "clearInterval", clearIntervalFn(runtime));
}
} // namespace diamond::editor::scripting
