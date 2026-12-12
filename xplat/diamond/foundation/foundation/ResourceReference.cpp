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

#include "ResourceReference.h"

#include <diamond/utils/hash.h>

namespace diamond::engine {
bool ResourceReference::operator==(const ResourceReference& other) const {
  return type == other.type && identifier == other.identifier;
}

bool ResourceReference::operator!=(const ResourceReference& other) const {
  return !(*this == other);
}

bool ResourceReference::operator<(const ResourceReference& other) const {
  if (type == other.type) {
    return identifier < other.identifier;
  } else {
    return type < other.type;
  }
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::ResourceReference>::operator()(
    const diamond::engine::ResourceReference& r) const {
  size_t seed = 0;
  diamond::hash_combine(seed, r.identifier);
  diamond::hash_combine(seed, r.type);
  return seed;
}
