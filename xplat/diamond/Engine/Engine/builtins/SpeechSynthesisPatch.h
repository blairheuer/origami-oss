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

#include <diamond/foundation/editor_data.h>
#include "prototype.h"

namespace diamond::engine {

/// SpeechSynthesisPatch converts text to speech using platform-native TTS APIs.
/// It outputs the current text being spoken and the range of the current word
/// for real-time highlighting support.
class SpeechSynthesisPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    // Inputs
    Text = 1,
    Play = 2,
    Reset = 3,
    Language = 4,

    // Outputs
    CurrentText = 20,
    RangeStart = 21,
    RangeLength = 22,
  };

  // NOTE: Similar to SoundPlayerPatch, we need to send the current state of the
  // TTS player on every frame to know if it exists at all and what the renderer
  // should do, so this always evaluates for now, but we should aim to improve
  // this.
  PATCH_PROTOTYPE_ALWAYS_NEEDS_EVALUATE

  [[nodiscard]] Patch prototypePatch(void) const override;
  void evaluate(IPatchEvaluationContext& ctx) const override;
};

} // namespace diamond::engine
