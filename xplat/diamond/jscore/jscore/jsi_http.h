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
#include <vector>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <hermes/hermes.h>

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::js {

/// Frame-driven HTTP manager for JS Patch. Installs an `Http` global object
/// on the Hermes runtime with a `request(method, url, opts?)` method that
/// returns a JS Promise.
///
/// Uses INetworkRequestManager::makeRequest() directly. Network callbacks
/// fire on background threads and push results to a thread-safe queue.
/// drain() is called each frame from evaluate/tickTimers to resolve/reject
/// pending JS Promises on the engine thread.
class JSHttpManager {
 public:
  /// Install the Http global object on the runtime.
  void installOnRuntime(facebook::jsi::Runtime& rt);

  /// Poll completed network results and resolve/reject JS Promises.
  /// Must be called on the engine thread (inside evaluate/tickTimers).
  void drain(
      facebook::jsi::Runtime& rt,
      DIdentifier patchIdentifier,
      const std::function<void(diamond::engine::LoopIndex)>& setLoopIndex);

  /// Returns true if any HTTP requests are pending.
  bool hasPendingRequests() const;
  bool hasPendingRequests(DIdentifier patchIdentifier) const;

  void setCurrentExecutionContext(
      DIdentifier patchIdentifier,
      diamond::engine::LoopIndex loopIndex);

  /// Cancel all pending requests.
  void cancelAll();

  /// Set the network request manager (called before each evaluate).
  void setNetworkRequestManager(
      std::shared_ptr<diamond::network::INetworkRequestManager> manager);

  /// Set the URL cache directory for network request caching.
  void setUrlCacheDirectory(const std::string& dir);

  /// Holds the binary data for an extracted file resource, keyed by resource
  /// ID. Shared between the request lambda and the fileInfoFn callback.
  struct ExtractedFileData {
    std::string fileName;
    std::vector<uint8_t> data;
  };

 private:
  /// A pending request waiting for its network callback to complete.
  /// Accessed only on the engine thread — no mutex needed.
  struct PendingHttpRequest {
    diamond::engine::ID requestId;
    DIdentifier patchIdentifier;
    diamond::engine::LoopIndex loopIndex;
    facebook::jsi::Function resolve;
    facebook::jsi::Function reject;
    std::string url;
    std::string responseType;
    std::optional<facebook::jsi::Function> onData;

    PendingHttpRequest(
        diamond::engine::ID id,
        DIdentifier patchId,
        diamond::engine::LoopIndex index,
        facebook::jsi::Function res,
        facebook::jsi::Function rej,
        std::string requestUrl,
        std::string respType = "",
        std::optional<facebook::jsi::Function> onDataCb = std::nullopt)
        : requestId(id),
          patchIdentifier(patchId),
          loopIndex(index),
          resolve(std::move(res)),
          reject(std::move(rej)),
          url(std::move(requestUrl)),
          responseType(std::move(respType)),
          onData(std::move(onDataCb)) {}
  };

  /// A completed network result pushed from a background thread callback.
  /// Protected by completedMutex_.
  struct CompletedHttpResult {
    diamond::engine::ID requestId;
    std::vector<uint8_t> data;
    std::optional<diamond::engine::Unstructured> error;
    std::optional<diamond::engine::Unstructured> headers;
    bool isEOM = true;
  };

  /// Pending requests keyed by request ID. Engine thread only.
  std::vector<PendingHttpRequest> pendingRequests_;

  /// Completed results from background callbacks. Protected by mutex.
  std::vector<CompletedHttpResult> completedResults_;
  mutable std::mutex completedMutex_;

  /// Network request manager for making HTTP requests.
  std::shared_ptr<diamond::network::INetworkRequestManager>
      networkRequestManager_;

  DIdentifier currentPatchIdentifier_ = 0;
  diamond::engine::LoopIndex currentLoopIndex_ = 0;

  /// Cancel a single pending request by ID. Rejects its Promise.
  void cancelRequest(diamond::engine::ID requestId, facebook::jsi::Runtime& rt);

  /// URL cache directory for network request caching.
  std::string urlCacheDirectory_;
};

} // namespace diamond::js
