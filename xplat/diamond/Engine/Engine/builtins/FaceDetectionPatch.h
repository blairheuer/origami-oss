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

#include "prototype.h"

namespace diamond::engine {
class FaceDetectionPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Enable = 1,
    StreamLayer = 2,
    MaxFaces = 3,
    Quality = 4,
    Relative = 5,

    FaceDetected = 100,
    FacePosition = 101,
    FaceSize = 102,
    FaceAngle = 103,
    LeftEyeDetected = 104,
    LeftEyePosition = 105,
    RightEyeDetected = 106,
    RightEyePosition = 107,
    MouthDetected = 108,
    MouthPosition = 109,
    TrackingID = 110,
  };

  PATCH_PROTOTYPE_USES_STATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
