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

#include <set>

#include <type_traits>

namespace diamond::debug {
/**
   This helper class makes it easy to manage states during a debug command, allowing you
   to build more advanced "apps" in the debug console. You define an enum of states and then use this
   class and methods to mutate state and be notified about state changes.
   */
template <typename T> class StateManager {
  static_assert(std::is_enum_v<T>, "Template param must be an enum type");

public:
#pragma mark - State Manipulation
  // Add another state, allowing for multiple states at the same time
  void addState(T state)
  {
    currentStates_.insert(state);
  }

  // Remove a specific state, leaving us in all the other current active states
  void removeState(T state)
  {
    currentStates_.erase(state);
  }

  // Removes all states and makes state the only active state
  void setState(T state)
  {
    currentStates_.clear();
    currentStates_.insert(state);
  }

#pragma mark - State Queries
  const bool isStateActive(T state) const
  {
    return currentStates_.find(state) != currentStates_.end();
  }

  // Check if all specified states are active
  template <typename... States> const bool allStatesActive(States... statesToCheck) const
  {
    return (isStateActive(statesToCheck) && ...);
  }

private:
  std::set<T> currentStates_;
};
}
