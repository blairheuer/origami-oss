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
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
class MomentumScrollingPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    SampleValue = 1,
    InputValue = 2,
    StartBoundary = 3,
    EndBoundary = 4,
    ScrollFriction = 5,
    RubberBandFriction = 6,
    RubberBandTension = 7,
    StickToBoundaries = 8,

    OutputValue = 100,
  };

  PATCH_PROTOTYPE_USES_STATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
