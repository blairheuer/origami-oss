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

#include "jsi_time_manager.h"

#include <algorithm>

using namespace facebook::jsi;

namespace diamond::js {

int JSTimeManager::addTimer(
    Runtime&,
    Function callback,
    std::vector<Value> args,
    double delayMs,
    bool repeat) {
  int id = nextId_++;
  double delaySec = std::max(delayMs, 0.0) / 1000.0;
  timers_.push_back(
      std::make_shared<PendingTimer>(
          id, std::move(callback), std::move(args), delaySec, repeat));
  return id;
}

void JSTimeManager::removeTimer(int id) {
  timers_.erase(
      std::remove_if(
          timers_.begin(),
          timers_.end(),
          [id](const std::shared_ptr<PendingTimer>& t) { return t->id == id; }),
      timers_.end());
}

void JSTimeManager::installOnRuntime(Runtime& rt) {
  auto self = this;

  // setTimeout(callback, delay, ...args) -> timerId
  auto setTimeoutFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "setTimeout"),
      2,
      [self](
          Runtime& rt, const Value&, const Value* args, size_t count) -> Value {
        if (count < 1 || !args[0].isObject() ||
            !args[0].getObject(rt).isFunction(rt)) {
          return Value::undefined();
        }
        auto callback = args[0].getObject(rt).getFunction(rt);
        double delay = (count >= 2) ? args[1].asNumber() : 0.0;

        std::vector<Value> extraArgs;
        for (size_t i = 2; i < count; ++i) {
          extraArgs.emplace_back(rt, args[i]);
        }

        int id = self->addTimer(
            rt, std::move(callback), std::move(extraArgs), delay, false);
        return Value(id);
      });
  rt.global().setProperty(rt, "setTimeout", setTimeoutFn);

  // setInterval(callback, delay, ...args) -> timerId
  auto setIntervalFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "setInterval"),
      2,
      [self](
          Runtime& rt, const Value&, const Value* args, size_t count) -> Value {
        if (count < 1 || !args[0].isObject() ||
            !args[0].getObject(rt).isFunction(rt)) {
          return Value::undefined();
        }
        auto callback = args[0].getObject(rt).getFunction(rt);
        double delay = (count >= 2) ? args[1].asNumber() : 0.0;

        std::vector<Value> extraArgs;
        for (size_t i = 2; i < count; ++i) {
          extraArgs.emplace_back(rt, args[i]);
        }

        int id = self->addTimer(
            rt, std::move(callback), std::move(extraArgs), delay, true);
        return Value(id);
      });
  rt.global().setProperty(rt, "setInterval", setIntervalFn);

  // clearTimeout(timerId)
  auto clearTimeoutFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "clearTimeout"),
      1,
      [self](Runtime&, const Value&, const Value* args, size_t count) -> Value {
        if (count >= 1 && args[0].isNumber()) {
          self->removeTimer(static_cast<int>(args[0].asNumber()));
        }
        return Value::undefined();
      });
  rt.global().setProperty(rt, "clearTimeout", clearTimeoutFn);

  // clearInterval(timerId)
  auto clearIntervalFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "clearInterval"),
      1,
      [self](Runtime&, const Value&, const Value* args, size_t count) -> Value {
        if (count >= 1 && args[0].isNumber()) {
          self->removeTimer(static_cast<int>(args[0].asNumber()));
        }
        return Value::undefined();
      });
  rt.global().setProperty(rt, "clearInterval", clearIntervalFn);

  // setImmediate(callback, ...args) -> immediateId
  auto setImmediateFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "setImmediate"),
      1,
      [self](
          Runtime& rt, const Value&, const Value* args, size_t count) -> Value {
        if (count < 1 || !args[0].isObject() ||
            !args[0].getObject(rt).isFunction(rt)) {
          return Value::undefined();
        }
        auto callback = args[0].getObject(rt).getFunction(rt);

        std::vector<Value> extraArgs;
        for (size_t i = 1; i < count; ++i) {
          extraArgs.emplace_back(rt, args[i]);
        }

        int id = self->addTimer(
            rt, std::move(callback), std::move(extraArgs), 0.0, false);
        return Value(id);
      });
  rt.global().setProperty(rt, "setImmediate", setImmediateFn);

  // clearImmediate(immediateId)
  auto clearImmediateFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "clearImmediate"),
      1,
      [self](Runtime&, const Value&, const Value* args, size_t count) -> Value {
        if (count >= 1 && args[0].isNumber()) {
          self->removeTimer(static_cast<int>(args[0].asNumber()));
        }
        return Value::undefined();
      });
  rt.global().setProperty(rt, "clearImmediate", clearImmediateFn);
}

bool JSTimeManager::tick(Runtime& rt, double frameDeltaTime) {
  if (timers_.empty()) {
    return false;
  }

  // Collect timers that are ready to fire. We iterate over a snapshot of the
  // current list so that callbacks can safely add/remove timers.
  std::vector<std::shared_ptr<PendingTimer>> ready;
  for (auto& timer : timers_) {
    timer->elapsedSeconds += frameDeltaTime;
    if (timer->elapsedSeconds >= timer->delaySeconds) {
      ready.push_back(timer);
    }
  }

  // Invoke ready timers and handle repeat/removal.
  for (auto& timer : ready) {
    // Build args array for the call.
    std::vector<Value> callArgs;
    callArgs.reserve(timer->args.size());
    for (auto& arg : timer->args) {
      callArgs.emplace_back(rt, arg);
    }

    const Value* argsPtr = callArgs.empty() ? nullptr : callArgs.data();
    timer->callback.call(rt, argsPtr, callArgs.size());

    if (timer->repeat) {
      timer->elapsedSeconds = 0.0;
    } else {
      removeTimer(timer->id);
    }
  }

  return !timers_.empty();
}

bool JSTimeManager::hasPendingTimers() const {
  return !timers_.empty();
}

void JSTimeManager::cancelAll() {
  timers_.clear();
}

} // namespace diamond::js
