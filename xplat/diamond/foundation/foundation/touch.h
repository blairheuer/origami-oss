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

#include <diamond/core/map.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/touch_enums_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
struct Touch {
  // WARNING: You must update TouchF (touch.fbs) and regenerate flatbuffers when
  // adding properties to this struct.

  ID identifier = IDInvalid;
  FloatVec2 location = {0.0, 0.0};
  Float force = 0.0;
  FloatVec2 layerLocation = {0.0, 0.0};
  diamond::map<ID, Touch> ancestorTouches = {};
  MouseButton mouseButton = MouseButton::None;

  PatchIndexPath layerPath;

  bool operator==(const Touch& other) const {
    return identifier == other.identifier && location == other.location &&
        force == other.force && layerPath == other.layerPath &&
        layerLocation == other.layerLocation &&
        ancestorTouches == other.ancestorTouches &&
        mouseButton == other.mouseButton;
  }

  friend std::ostream& operator<<(std::ostream& os, const Touch& t);

  /// Returns the location of the touch in the given layer.
  FloatVec2 locationInLayer(const PatchIndexPath& checkLayerPath) const;

  /**
   * @param checkLayerPath The path of the layer being hit tested.
   * @return Whether the touch hits the specified layer with loop index and
   * count (or an ancestor).
   */
  bool doesHit(const PatchIndexPath& checkLayerPath) const;

  Unstructured::Map asUnstructured(void) const;
};

inline FloatVec2 Centroid(std::vector<Touch> const& touches) {
  FloatVec2 centroid = {0.0f, 0.0f};
  const int touchCount = static_cast<int>(touches.size());
  for (auto const& touch : touches) {
    centroid += touch.location;
  }

  return centroid / touchCount;
}
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::Touch> {
  size_t operator()(diamond::engine::Touch const& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s.identifier);
    diamond::hash_combine(seed, s.location.x);
    diamond::hash_combine(seed, s.location.y);
    diamond::hash_combine(seed, s.force);
    diamond::hash_combine(seed, s.layerPath.hash());
    diamond::hash_combine(seed, s.mouseButton);
    return seed;
  }
};
} // namespace std
