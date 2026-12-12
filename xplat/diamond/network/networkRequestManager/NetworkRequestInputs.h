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

#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/network/NetworkUtils.h>
#include <folly/container/F14Map.h>

namespace diamond::network {
/// Stores all the inputs for a network request to be able to check if two
/// requests are the same and to store cached responses.
struct NetworkRequestInputs {
  diamond::network::HTTPRequestMethod method;
  diamond::network::HTTPRequestContentType contentType;
  std::string url;
  diamond::engine::Unstructured getParams;
  diamond::engine::Unstructured bodyParams;
  diamond::network::NetworkRequestFiles files;
  diamond::engine::Unstructured headers;
  bool ExpectGraphQLStreamResponse{false};

  bool operator==(const NetworkRequestInputs& other) const;
  bool operator!=(const NetworkRequestInputs& other) const;
  size_t hash(void) const;
};
} // namespace diamond::network

namespace std {
template <>
struct hash<diamond::network::NetworkRequestInputs> {
  size_t operator()(const diamond::network::NetworkRequestInputs& inputs) const;
};
} // namespace std
