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
#include <optional>
#include <string>
#include <vector>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/Resource.h>
#include <diamond/foundation/types.h>
#include <hermes/hermes.h>

namespace diamond::engine {
class IBase64Provider;
}

namespace diamond::js {

/// Frame-driven Base64 manager for JS Patch. Installs a `Base64` global object
/// on the Hermes runtime with `encode(data)` and `decode(base64, targetType?)`
/// methods that return JS Promises.
///
/// Uses IBase64Provider for the actual encode/decode work. Provider callbacks
/// fire on background threads and push results to a thread-safe queue.
/// drain() is called each frame from evaluate/tickTimers to resolve/reject
/// pending JS Promises on the engine thread.
class JSBase64Manager {
 public:
  /// Install the Base64 global object on the runtime.
  void installOnRuntime(facebook::jsi::Runtime& rt);

  /// Poll completed results and resolve/reject JS Promises.
  /// Must be called on the engine thread.
  void drain(
      facebook::jsi::Runtime& rt,
      DIdentifier patchIdentifier,
      const std::function<void(diamond::engine::LoopIndex)>& setLoopIndex);

  /// Returns true if any Base64 operations are pending.
  bool hasPendingRequests() const;
  bool hasPendingRequests(DIdentifier patchIdentifier) const;

  void setCurrentExecutionContext(
      DIdentifier patchIdentifier,
      diamond::engine::LoopIndex loopIndex);

  /// Cancel all pending operations.
  void cancelAll();

  /// Set the Base64 provider (called before each evaluate).
  void setBase64Provider(
      std::shared_ptr<diamond::engine::IBase64Provider> provider);

 private:
  /// A pending operation waiting for its callback to complete.
  /// Accessed only on the engine thread — no mutex needed.
  struct PendingBase64Request {
    diamond::engine::ID requestId;
    DIdentifier patchIdentifier;
    diamond::engine::LoopIndex loopIndex;
    facebook::jsi::Function resolve;
    facebook::jsi::Function reject;

    PendingBase64Request(
        diamond::engine::ID id,
        DIdentifier patchId,
        diamond::engine::LoopIndex index,
        facebook::jsi::Function res,
        facebook::jsi::Function rej)
        : requestId(id),
          patchIdentifier(patchId),
          loopIndex(index),
          resolve(std::move(res)),
          reject(std::move(rej)) {}
  };

  /// A completed result pushed from a background thread callback.
  /// Protected by completedMutex_.
  struct CompletedBase64Result {
    diamond::engine::ID requestId;
    DIdentifier patchIdentifier;
    std::optional<std::string> resultString;
    std::optional<std::vector<uint8_t>> resultData;
    std::shared_ptr<diamond::engine::Resource> resultResource;
    std::optional<std::string> error;
  };

  /// Pending requests keyed by request ID. Engine thread only.
  std::vector<PendingBase64Request> pendingRequests_;

  /// Completed results from background callbacks. Protected by mutex.
  std::vector<CompletedBase64Result> completedResults_;
  mutable std::mutex completedMutex_;

  /// Base64 provider for encode/decode operations.
  std::shared_ptr<diamond::engine::IBase64Provider> provider_;

  DIdentifier currentPatchIdentifier_ = 0;
  diamond::engine::LoopIndex currentLoopIndex_ = 0;
};

} // namespace diamond::js
