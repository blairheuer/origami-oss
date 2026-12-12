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

#include "pulse_patch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"

namespace diamond::engine {
#pragma mark - PulsePatch

struct PulsePatchState final : PatchState {
  bool lastValue_ = false;
};

std::unique_ptr<PatchState> PulsePatch::initialState() const {
  return std::make_unique<PulsePatchState>();
}

void PulsePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

  Loop outputLoopTurnedOn;
  outputLoopTurnedOn.reserve(inputLoopCount);
  Loop outputLoopTurnedOff;
  outputLoopTurnedOff.reserve(inputLoopCount);

  // Track if any need turning off to know whether to schedule for next frame.
  bool anyNeedsTurnOff = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<PulsePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    const bool previous = state->lastValue_;
    const bool current = valueAtLoopIndex(inputLoopValue, loopIndex);
    state->lastValue_ = current;

    const bool turnedOn = !previous && current;
    outputLoopTurnedOn.emplace_back(turnedOn);

    const bool turnedOff = previous && !current;
    outputLoopTurnedOff.emplace_back(turnedOff);

    if (turnedOn || turnedOff) {
      anyNeedsTurnOff = true;
    }
  }

  ctx.writeLoop(Ports::TURNED_ON, std::move(outputLoopTurnedOn));
  ctx.writeLoop(Ports::TURNED_OFF, std::move(outputLoopTurnedOff));

  if (anyNeedsTurnOff) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

using namespace shortcut;

Patch PulsePatch::prototypePatch() const {
  TypeInfo pulseType = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse};

  return Patch{
      .builtin = Builtin::PULSE,
      .name = "Pulse",
      .prototype = "builtin.pulse",
      .inputs = {Port{
          .name = "On / Off",
          .tag = Ports::VALUE,
          .typeInfo = {Type::BOOLEAN},
          .defaultValue = false,
      }},
      .outputs =
          {
              Port{
                  .name = "Turned On",
                  .tag = Ports::TURNED_ON,
                  .typeInfo = pulseType,
                  .defaultValue = false,
              },
              Port{
                  .name = "Turned Off",
                  .tag = Ports::TURNED_OFF,
                  .typeInfo = pulseType,
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {PulseShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};

#pragma mark - PulseOnStartPatch

struct PulseOnStartPatchState final : PatchState {
  bool hasPulsed_ = false;
};

std::unique_ptr<PatchState> PulseOnStartPatch::initialState() const {
  return std::make_unique<PulseOnStartPatchState>();
}

void PulseOnStartPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // This is never looped, so just grab state from zeroth loop index.
  auto* const state =
      static_cast<PulseOnStartPatchState*>(ctx.stateAtLoopIndex(0));

  // We need to make sure that this pulses at the start or anytime that it is
  // newly inserted. So pulse if the state has not pulsed before. Exact frame
  // does not matter.
  const bool pulse = !state->hasPulsed_;

  // If pulse, then record that we have pulsed.
  if (pulse) {
    state->hasPulsed_ = true;
  }

  ctx.writeLoop(Ports::PULSE, {pulse});

  // Anytime we pulse, we will need to turn it off.
  if (pulse) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch PulseOnStartPatch::prototypePatch() const {
  TypeInfo pulseType = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse};

  return Patch{
      .builtin = Builtin::PULSE_ON_START,
      .name = "When Prototype Starts",
      .prototype = "builtin.pulseOnStart",
      .outputs =
          {
              Port{
                  .tag = Ports::PULSE,
                  .typeInfo = pulseType,
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Begin", "Open", "Load"},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryTime,
                  },
          },
  };
};
} // namespace diamond::engine
