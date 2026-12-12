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
#include <optional>

#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/network/NetworkUtils.h>

namespace diamond::network {
using diamond::engine::ID;
using diamond::engine::Unstructured;

using NetworkRequestCallback = std::function<void(
    const ID requestID,
    const unsigned char* responseDataBytes,
    const size_t responseDataLength,
    std::optional<Unstructured> responseError,
    std::optional<Unstructured> responseHeaders,
    std::optional<ID> cachedResourceId,
    const bool isEOM)>;

class INetworkRequestManager {
 public:
  INetworkRequestManager() = default;
  virtual ~INetworkRequestManager() = default;

  /// Makes a network request to the desired endpoint and call callback when
  /// finished, either sucessfully or with error. Returns a request identifier
  /// that can be used to cancel.
  virtual ID makeRequest(
      const diamond::network::HTTPRequestMethod method,
      const diamond::network::HTTPRequestContentType contentType,
      const std::string& url,
      const Unstructured& getParams,
      const Unstructured& body,
      const diamond::network::NetworkRequestFiles& files,
      const diamond::network::NetworkRequestFileInfoFn& fileInfoFn,
      const diamond::network::NetworkRequestFileExistsFn& fileExistsFn,
      const std::string& urlCacheDirectoryPath,
      const Unstructured& requestHeaders,
      const bool disableTimeout,
      const NetworkRequestCallback& callback,
      const bool ExpectGraphQLStreamResponse) = 0;

  /// Cancel a request made with makeRequest() by passing the returned request
  /// identifier.
  virtual bool cancelRequest(const ID requestID) = 0;

  /// Set the cached response for the given request identifier.
  virtual void setCachedResponseForRequest(
      const ID requestID,
      const ID cacheResponseForResourceID,
      const std::string& urlCacheDirectoryPath) = 0;

  /// Called when the engine resets to allow this to reset any state.
  virtual void reset(void) = 0;
};
} // namespace diamond::network
