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

#include <functional>
#include <map>
#include <mutex>
#include <vector>

namespace diamond::engine {
template <typename Derived, typename Event>
class Observable {
 public:
  Observable() : generation_(0) {}

  virtual ~Observable() = default;
  Observable(const Observable&) = delete;
  Observable& operator=(const Observable&) = delete;
  Observable(Observable&&) = delete;
  Observable& operator=(Observable&&) = delete;

  template <typename Observer>
  int addObserver(const Event& event, Observer&& observer) {
    const std::lock_guard<std::recursive_mutex> lock(observersMutex_);
    int generation = generation_++;
    observers_[event][generation] = std::forward<Observer>(observer);
    return generation;
  }

  void removeObserver(const Event& event, int handle) {
    const std::lock_guard<std::recursive_mutex> lock(observersMutex_);
    auto& observers = observers_[event];
    observers.erase(handle);
  }

 protected:
  void notify(const Event& event) {
    const std::lock_guard<std::recursive_mutex> lock(observersMutex_);
    auto& obs = observers_[event];
    std::vector<int> handles;
    handles.reserve(obs.size());
    for (const auto& entry : obs) {
      handles.push_back(entry.first);
    }
    for (const int handle : handles) {
      const auto it = obs.find(handle);
      if (it == obs.end()) {
        continue;
      }
      const auto observer = it->second;
      observer(static_cast<Derived*>(this));
    }
  }

 private:
  // Concurrent removal waits for in-flight callbacks, which may recursively
  // remove observers.
  std::recursive_mutex observersMutex_;
  int generation_;
  std::map<Event, std::map<int, std::function<void(Derived*)>>> observers_;
};
} // namespace diamond::engine
