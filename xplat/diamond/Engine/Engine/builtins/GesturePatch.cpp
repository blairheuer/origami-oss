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

#include "GesturePatch.h"

#include <optional>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/touch.h>
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"

namespace diamond::engine {
using namespace shortcut;

const Float tapThresholdDistance = 4.0;

namespace {
struct GesturePatchState : PatchState {
  std::optional<Touch> currentTouch = std::nullopt;
  FloatVec2 touchInitialPosition = FloatVec2Zero;
  FloatVec2 touchInitialGlobalPosition = FloatVec2Zero;
  bool touchMoved = false;
  bool tapped = false;
};
} // anonymous namespace

std::unique_ptr<PatchState> GesturePatch::initialState() const {
  return std::make_unique<GesturePatchState>();
}

void GesturePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Float frameTimeDelta = ctx.frameDeltaTime();
  const auto& touches = ctx.touches();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopLayer = ctx.readLoop(Ports::LayerID);

  Loop outputLoopDown;
  outputLoopDown.reserve(inputLoopCount);
  Loop outputLoopTap;
  outputLoopTap.reserve(inputLoopCount);
  Loop outputLoopVelocity;
  outputLoopVelocity.reserve(inputLoopCount);
  Loop outputLoopTranslation;
  outputLoopTranslation.reserve(inputLoopCount);
  Loop outputLoopPosition;
  outputLoopPosition.reserve(inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<GesturePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    bool down = false;
    bool tap = false;
    FloatVec2 velocity = FloatVec2Zero;
    FloatVec2 translation = FloatVec2Zero;
    FloatVec2 position = FloatVec2Zero;

    if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
      const auto layerPath =
          ctx.layerPatchIndexPathFromLoop(inputLoopLayer, loopIndex);

      // Technically only need to update observed layer path when recently
      // enabled or the layer changes, but the layer itself could have been
      // disabled and re-enabled, so we must make sure the observation is in
      // sync everytime. If you try to optimize this, make sure gestures still
      // work on looped layers after disabling and re-enabling them.
      ctx.setObservedLayerPath(layerPath, loopIndex);

      // If we had a touch or tap last frame, we will need to turn it off.
      const auto& prevTouch = state->currentTouch;
      const bool hadTouchOrTapLastFrame =
          prevTouch.has_value() || state->tapped;

      if (!hadTouchOrTapLastFrame && touches.empty()) {
        // No touch or tap to turn off and no touches to possibly have this
        // frame, so nothing to do.
      } else {
        std::optional<Touch> currentTouch = std::nullopt;
        if (prevTouch.has_value()) {
          // First, try to keep the same touch if we were already tracking on
          // last frame
          const auto touchID = prevTouch->identifier;
          const auto foundTouch = std::find_if(
              std::begin(touches), std::end(touches), [touchID](const Touch t) {
                return t.identifier == touchID;
              });

          if (foundTouch != std::end(touches)) {
            currentTouch = *foundTouch;
          }
        }
        if (!currentTouch) {
          // Check for a new touch intersecting the layer only when the
          // "gesture" starts
          const auto foundTouch = std::find_if(
              std::begin(touches),
              std::end(touches),
              [layerPath](const Touch t) {
                return layerPath.empty() || t.doesHit(layerPath);
              });

          if (foundTouch != std::end(touches)) {
            currentTouch = *foundTouch;
          }
        }

        if (!hadTouchOrTapLastFrame && !currentTouch.has_value()) {
          // No touch or tap to turn off and no relevant touch this frame, so
          // nothing to do.
        } else {
          bool touchMoved = false;
          if (currentTouch.value_or(Touch()).identifier !=
              prevTouch.value_or(Touch()).identifier) {
            // If the identifier changed (if either optional is ::none, consider
            // the id 0)
            if (prevTouch) {
              tap = !state->touchMoved;
            }

            // Store the initial position only once when we first get this touch
            if (currentTouch) {
              state->touchInitialPosition = currentTouch->layerLocation;
              state->touchInitialGlobalPosition = currentTouch->location;
            }
          } else if (
              currentTouch && prevTouch &&
              currentTouch->identifier == prevTouch->identifier) {
            // If the identifier is the same as last frame
            touchMoved = state->touchMoved ||
                length(
                    state->touchInitialGlobalPosition -
                    currentTouch->location) > tapThresholdDistance;
          }

          if (touchMoved) {
            // Compute velocity.
            FloatVec2 delta =
                (currentTouch->layerLocation -
                 state->currentTouch->layerLocation);
            delta.y *= -1.0f;

            // Compute velocity.
            velocity = delta / frameTimeDelta;

            // Compute translation.
            translation =
                (currentTouch->location - state->touchInitialGlobalPosition);
          }

          down = currentTouch.has_value();

          if (down) {
            position = currentTouch->locationInLayer(layerPath);
          }

          state->currentTouch = currentTouch;
          state->tapped = tap;
          state->touchMoved = touchMoved;
        }
      }

      if (down || tap) {
        needsScheduleOnRunLoopNextFrame = true;
      }
    } else if (ctx.isDirtyAtLoopIndex(Ports::Enable, loopIndex)) {
      // Not enabled and that changed recently, so clear observation and state.
      ctx.clearObservedLayerPath(loopIndex);

      state->currentTouch = std::nullopt;
      state->touchInitialPosition = FloatVec2Zero;
      state->touchMoved = false;
      state->tapped = false;
    }

    outputLoopDown.emplace_back(down);
    outputLoopTap.emplace_back(tap);
    outputLoopVelocity.emplace_back(velocity);
    outputLoopTranslation.emplace_back(translation);
    outputLoopPosition.emplace_back(position);
  }

  ctx.writeLoop(Ports::Down, std::move(outputLoopDown));
  ctx.writeLoop(Ports::Tap, std::move(outputLoopTap));
  ctx.writeLoop(Ports::Velocity, std::move(outputLoopVelocity));
  ctx.writeLoop(Ports::Translation, std::move(outputLoopTranslation));
  ctx.writeLoop(Ports::PositionInParent, std::move(outputLoopPosition));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch GesturePatch::prototypePatch() const {
  const TypeInfo pulse = {Type::BOOLEAN, SubtypeBool::Pulse};

  return Patch{
      .builtin = Builtin::GESTURE,
      .name = "Gesture",
      .prototype = "builtin.layer.gesture",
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
                  .tag = GesturePatch::Ports::Tap,
                  .typeInfo = pulse,
              },
              Port{
                  .name = "Position",
                  .tag = PositionInParent,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = FloatVec2Zero,
                  .editorData = PortEditorData{.hiddenValue = true},
              },
              Port{
                  .name = "Velocity",
                  .tag = Velocity,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
                  .defaultValue = FloatVec2Zero,
                  .editorData = PortEditorData{.hiddenValue = true},
              },
              Port{
                  .name = "Translation",
                  .tag = Translation,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
                  .defaultValue = FloatVec2Zero,
                  .editorData = PortEditorData{.hiddenValue = true},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
}
} // namespace diamond::engine
