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

#include "animation.h"

namespace diamond::engine {
bool Animation::_animationsSlowed = false;
} // namespace diamond::engine

namespace diamond::animation {
template <typename T>
static bool _isStable(const T& value, const T& target, const T& velocity) {
  return velocityEqual(velocity, T{0}) && valueEqual(target, value);
}

bool isStable(
    const Value& value,
    const Value& target,
    const Value& velocity,
    const Type T) {
  switch (T) {
    case Type::VEC2:
    case Type::SPACING_VEC2:
    case Type::DIMENSION_VEC2:
      return _isStable<diamond::engine::FloatVec2>(value, target, velocity);
    case Type::VEC3:
      return _isStable<diamond::engine::FloatVec3>(value, target, velocity);
    case Type::VEC4:
      return _isStable<diamond::engine::FloatVec4>(value, target, velocity);
    case Type::FLOAT:
    case Type::BOOLEAN:
    case Type::INTEGER:
    case Type::IMAGE:
    case Type::VIDEO:
    case Type::SOUND:
    case Type::PATH:
    case Type::STRING:
    case Type::UNSTRUCTURED:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::DIMENSION:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::KEYFRAMES:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::SPARK_EFFECT:
    case Type::LOTTIE_ANIMATION:
    case Type::LAYER_EFFECTS:
    case Type::RAW_DATA:
    case Type::MODEL_3D:
    case Type::COLOR:
      return _isStable<Float>(value, target, velocity);
  }
}

} // namespace diamond::animation
