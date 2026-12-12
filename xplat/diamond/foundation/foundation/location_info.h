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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
struct LocationInfo {
  bool authorized = false;
  Float longitude = 0.0f;
  Float latitude = 0.0f;
  std::string currentLocationName;

  bool operator==(const LocationInfo& other) const {
    return authorized == other.authorized && longitude == other.longitude &&
        latitude == other.latitude &&
        currentLocationName == other.currentLocationName;
  }
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::LocationInfo> {
  size_t operator()(diamond::engine::LocationInfo const& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s.authorized);
    diamond::hash_combine(seed, s.longitude);
    diamond::hash_combine(seed, s.latitude);
    diamond::hash_combine(seed, s.currentLocationName);
    return seed;
  }
};
} // namespace std
