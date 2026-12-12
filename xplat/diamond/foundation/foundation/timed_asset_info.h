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

#include <optional>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
struct TimedAssetInfo {
  std::optional<Float> duration = std::nullopt;
  std::optional<Float> currentTime = std::nullopt;
  std::optional<FloatVec2> naturalSize = std::nullopt;

  bool operator==(const TimedAssetInfo& other) const {
    return duration == other.duration && currentTime == other.currentTime &&
        naturalSize == other.naturalSize;
  }
};

using TimedAssetInfoMap =
    folly::F14FastMap<PatchIndexPath, diamond::engine::TimedAssetInfo>;
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::TimedAssetInfo> {
  size_t operator()(diamond::engine::TimedAssetInfo const& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s.duration.has_value() ? *s.duration : 0.0);
    diamond::hash_combine(
        seed, s.currentTime.has_value() ? *s.currentTime : 0.0);
    diamond::hash_combine(
        seed, s.naturalSize.has_value() ? s.naturalSize->x : 0.0);
    diamond::hash_combine(
        seed, s.naturalSize.has_value() ? s.naturalSize->y : 0.0);
    return seed;
  }
};
} // namespace std
