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
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
struct Face {
  ID identifier = IDInvalid;
  FloatVec2 imageSize = {0.0, 0.0};

  FloatVec2 facePosition = {0.0, 0.0};
  FloatVec2 faceSize = {0.0, 0.0};
  std::optional<Float> faceAngle = std::nullopt;

  std::optional<FloatVec2> leftEyePosition = std::nullopt;
  std::optional<FloatVec2> rightEyePosition = std::nullopt;
  std::optional<FloatVec2> mouthPosition = std::nullopt;

  bool operator==(const Face& other) const {
    return identifier == other.identifier &&
        facePosition == other.facePosition && faceSize == other.faceSize &&
        faceAngle == other.faceAngle &&
        leftEyePosition == other.leftEyePosition &&
        rightEyePosition == other.rightEyePosition &&
        mouthPosition == other.mouthPosition;
  }
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::Face> {
  size_t operator()(diamond::engine::Face const& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s.identifier);
    diamond::hash_combine(seed, s.facePosition.x);
    diamond::hash_combine(seed, s.facePosition.y);
    diamond::hash_combine(seed, s.faceSize.x);
    diamond::hash_combine(seed, s.faceSize.y);
    diamond::hash_combine(seed, s.faceAngle ? *s.faceAngle : 0.0);
    diamond::hash_combine(seed, s.leftEyePosition ? s.leftEyePosition->x : 0.0);
    diamond::hash_combine(seed, s.leftEyePosition ? s.leftEyePosition->y : 0.0);
    diamond::hash_combine(
        seed, s.rightEyePosition ? s.rightEyePosition->x : 0.0);
    diamond::hash_combine(
        seed, s.rightEyePosition ? s.rightEyePosition->y : 0.0);
    diamond::hash_combine(seed, s.mouthPosition ? s.mouthPosition->x : 0.0);
    diamond::hash_combine(seed, s.mouthPosition ? s.mouthPosition->y : 0.0);
    return seed;
  }
};
} // namespace std
