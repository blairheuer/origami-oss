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
/// This patch allows generating touches from the patch graph that work the
/// same as a touch from a user from the viewer.
class VirtualTouchPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Down = 1,
    Position = 2,
    Force = 3,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
