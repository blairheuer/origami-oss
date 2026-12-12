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
#include <memory>

#include <diamond/network/INetworkRequestManager.h>
#include <diamond/networkRequestManager/NetworkRequestInputs.h>

namespace diamond::network {

/// Stores state for a network request.
struct NetworkRequestInfo {
  NetworkRequestInputs inputs = {};

  std::unique_ptr<diamond::network::HttpRequestToken> requestToken =
      nullptr;

  NetworkRequestCallback callback;

  bool operator==(const NetworkRequestInfo& other) const;
  bool operator!=(const NetworkRequestInfo& other) const;
  size_t hash(void) const;
};
} // namespace diamond::network

namespace std {
template <>
struct hash<diamond::network::NetworkRequestInfo> {
  size_t operator()(const diamond::network::NetworkRequestInfo& info) const;
};
} // namespace std
