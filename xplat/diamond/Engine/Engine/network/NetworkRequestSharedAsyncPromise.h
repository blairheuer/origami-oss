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
#include <optional>
#include <queue>

#include <diamond/foundation/Resource.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/network/NetworkUtils.h>
#include <folly/container/F14Map.h>
#include "../core/IPatchEvaluationContextResourceManager.h"
#include "../promise/SharedAsyncPromise.h"

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::engine {
class SharedAsyncPromiseKey;

/**
 NetworkRequestSharedAsyncPromise makes an async network request, stores
 the result, and updates the state based on how it resolved.
 */
class NetworkRequestSharedAsyncPromise final
    : public SharedAsyncPromise,
      public std::enable_shared_from_this<NetworkRequestSharedAsyncPromise> {
 public:
  NetworkRequestSharedAsyncPromise(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      Type type,
      diamond::network::HTTPRequestMethod method,
      diamond::network::HTTPRequestContentType contentType,
      std::string url,
      Unstructured getParams,
      Unstructured body,
      diamond::network::NetworkRequestFiles files,
      std::shared_ptr<diamond::network::INetworkRequestManager>
          networkRequestManager,
      std::shared_ptr<IPatchEvaluationContextResourceManager> resourceManager,
      Unstructured requestHeaders,
      const bool disableTimeout,
      const bool ExpectGraphQLStreamResponse);
  ~NetworkRequestSharedAsyncPromise() override = default;

  /// Returns the value result from network request, if any.
  const std::optional<Value>& result(void) const;

  /// Returns the resouce result from network request, if any.
  const std::shared_ptr<Resource>& resource(void) const;

  /// Returns the error from network request, if any.
  const std::optional<Unstructured>& error(void) const;

  /// Returns the response headers from network request, if any.
  const std::optional<Unstructured>& responseHeaders(void) const;

  /// Overrides the super method to also cancel data task if cancelled.
  void resolveWithState(const SharedAsyncPromiseState state) override;

  /// Obtain partial results from PARTIAL_DATA state
  std::optional<Value> partialResult(void) const;

  /// Partial results must be "consumed" so we keep getting new ones this method
  /// makes sure of that
  void markPartialResultAsConsumed(void);

#pragma mark - SharedAsyncPromise
  void initialize(void) override;

 private:
  /// Handles the response from network::makeRequest.
  void handleResponse(
      const ID requestID,
      const unsigned char* responseDataBytes,
      const size_t responseDataLength,
      std::optional<Unstructured> responseError,
      std::optional<Unstructured> responseHeaders,
      std::optional<ID> cachedResourceId,
      const bool isEOM);

  // REQUEST

  /// The type of patch for which this network request was made.
  Type type_;
  /// The method for the network request.
  const diamond::network::HTTPRequestMethod method_;
  /// The contentType for the network request.
  const diamond::network::HTTPRequestContentType contentType_;
  /// The url for the network request.
  const std::string url_;
  /// The get parameters for the network request.
  const Unstructured getParams_;
  /// The body for the network request.
  const Unstructured body_;
  /// Files to upload with the request.
  const diamond::network::NetworkRequestFiles files_ = {};
  /// The network request manager with which to make requests.
  const std::shared_ptr<diamond::network::INetworkRequestManager>
      networkRequestManager_;
  /// The resource manager to deal with files.
  const std::shared_ptr<IPatchEvaluationContextResourceManager>
      resourceManager_;
  /// The request headers for the network request.
  const Unstructured requestHeaders_;
  /// The request identifier for the active request, if any.
  ID requestID_ = IDInvalid;
  /// Whether to disable the timeout on the request.
  const bool disableTimeout_ = false;
  /// Whether the request expects a streaming response.
  const bool ExpectGraphQLStreamResponse_ = false;

  // RESPONSE

  /// Value result from network request, if any.
  std::optional<Value> result_ = std::nullopt;
  /// Resource result from network request, if any.
  std::shared_ptr<Resource> resource_ = nullptr;
  /// Error from network request, if any.
  std::optional<Unstructured> error_ = std::nullopt;
  /// Response headers from network request, if any.
  std::optional<Unstructured> responseHeaders_;
  /// For the case of partial responses we buffer them in case they arrive
  /// faster than the engine can process them
  std::queue<Value> bufferedResults_{};
  mutable std::mutex resultMutex_;
  bool partialDataHasEOM_{false};
  bool headersHaveBeenSet_{false};
};
} // namespace diamond::engine
