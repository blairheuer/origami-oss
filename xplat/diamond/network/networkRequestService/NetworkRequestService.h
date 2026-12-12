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
#include <string>

#include <diamond/networkRequestService/HttpTypes.h>
#include <folly/executors/SequencedExecutor.h>

namespace diamond::network {
enum class NetworkRequestServiceType : uint8_t {
  Normal,
};

/// Sends HTTP requests for NetworkRequestManager. Platform subclasses
/// implement sendRequest; callbacks are delivered on executor().
class NetworkRequestService {
 public:
  NetworkRequestService();
  virtual ~NetworkRequestService() = default;

  const std::shared_ptr<folly::SequencedExecutor>& executor(void) const;

  /// Error description with any customization we want before sending to user.
  static std::string errorDescription(const diamond::network::HttpError& error);

  /// Error description for HTTP status code.
  static std::string errorDescriptionForHTTPStatusCode(
      const long httpStatusCode);

  virtual std::unique_ptr<diamond::network::HttpRequestToken> sendRequest(
      const diamond::network::HttpRequest& request,
      std::shared_ptr<diamond::network::HttpBodyProvider> requestBody,
      std::unique_ptr<diamond::network::HttpCallbacks> httpCallbacks,
      std::shared_ptr<folly::SequencedExecutor> executor) = 0;

 protected:
  std::shared_ptr<folly::SequencedExecutor> executor_ = nullptr;
};
} // namespace diamond::network
