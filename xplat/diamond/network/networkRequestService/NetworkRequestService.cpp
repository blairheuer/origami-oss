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

#include <diamond/networkRequestService/HttpTypes.h>
#include "NetworkRequestService.h"

#include <folly/executors/SerialExecutor.h>

namespace diamond::network {

// NSURLErrorTimedOut, reported by the Apple service.
static constexpr long kURLErrorTimedOut = -1001;

NetworkRequestService::NetworkRequestService() {
  // Callbacks are handled serially to preserve response -> body -> EOM order.
  auto executor = folly::SerialExecutor::create();
  auto& t = dynamic_cast<folly::SerialExecutor&>(*executor);
  executor_ = std::shared_ptr<folly::SerialExecutor>(
      &t, [e = executor](folly::SerialExecutor*) {});
}

const std::shared_ptr<folly::SequencedExecutor>&
NetworkRequestService::executor(void) const {
  return executor_;
}

std::string NetworkRequestService::errorDescription(
    const diamond::network::HttpError& error) {
  if (error.errorCode() == diamond::network::HttpErrorCode::TransientError &&
      error.domain() == "NSURLErrorDomain" &&
      error.code() == kURLErrorTimedOut) {
    return "The request timed out.";
  }
  return "Unknown error.";
}

std::string NetworkRequestService::errorDescriptionForHTTPStatusCode(
    const long httpStatusCode) {
  return "HTTP status code " + std::to_string(httpStatusCode);
}

} // end namespace diamond::network
