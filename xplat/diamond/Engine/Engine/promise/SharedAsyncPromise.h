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
#include <mutex>

#include "SharedAsyncPromiseState.h"

namespace diamond::engine {
class SharedAsyncPromiseStore;
class SharedAsyncPromiseKey;

/**
 Subclass SharedAsyncPromise to make an asynchronous promise that can be
 used to do work for patches across multiple Evaluators. See
 SharedAsyncPromiseStore for more about usage and
 NetworkRequestSharedAsyncPromise for a complete example.
 */
class SharedAsyncPromise {
 public:
  explicit SharedAsyncPromise(std::shared_ptr<const SharedAsyncPromiseKey> key);
  virtual ~SharedAsyncPromise() = 0;

  /// Called whenever a new shared async promise is constructed. You should
  /// override to start your asynchronous work here. Done outside of constructor
  /// in case you want to use shared_from_this() in your subclass.
  virtual void initialize(void) = 0;

  /// Sets the store that handles this promise.
  void setStore(std::shared_ptr<SharedAsyncPromiseStore> store);

  /// Returns the key that identifies this promise.
  const std::shared_ptr<const SharedAsyncPromiseKey>& key(void) const;

  /// Returns the current state of the shared async promise. Uses mutex.
  SharedAsyncPromiseState state(void) const;

  /// Returns whether the promise is resolved. Uses mutex.
  bool isResolved(void) const;

  /// Cancels the promise.
  void cancel(void);

 protected:
  /// Resolves the async promise with the specified state. Uses mutex.
  virtual void resolveWithState(const SharedAsyncPromiseState state);

  /// The mutex used to safely read/write the shared state.
  mutable std::recursive_mutex mutex_;

 private:
  /// The current state of the async promise.
  SharedAsyncPromiseState state_;

  /// The key that identifiers this promise.
  const std::shared_ptr<const SharedAsyncPromiseKey> key_;

  /// The store that handles this promise. Can be a strong reference because
  /// the store only has weak references back to the promises.
  std::shared_ptr<SharedAsyncPromiseStore> store_;
};
} // namespace diamond::engine
