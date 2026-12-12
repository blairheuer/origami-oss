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

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
struct RendererMotionInfo {
  bool hasAccelerationData;
  FloatVec3 acceleration;

  bool hasRotationData;
  FloatVec3 rotationRate; // Euler angles

  const bool operator==(const RendererMotionInfo& other) const {
    return hasAccelerationData == other.hasAccelerationData &&
        acceleration == other.acceleration &&
        hasRotationData == other.hasRotationData &&
        rotationRate == other.rotationRate;
  }
};
} // namespace diamond::engine
