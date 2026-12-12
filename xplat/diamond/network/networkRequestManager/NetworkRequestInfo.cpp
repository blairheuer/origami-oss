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

#include "NetworkRequestInfo.h"

#include <diamond/utils/hash.h>

namespace diamond::network {
bool NetworkRequestInfo::operator==(const NetworkRequestInfo& other) const {
  return inputs == other.inputs && requestToken == other.requestToken;
}

bool NetworkRequestInfo::operator!=(const NetworkRequestInfo& other) const {
  return !(*this == other);
}

size_t NetworkRequestInfo::hash(void) const {
  size_t seed = 0;
  diamond::hash_combine(seed, inputs);
  diamond::hash_combine(seed, requestToken);
  return seed;
}
} // namespace diamond::network

size_t std::hash<diamond::network::NetworkRequestInfo>::operator()(
    const diamond::network::NetworkRequestInfo& info) const {
  return info.hash();
}
