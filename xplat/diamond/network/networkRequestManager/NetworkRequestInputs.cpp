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

#include "NetworkRequestInputs.h"

#include <diamond/utils/hash.h>

namespace diamond::network {
bool NetworkRequestInputs::operator==(const NetworkRequestInputs& other) const {
  return method == other.method && contentType == other.contentType &&
      url == other.url && getParams == other.getParams &&
      bodyParams == other.bodyParams && files == other.files &&
      headers == other.headers &&
      ExpectGraphQLStreamResponse == other.ExpectGraphQLStreamResponse;
}

bool NetworkRequestInputs::operator!=(const NetworkRequestInputs& other) const {
  return !(*this == other);
}

size_t NetworkRequestInputs::hash(void) const {
  size_t seed = 0;
  diamond::hash_combine(seed, method);
  diamond::hash_combine(seed, contentType);
  diamond::hash_combine(seed, url);
  diamond::hash_combine(seed, getParams);
  diamond::hash_combine(seed, bodyParams);
  for (const auto& [key, value] : files) {
    diamond::hash_combine(seed, key);
    diamond::hash_combine(seed, value);
  }
  diamond::hash_combine(seed, headers);
  diamond::hash_combine(seed, ExpectGraphQLStreamResponse);
  return seed;
}
} // namespace diamond::network

size_t std::hash<diamond::network::NetworkRequestInputs>::operator()(
    const diamond::network::NetworkRequestInputs& inputs) const {
  return inputs.hash();
}
