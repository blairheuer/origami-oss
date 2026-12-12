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

// NOTE: We choose a different underlying implementation for our diamond::map
// based on the platform for various reasons. If you want a platform-safe map,
// then use this implementation.
//
// One issue that this works around is that folly::F14FastMap becomes a
// std::unordered_map on linux by default, but that must have its key/value
// fully defined to be used in a struct. But we have many maps in structs from
// flatbuffers that then cannot compile. So using this allows us to keep
// folly::F14FastMap whenever possible and fallback to std::map to be used there
// (which allows it to compile without the key/value being fully defined).

#if defined(__linux__) || defined(__APPLE__)
#define DIAMOND_MAP_USE_FASTMAP 0
#else
#define DIAMOND_MAP_USE_FASTMAP 1
#endif

#if DIAMOND_MAP_USE_FASTMAP
#include <folly/container/F14Map.h>
#else
#include <map>
#endif

namespace diamond {

#if DIAMOND_MAP_USE_FASTMAP
template <typename Key, typename Mapped>
using map = folly::F14FastMap<Key, Mapped>;

/// Use this instead of map.reserve() since not all implementations support
/// reserve.
template <typename Key, typename Mapped>
inline void map_reserve(diamond::map<Key, Mapped>& map, size_t n) {
  map.reserve(n);
}

#else
template <typename Key, typename Mapped>
using map = std::map<Key, Mapped>;

/// Use this instead of map.reserve() since not all implementations support
/// reserve.
template <typename Key, typename Mapped>
inline void map_reserve(diamond::map<Key, Mapped>&, size_t) {
  // No-op because std::map does not support reserve
}
#endif

} // namespace diamond
