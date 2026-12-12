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

#include "NetworkRequestServiceProvider.h"

#include <folly/container/F14Map.h>
#include <memory>

#if __APPLE__
#include "URLSessionNetworkRequestService.h"
#endif

namespace diamond::network {
static folly::F14FastMap<
    NetworkRequestServiceType,
    std::shared_ptr<NetworkRequestService>>
    networkRequestServices_ = {};

void NetworkRequestServiceProvider::setNetworkRequestService(
    const NetworkRequestServiceType serviceType,
    std::shared_ptr<NetworkRequestService> service) {
  networkRequestServices_[serviceType] = std::move(service);
}

void NetworkRequestServiceProvider::removeNetworkRequestService(
    const NetworkRequestServiceType serviceType) {
  networkRequestServices_.erase(serviceType);
}

std::shared_ptr<NetworkRequestService>
NetworkRequestServiceProvider::getSharedNetworkRequestService(
    const NetworkRequestServiceType serviceType,
    const folly::not_null_shared_ptr<
        diamond::engine::INetworkRequestManagerEngineConfig>& engineConfig) {
#if __APPLE__
  installURLSessionNetworkRequestService();
#endif
  auto it = networkRequestServices_.find(serviceType);
  if (it != networkRequestServices_.end()) {
    return it->second;
  }
  return nullptr;
}
} // end namespace diamond::network
