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

#include <diamond/foundation/graph.h>
#include <diamond/foundation/spring_solver.h>
#include <diamond/foundation/value.h>
#include "layer_looped_prototype.h"

extern const double UIKitScrollViewRubberBandingTension;
extern const double UIKitScrollViewRubberBandingFriction;
extern const double UIKitScrollViewRubberBandingMass;

namespace diamond::engine {
class ScrollPatch final : public InteractionLayerLoopedPatchPrototype {
 public:
  enum Ports : PortTag {
    Enable = 1,

    LayerID = 100,

    PositionX = 1000,
    PositionY = 1001,

    ScrollXStyle = 1010,
    ScrollYStyle = 1011,

    PageX = 1020,
    PageY = 1021,

    ScrollSettings = 1050,
  };

  PATCH_PROTOTYPE_USES_STATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

  static float
  decayScroll(float dt, float p, float* v, const float deceleration);
  static float rubberBand(
      float t,
      float dt,
      float p,
      float* v,
      SpringSolver2d* springSolver);
};

class ScrollSettingsPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    DirectionLocking = 1000,
    DecelerationRate = 1001,

    JumpX = 1010,
    JumpY = 1011,

    JumpStyleX = 1020,
    JumpStyleY = 1021,

    JumpPositionX = 1030,
    JumpPositionY = 1031,

    PagePadding = 1040,
    PageSize = 1041,
    ContentSize = 1042,

    ScrollSettings = 1050,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
