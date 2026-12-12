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

#include "NetworkResponseCache.h"

#include <diamond/utils/hash.h>

namespace diamond::network {
inline std::chrono::seconds::rep now(void) {
  return std::chrono::duration_cast<std::chrono::seconds>(
             std::chrono::system_clock::now().time_since_epoch())
      .count();
}

void NetworkResponseCache::setTimeout(const std::chrono::seconds& timeout) {
  validUntilTime = (now() + timeout.count());
}

bool NetworkResponseCache::isValid(void) const {
  return validUntilTime > now();
}

bool NetworkResponseCache::operator==(const NetworkResponseCache& other) const {
  return validUntilTime == other.validUntilTime && headers == other.headers &&
      cachedResourceID == other.cachedResourceID;
}

bool NetworkResponseCache::operator!=(const NetworkResponseCache& other) const {
  return !(*this == other);
}

size_t NetworkResponseCache::hash(void) const {
  size_t seed = 0;
  diamond::hash_combine(seed, validUntilTime);
  diamond::hash_combine(seed, headers);
  diamond::hash_combine(seed, cachedResourceID);
  return seed;
}
} // namespace diamond::network

size_t std::hash<diamond::network::NetworkResponseCache>::operator()(
    const diamond::network::NetworkResponseCache& cache) const {
  return cache.hash();
}
