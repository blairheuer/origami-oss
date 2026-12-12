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

#include <diamond/networkRequestService/HttpTypes.h>
#include <exception>
#include <functional>
#include <memory>

#include <diamond/foundation/types.h>

namespace diamond::network {

class INetworkCallbackDelegate {
 public:
  virtual ~INetworkCallbackDelegate() = default;
  virtual void successHandler(
      const engine::ID requestID,
      diamond::network::HttpResponse&& response,
      std::unique_ptr<folly::IOBuf> ioBuf,
      bool isEOM) = 0;
  virtual void failureHandler(
      const engine::ID requestID,
      const diamond::network::HttpError&) = 0;
};
/**
 This class most of the time behaves like a simple buffering callback.
 In which it buffers the response and sends either a single success callback
 with response and data at EOM, or a failure callback if an error occurs. But
 for the case the content type is x-ndjson this class instead sends the partial
 responses instead of buffering them.
 */
class NetworkCallbackManager : public diamond::network::HttpCallbacks {
 public:
  NetworkCallbackManager(
      const engine::ID requestId,
      std::weak_ptr<INetworkCallbackDelegate> callbackDelegate,
      bool ExpectGraphQLStreamResponse);

  // Clients using NetworkCallbackManager should never interact with these
  // methods
  // - these are called by the service internals in response to incoming data.
  void onStarted(const diamond::network::HttpRequest& sentRequest) override;
  void onUploadProgress(int64_t progress, int64_t size) override;
  void onResponse(diamond::network::HttpResponse&&) override;
  void onBody(std::unique_ptr<folly::IOBuf> ioBuf) override;
  void onEOM(diamond::network::HttpSummary&& summary) override;
  void onError(
      const diamond::network::HttpError&,
      diamond::network::HttpSummary&& summary) override;
  void onWillRetry(
      const diamond::network::HttpError&,
      diamond::network::HttpSummary&& summary) override;

 private:
  engine::ID requestId_;
  std::weak_ptr<INetworkCallbackDelegate> callbackDelegate_;
  diamond::network::HttpResponse response_;
  std::unique_ptr<folly::IOBuf> ioBuf_;
  std::unique_ptr<folly::IOBuf> streamBuffer_;
  bool supportsPartialUpdates_{false};
  bool ExpectGraphQLStreamResponse_{false};
};
} // namespace diamond::network
