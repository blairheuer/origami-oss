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

#include <EngineConfig/INetworkRequestManagerEngineConfig.h>
#include <folly/memory/not_null.h>
#include "NetworkRequestService.h"

namespace diamond::network {
class NetworkRequestServiceProvider {
 public:
  static void setNetworkRequestService(
      const NetworkRequestServiceType serviceType,
      std::shared_ptr<NetworkRequestService> service);
  static void removeNetworkRequestService(
      const NetworkRequestServiceType serviceType);
  /// Returns the service for the type, or nullptr if none is available. On
  /// Apple platforms the NSURLSession service is installed on first use.
  static std::shared_ptr<NetworkRequestService> getSharedNetworkRequestService(
      const NetworkRequestServiceType serviceType,
      const folly::not_null_shared_ptr<
          diamond::engine::INetworkRequestManagerEngineConfig>& engineConfig);
};
} // namespace diamond::network
