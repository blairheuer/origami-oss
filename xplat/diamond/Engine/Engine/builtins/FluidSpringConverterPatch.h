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

// Converts SwiftUI's `Spring(duration:bounce:)` parameters into the Response +
// Damping that `FluidSpringAnimationPatch` consumes, so designers can
// author springs either way. Matches SwiftUI's mapping: response = duration,
// and damping = 1 - bounce for bounce >= 0, or 1 / (1 + bounce) for
// bounce < 0.
class FluidSpringConverterPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Duration = 1,
    Bounce = 2,

    Response = 101,
    Damping = 102,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
