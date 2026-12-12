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
class DeviceOrientationPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    DefaultInterfaceOrientation = 101,
    Portrait = 102,
    LandscapeRight = 103,
    LandscapeLeft = 104,
    PortraitUpsideDown = 105,

    // SupportedInterfaceOrientations = 201, // This used to exist but was
    // always hidden
  };

  // Needs to always evaluate to send back state to evaluator. Once we only care
  // about changes, we can stop evaluating all the time.
  PATCH_PROTOTYPE_ALWAYS_NEEDS_EVALUATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
