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

#include <EngineConfig/INetworkRequestManagerEngineConfig.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/network/INetworkRequestManager.h>
#include <diamond/networkRequestManager/NetworkRequestInfo.h>
#include <diamond/networkRequestManager/NetworkRequestInputs.h>
#include <diamond/networkRequestManager/NetworkResponseCache.h>
#include <diamond/networkRequestService/NetworkRequestService.h>
#include <diamond/utils/RateLimiter.h>
#include <folly/container/F14Map-fwd.h>

#include "NetworkCallbackManager.h"

namespace diamond::network {
class HttpError;
class HttpRequestToken;
class HttpResponse;
} // namespace diamond::network

namespace folly {
class IOBuf;
} // namespace folly

namespace diamond::network {
class NetworkRequestManager final
    : public INetworkRequestManager,
      public INetworkCallbackDelegate,
      public std::enable_shared_from_this<NetworkRequestManager> {
 public:
  explicit NetworkRequestManager(
      std::shared_ptr<diamond::engine::INetworkRequestManagerEngineConfig>
          engineConfig);
  ~NetworkRequestManager() override = default;

  /// Makes a network request to the desired endpoint and call callback when
  /// finished, either sucessfully or with error. Returns a request identifier
  /// that can be used to cancel.
  ID makeRequest(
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
      const bool ExpectGraphQLStreamResponse) override;

  /// Cancel a request made with makeRequest() by passing the returned request
  /// identifier.
  bool cancelRequest(const ID requestID) override;

  /// Set the cached response for the given request identifier.
  void setCachedResponseForRequest(
      const ID requestID,
      const ID cacheResponseForResourceID,
      const std::string& urlCacheDirectoryPath) override;
  /// Called when the engine resets to allow this to reset any state.
  void reset(void) override;
  void successHandler(
      const ID requestID,
      diamond::network::HttpResponse&& response,
      std::unique_ptr<folly::IOBuf> ioBuf,
      bool isEOM) override;
  void failureHandler(
      const ID requestID,
      const diamond::network::HttpError& error) override;

 private:
  std::shared_ptr<diamond::engine::INetworkRequestManagerEngineConfig>
      engineConfig_;

  /// Request ID to info map for all pending requests.
  folly::F14FastMap<ID, NetworkRequestInfo> requests_;
  /// Request inputs to their corresponding cached response, if any.
  folly::F14FastMap<NetworkRequestInputs, NetworkResponseCache>
      cachedResponses_;

  const std::shared_ptr<NetworkRequestService>& service(
      const NetworkRequestServiceType serviceType) const;

  mutable std::shared_ptr<NetworkRequestService> service_;

  /// Rate limiter for requests to Facebook graph. Can be set to limit or not.
  RateLimiter facebookGraphRateLimiter_;
  void cleanupRequest(const ID requestID);
};
} // namespace diamond::network
