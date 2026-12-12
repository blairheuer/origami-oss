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

#include <map>
#include <optional>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>
#include <folly/container/F14Map-fwd.h>

namespace diamond::engine {
struct AudioMeteringInfo {
  std::optional<Float> peakPowerLevel = std::nullopt;
  std::optional<Float> averagePowerLevel = std::nullopt;
  std::vector<float> fftData;

  bool operator==(const AudioMeteringInfo& other) const {
    return peakPowerLevel == other.peakPowerLevel &&
        averagePowerLevel == other.averagePowerLevel;
  }
};

typedef folly::F14FastMap<
    diamond::engine::PatchIndexPath,
    diamond::engine::AudioMeteringInfo>
    AudioMeteringInfoMap;
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::AudioMeteringInfo> {
  size_t operator()(diamond::engine::AudioMeteringInfo const& s) const {
    size_t seed = 0;
    diamond::hash_combine(
        seed, s.peakPowerLevel.has_value() ? *(s.peakPowerLevel) : 0.0);
    diamond::hash_combine(
        seed, s.averagePowerLevel.has_value() ? *(s.averagePowerLevel) : 0.0);
    return seed;
  }
};
} // namespace std
