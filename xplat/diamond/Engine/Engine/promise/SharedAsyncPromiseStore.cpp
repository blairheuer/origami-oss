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

#include "SharedAsyncPromiseStore.h"

#include <diamond/DEReport/DEReport.h>
#include "SharedAsyncPromise.h"
#include "SharedAsyncPromiseKey.h"

namespace diamond::engine {
std::shared_ptr<SharedAsyncPromise> SharedAsyncPromiseStore::promiseForKey(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key,
    const MakeSharedAsyncPromiseFn& makeSharedAsyncPromiseFn) {
  std::lock_guard<std::mutex> lock(mutex_);

  // First, clear out any expired promises.
  removeExpiredPromises();

  // Next, look for an existing promise that matches the key, if nay.
  std::shared_ptr<SharedAsyncPromise> promise = nullptr;
  for (const auto& weakCandidatePromise : promises_) {
    if (std::shared_ptr<SharedAsyncPromise> candidatePromise =
            weakCandidatePromise.lock()) {
      // Trigger equality checks on the underlying keys to see if this
      // promise is what we are looking for and grab it if it is.
      if (*(candidatePromise->key().get()) == *(key.get())) {
        promise = candidatePromise;
        break;
      }
    }
  }

  // If no existing promise found, then attempt to create one, if possible.
  if (promise == nullptr && makeSharedAsyncPromiseFn != nullptr) {
    promise = makeSharedAsyncPromiseFn(key);
    if (promise) {
      // Set the store on the promise so that it can inform us about changes.
      promise->setStore(shared_from_this());
      // If we just created the promise, call initialize on it so that it
      // can start any work that it needs to do.
      promise->initialize();
      // Store a weak_ptr to it so that subsequent calls will return this
      // until it has been resolved.
      promises_.push_back(promise);
    } else {
      DEReportMustFix("Failed to create a shared async promise.");
    }
  }

  return promise;
}

void SharedAsyncPromiseStore::cancelledAsyncPromiseWithKey(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key) {
  std::lock_guard<std::mutex> lock(mutex_);

  // First, clear out any expired promises.
  removeExpiredPromises();

  // Remove it from the store so that it will not be returned for the key
  // anymore.
  for (auto it = promises_.begin(); it != promises_.end(); it++) {
    if (std::shared_ptr<SharedAsyncPromise> candidatePromise = it->lock()) {
      if (*(candidatePromise->key().get()) == *(key.get())) {
        promises_.erase(it);
        break;
      }
    }
  }
}

void SharedAsyncPromiseStore::removeExpiredPromises() {
  for (auto it = promises_.begin(); it != promises_.end();) {
    if (it->expired()) {
      // This will set the iterator on the next promise, so no need to increment
      // ourselves.
      promises_.erase(it);
    } else {
      // Manually increment the iterator to the next promise.
      it++;
    }
  }
}
} // namespace diamond::engine
