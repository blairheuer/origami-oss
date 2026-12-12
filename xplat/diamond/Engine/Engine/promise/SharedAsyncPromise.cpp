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

#include "SharedAsyncPromise.h"

#include <diamond/DEReport/DEReport.h>
#include "SharedAsyncPromiseStore.h"

namespace diamond::engine {
SharedAsyncPromise::SharedAsyncPromise(
    std::shared_ptr<const SharedAsyncPromiseKey> key)
    : key_(std::move(key)) {
  // All shared async promises start as pending.
  state_ = SharedAsyncPromiseState::PENDING;
}

SharedAsyncPromise::~SharedAsyncPromise() = default;

void SharedAsyncPromise::setStore(
    std::shared_ptr<SharedAsyncPromiseStore> store) {
  store_ = std::move(store);
}

const std::shared_ptr<const SharedAsyncPromiseKey>& SharedAsyncPromise::key(
    void) const {
  return key_;
}

SharedAsyncPromiseState SharedAsyncPromise::state(void) const {
  std::lock_guard<std::recursive_mutex> lock(mutex_);
  return state_;
}

bool SharedAsyncPromise::isResolved(void) const {
  std::lock_guard<std::recursive_mutex> lock(mutex_);
  return state_ != SharedAsyncPromiseState::PENDING &&
      state_ != SharedAsyncPromiseState::PARTIAL_DATA;
}

void SharedAsyncPromise::cancel(void) {
  std::lock_guard<std::recursive_mutex> lock(mutex_);
  resolveWithState(SharedAsyncPromiseState::CANCELLED);
}

void SharedAsyncPromise::resolveWithState(
    const SharedAsyncPromiseState newState) {
  std::lock_guard<std::recursive_mutex> lock(mutex_);

  // Check transitions of state machine.
  const SharedAsyncPromiseState oldState = state_;
  if (oldState == SharedAsyncPromiseState::CANCELLED &&
      newState == SharedAsyncPromiseState::CANCELLED) {
    // Can be cancelled by multiple owners, ignore repeated cancels.
    return;
  } else if (
      (oldState != SharedAsyncPromiseState::PENDING &&
       oldState != SharedAsyncPromiseState::PARTIAL_DATA) &&
      newState != SharedAsyncPromiseState::CANCELLED) {
    // Should only change state from PENDING to something else or something
    // else to cancelled since it could have completed async and then be
    // cancelled before being read from.
    DEReportMustFix("SharedAsyncPromise was already resolved.");
    return;
  } else if (newState == SharedAsyncPromiseState::PENDING) {
    // Should never change state to pending.
    DEReportMustFix("SharedAsyncPromise cannot change state back to pending.");
    return;
  }

  // Update the state.
  state_ = newState;

  // If we just cancelled the state, then tell the store.
  if (state_ == SharedAsyncPromiseState::CANCELLED) {
    store_->cancelledAsyncPromiseWithKey(key());
  }
}
} // namespace diamond::engine
