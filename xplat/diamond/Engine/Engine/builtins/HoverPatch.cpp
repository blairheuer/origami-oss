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

#include "HoverPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/touch.h>
#include "PatchState.h"

namespace diamond::engine {
void HoverPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto& mouseHovers = ctx.mouseHovers();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopLayer = ctx.readLoop(Ports::LayerID);

  Loop outputLoopHover = ctx.copyOutputLoop(Ports::Hover, inputLoopCount);
  Loop outputLoopPosition =
      ctx.copyOutputLoop(Ports::PositionInParent, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    bool hovered = false;
    FloatVec2 positionInParent = FloatVec2Zero;

    if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
      const auto layerPath =
          ctx.layerPatchIndexPathFromLoop(inputLoopLayer, loopIndex);

      // Technically only need to update observed layer path when recently
      // enabled or the layer changes, but the layer itself could have been
      // disabled and re-enabled, so we must make sure the observation is in
      // sync everytime. If you try to optimize this, make sure hovers still
      // work on looped layers after disabling and re-enabling them.
      ctx.setObservedLayerPath(layerPath, loopIndex);

      if (valueAtLoopIndex(outputLoopHover, loopIndex)) {
        // If we were hovered last frame, we have to evaluate to possibly turn
        // off hover.
      } else if (ctx.isDirtyAtLoopIndex(Ports::LayerID, loopIndex)) {
        // Evaluate if layer identifier changes.
      } else if (!mouseHovers.empty()) {
        // Evaluate if there are any potential hovers.
      } else {
        continue; // Nothing to do.
      }

      // NOTE: This currently returns whether the layer was hovered over at all
      // (ignoring being occluded by layers above it). If you want to add the
      // ability to exclude occluded hovers, then note that the mouseHovers
      // vector is in order from front to back, so the first touch is the one
      // that is not occluded.

      for (const auto& t : mouseHovers) {
        if (t.doesHit(layerPath)) {
          hovered = true;
          positionInParent = t.location;
          break;
        }
      }
    } else if (ctx.isDirtyAtLoopIndex(Ports::Enable, loopIndex)) {
      // Not enabled and that changed recently, so clear observation.
      ctx.clearObservedLayerPath(loopIndex);
    }

    outputLoopHover[loopIndex] = hovered;
    outputLoopPosition[loopIndex] = positionInParent;

    if (hovered) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::Hover, std::move(outputLoopHover));
  ctx.writeLoop(Ports::PositionInParent, std::move(outputLoopPosition));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch HoverPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::HOVER,
      .name = "Hover",
      .prototype = "builtin.layer.hover",
      .inputs =
          {
              // This port is for the editor to provide us with which layer to
              // hit {"id" : <ident>}
              // We would use an integer, but we don't support a 64-bit unsigned
              // integer in Value / DEValue
              Port{
                  .name = "Layer",
                  .tag = Ports::LayerID,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Hover",
                  .tag = Ports::Hover,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Position",
                  .tag = PositionInParent,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = FloatVec2{0.0, 0.0},
                  .editorData = PortEditorData{.hiddenValue = true},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                      .deviceType = kEditorDataLibraryInfoDeviceTypeDesktop,
                  },
          },
  };
}
} // namespace diamond::engine
