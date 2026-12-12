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
class GameControllerPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    CONNECTED = 200,
    BUTTON_A = 201,
    BUTTON_B = 202,
    BUTTON_X = 203,
    BUTTON_Y = 204,
    TRIGGER_L1 = 205,
    TRIGGER_R1 = 206,
    TRIGGER_L2 = 207,
    TRIGGER_R2 = 208,
    DPAD = 209,
    THUMBSTICK_LEFT = 210,
    THUMBSTICK_RIGHT = 211,
    PAUSE = 212,
    BUTTON_L3 = 213,
    BUTTON_R3 = 214,
    BUTTON_MENU = 215,
    BUTTON_HOME = 216,
    ACCELERATION = 217,
    ROTATION_RATE = 218,
    TOUCHPAD = 219,
  };

  PATCH_PROTOTYPE_USES_STATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify game controller connection observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
