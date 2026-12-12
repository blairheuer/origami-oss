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

#include <cstdint>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
struct MapViewOutput final {
  bool loading = false;
  uint64_t regionChangeSequence = 0;
  FloatVec2 visibleCenter = {};
  FloatVec2 visibleSpan = {};
  bool locatingUser = false;
  bool userLocationAvailable = false;
  FloatVec2 userLocation = {};

  bool operator==(const MapViewOutput& other) const {
    return loading == other.loading &&
        regionChangeSequence == other.regionChangeSequence &&
        visibleCenter == other.visibleCenter &&
        visibleSpan == other.visibleSpan &&
        locatingUser == other.locatingUser &&
        userLocationAvailable == other.userLocationAvailable &&
        userLocation == other.userLocation;
  }
};

using MapViewOutputMap = folly::F14FastMap<PatchIndexPath, MapViewOutput>;
} // namespace diamond::engine
