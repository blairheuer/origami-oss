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
#include <memory>
#include <mutex>
#include <vector>

namespace diamond::engine {
class SharedAsyncPromise;
class SharedAsyncPromiseKey;

using MakeSharedAsyncPromiseFn =
    std::function<std::shared_ptr<SharedAsyncPromise>(
        const std::shared_ptr<const SharedAsyncPromiseKey>& key)>;

/**
 The SharedAsyncPromiseStore is responsible for managing asynchronous work
 that can be happening in patches across multiple Evaluators. Mutiple
 patches can request the same promise, check for completion, handle the result,
 and even cancel the request. This is useful for any work that is inherently
 asynchronous or just takes a while and you want to do it outside of evaluation.

 To use this, you do the following:

   - Subclass SharedAsyncPromiseKey to define some key that will be equal
     for every promise that is also equal. This can just use the patch instance
     identifier for now, but it can be something that multiple patches could
     share work from. See PatchIndexPathSharedAsyncPromiseKey.
   - Subclass SharedAsyncPromise to define the promise itself. The initialize
     method will be called once whenever the promise is created, so you can
     trigger the async work there. The promise should update its state by
 calling resolveWithState() with the appropriate SharedAsyncPromiseState so that
     callers can check this state to know if it is done, either via error,
     cancellation, or completion. See NetworkRequestSharedAsyncPromise.
   - Call ctx.sharedAsyncPromiseForKey() in your patch with your key to get
     your promise. You *must* store this shared_ptr somewhere for the promise
     to persist; storing in PatchState is recommended. Once all shared_ptrs
     have been removed to a promise, it will be released by the store. This
     makes sure that everyone waiting for the promise can get the result. You
     *must* also be sure to release the promise when you are done with it, so
     that it is not kept around. See NetworkRequestPatch.

 That is basically it, the example of the NetworkRequestPatch shows the entire
 lifecycle of how this works and there are tests that cover the basic behavior.
 */
class SharedAsyncPromiseStore final
    : public std::enable_shared_from_this<SharedAsyncPromiseStore> {
 public:
  /// Returns a promise for the given key. If one already exists, it returns a
  /// shared pointer to the existing promise. If one does not exist, it calls
  /// the callback function which should return one which it will store and
  /// return. Done atomically.
  std::shared_ptr<SharedAsyncPromise> promiseForKey(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      const MakeSharedAsyncPromiseFn& makeSharedAsyncPromiseFn);

  /// Removes a cancelled promise from the store.
  void cancelledAsyncPromiseWithKey(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key);

 private:
  /// We have weak pointers to all the promises so that we can remove
  /// them when we are the only one pointing to them. This method will
  /// remove all expired ones.
  void removeExpiredPromises();

  /// The mutex used to safely read/write the shared async promises.
  mutable std::mutex mutex_;

  /// Storage of weak pointers to promises, so they will go away if nothing
  /// is still retaining it.
  std::vector<std::weak_ptr<SharedAsyncPromise>> promises_;
};
} // namespace diamond::engine
