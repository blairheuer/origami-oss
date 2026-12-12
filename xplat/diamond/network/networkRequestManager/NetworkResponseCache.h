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

#include <chrono>

#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>

namespace diamond::network {
/// Stores cached info for a network response.
struct NetworkResponseCache {
  std::optional<diamond::engine::Unstructured> headers = {};
  diamond::engine::ID cachedResourceID = diamond::engine::IDInvalid;

  void setTimeout(const std::chrono::seconds& timeout);

  bool isValid(void) const;

  bool operator==(const NetworkResponseCache& other) const;
  bool operator!=(const NetworkResponseCache& other) const;
  size_t hash(void) const;

 private:
  std::chrono::seconds::rep validUntilTime = 0;
};
} // namespace diamond::network

namespace std {
template <>
struct hash<diamond::network::NetworkResponseCache> {
  size_t operator()(const diamond::network::NetworkResponseCache& cache) const;
};
} // namespace std
