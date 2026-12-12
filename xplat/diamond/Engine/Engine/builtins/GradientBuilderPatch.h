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

/// GradientBuilderPatch combines multiple gradient stops into a gradient color.
///
/// Takes type, start/end positions, and multiple stop inputs.

class GradientBuilderPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    TYPE = 1,
    START = 2,
    END = 3,
    STOP = 4,
    RATIO = 5,
    COLOR = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

} // namespace diamond::engine
