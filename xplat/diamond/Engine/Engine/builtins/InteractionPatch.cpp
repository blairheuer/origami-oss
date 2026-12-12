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

#include "InteractionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/TouchGestureHelpers.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/touch.h>
#include <diamond/performance/Trace.h>
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"

namespace diamond::engine {
struct InteractionPatchState : PatchState {
  GestureTouchesState s;
};

std::unique_ptr<PatchState> InteractionPatch::initialState() const {
  return std::make_unique<InteractionPatchState>();
}

void InteractionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Float frameTime = ctx.frameTime();
  const auto& touches = ctx.touches();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopLayer = ctx.readLoop(Ports::LayerID);

  Loop outputLoopDown;
  outputLoopDown.reserve(inputLoopCount);
  Loop outputLoopTap;
  outputLoopTap.reserve(inputLoopCount);
  Loop outputLoopPosition;
  outputLoopPosition.reserve(inputLoopCount);
  Loop outputLoopForce;
  outputLoopForce.reserve(inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<InteractionPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    bool down = false;
    bool tap = false;
    FloatVec2 position = FloatVec2Zero;
    Float force = 0.;

    if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
      const auto layerPath =
          ctx.layerPatchIndexPathFromLoop(inputLoopLayer, loopIndex);

      // Technically only need to update observed layer path when recently
      // enabled or the layer changes, but the layer itself could have been
      // disabled and re-enabled, so we must make sure the observation is in
      // sync everytime. If you try to optimize this, make sure interactions
      // still work on looped layers after disabling and re-enabling them.
      ctx.setObservedLayerPath(layerPath, loopIndex);

      // If we had a touch or tap last frame, we will need to turn it off.
      const bool hadTouchOrTapLastFrame =
          state->s.touch.has_value() || state->s.tapped;

      if (!hadTouchOrTapLastFrame && touches.empty()) {
        // No touch or tap to turn off and no relevant touch this frame, so
        // nothing to do.
      } else {
        // Process the touch for this patch.
        GestureTouchesState newState = processGestureTouch(
            state->s,
            layerPath,
            touches,
            frameTime,
            MultipleGestureProcessing::Allow);

        tap = newState.tapped;

        if (const auto& currentTouch = newState.touch;
            currentTouch.has_value()) {
          down = true;
          position = currentTouch->locationInLayer(layerPath);
          force = currentTouch->force;
        }

        state->s = std::move(newState);
      }

      if (down || tap) {
        needsScheduleOnRunLoopNextFrame = true;
      }
      if (tap) {
        performance::TraceEvent("InteractionTap", layerPath.legacyPatchID());
      }
    } else if (ctx.isDirtyAtLoopIndex(Ports::Enable, loopIndex)) {
      // Not enabled and that changed recently, so clear observation and state.
      ctx.clearObservedLayerPath(loopIndex);
      state->s = {};
    }

    outputLoopDown.emplace_back(down);
    outputLoopTap.emplace_back(tap);
    outputLoopForce.emplace_back(force);
    outputLoopPosition.emplace_back(position);
  }

  ctx.writeLoop(Ports::Down, std::move(outputLoopDown));
  ctx.writeLoop(Ports::Tap, std::move(outputLoopTap));
  ctx.writeLoop(Ports::PositionInParent, std::move(outputLoopPosition));
  ctx.writeLoop(Ports::Force, std::move(outputLoopForce));

  if (needsScheduleOnRunLoopNextFrame) {
    // Schedule so that we can turn off if the touch is gone.
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch InteractionPatch::prototypePatch() const {
  const TypeInfo pulse = {Type::BOOLEAN, SubtypeBool::Pulse};

  return Patch{
      .builtin = Builtin::INTERACTION,
      .name = "Interaction",
      .prototype = "builtin.layer.interaction",
      .inputs =
          {
              // This port is for the editor to provide us with which layer to
              // hit {"id" : <ident>}
              // We would use an integer, but we don't support a 64-bit unsigned
              // integer in Value / DEValue
              Port{
                  .name = "Layer",
                  .tag = LayerID,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Enable",
                  .tag = Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Down",
                  .tag = Down,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Tap",
                  .tag = InteractionPatch::Ports::Tap,
                  .typeInfo = pulse,
              },

              // TODO: Support these ports
              // Port{
              // .name = "Click",
              // .tag = InteractionPatch::Ports::Click,
              // .typeInfo = pulse,
              // },
              // Port{
              // .name = "Drag",
              // .tag = InteractionPatch::Ports::Drag,
              // .typeInfo = pulse,
              // },

              Port{
                  .name = "Position",
                  .tag = PositionInParent,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = FloatVec2{0.0, 0.0},
                  .editorData = PortEditorData{.hiddenValue = true},
              },
              Port{
                  .name = "Force",
                  .tag = Force,
                  .typeInfo = TypeInfo{Type::FLOAT},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {shortcut::InteractionShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
}
} // namespace diamond::engine
