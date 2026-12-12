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

#include <folly/container/F14Set-fwd.h>
#include "prototype.h"

namespace diamond::engine {
class MotionPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Enable = 99,
    Hardware = 100,
    HasAcceleration = 1001,
    Acceleration = 1002,
    HasRotationRate = 1011,
    RotationRate = 1012,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify client motion data observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
