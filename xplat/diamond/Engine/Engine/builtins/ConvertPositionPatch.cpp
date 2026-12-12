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

#include "ConvertPositionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/render_layer_utils.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
const folly::F14FastSet<PatchObservedEvent>&
ConvertPositionPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::LayerInfo,
      PatchObservedEvent::LayerLoopCount,
      PatchObservedEvent::LayerHierarchyChanged,
  };
  return observedEvents;
}

void ConvertPositionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopPosition = ctx.readLoop(Ports::Position);
  const Loop& inputLoopFromAnchor = ctx.readLoop(Ports::Anchor);
  const Loop& inputLoopFromParentLayerID =
      ctx.readLoop(Ports::FromParentLayerID);
  const Loop& inputLoopToParentLayerID = ctx.readLoop(Ports::ToParentLayerID);
  const Loop& inputLoopToAnchor = ctx.readLoop(Ports::ToAnchor);

  Loop outputLoopConvertedPosition;
  outputLoopConvertedPosition.reserve(inputLoopCount);
  Loop outputLoopError;
  outputLoopError.reserve(inputLoopCount);

  // Get root layer
  const auto& rootLayer = ctx.getLayerMustCheckIfValid(ctx.getRootLayerPath());

  // We currently do not know whether we ran because the layer info changed or
  // because the layer hierarchy changed, so we always update our observation as
  // if the layer hierarchy changed. This is inefficient and could be improved
  // if we could know the events that triggered evaluation.
  const bool forceUpdateObservedLayerPaths = true;

  // RenderState will be empty on the first frame, so we will fail to find the
  // layers and then won't be able to get info or observe them. So we should
  // always schedule to also run on the second frame as well. But do not early
  // return as we can at least output empty values.
  if (ctx.isFirstFrame()) {
    ctx.scheduleOnRunLoopNextFrame();
  }

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Confirm we have a root layer.
    if (!rootLayer.isValid()) {
      outputLoopConvertedPosition.emplace_back(FloatVec3Zero);
      outputLoopError.emplace_back(true);
      continue;
    }

    // Get from parent (use root if empty path)
    const auto fromParentPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopFromParentLayerID, loopIndex);
    const auto& fromParent = fromParentPath.empty()
        ? rootLayer
        : ctx.getLayerMustCheckIfValid(fromParentPath);
    if (!fromParent.isValid()) {
      outputLoopConvertedPosition.emplace_back(FloatVec3Zero);
      outputLoopError.emplace_back(true);
      continue;
    }

    // Get to parent (use root if empty path)
    // We don't allow the "toParent" to be looped. Always get loopIndex 0
    const auto toParentPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopToParentLayerID, loopIndex)
            .withLastLoopIndex(0);
    const auto& toParent = toParentPath.empty()
        ? rootLayer
        : ctx.getLayerMustCheckIfValid(toParentPath);
    if (!toParent.isValid()) {
      outputLoopConvertedPosition.emplace_back(FloatVec3Zero);
      outputLoopError.emplace_back(true);
      continue;
    }

    // Needed to calculate the transform, which has a perspective transform
    // depending on screen width
    const auto screenWidth = rootLayer.size.width();

    const FloatVec3 position = valueAtLoopIndex(inputLoopPosition, loopIndex);
    const FloatVec2 fromAnchor =
        valueAtLoopIndex(inputLoopFromAnchor, loopIndex);
    const FloatVec2 toAnchor = valueAtLoopIndex(inputLoopToAnchor, loopIndex);

    const bool updateObservedLayerPaths = forceUpdateObservedLayerPaths ||
        ctx.isDirtyAtLoopIndex(Ports::FromParentLayerID, loopIndex) ||
        ctx.isDirtyAtLoopIndex(Ports::ToParentLayerID, loopIndex);

    folly::F14FastSet<PatchIndexPath> visitedLayers;
    const auto convertedPosition = convertPoint(
        position,
        fromParent,
        toParent,
        screenWidth,
        fromAnchor,
        toAnchor,
        ctx,
        updateObservedLayerPaths ? &visitedLayers : nullptr);

    if (updateObservedLayerPaths) {
      // Clear existing observations and add each of the visited layers.
      ctx.clearObservedLayerPath(loopIndex);
      for (const auto& layerToObserve : visitedLayers) {
        ctx.addObservedLayerPath(layerToObserve, loopIndex);
      }
    }

    if (!convertedPosition.has_value()) {
      outputLoopConvertedPosition.emplace_back(FloatVec3Zero);
      outputLoopError.emplace_back(true);
      continue;
    }

    outputLoopConvertedPosition.emplace_back(convertedPosition.value());
    outputLoopError.emplace_back(false);
  }

  ctx.writeLoop(
      Ports::ConvertedPosition, std::move(outputLoopConvertedPosition));
  ctx.writeLoop(Ports::Error, std::move(outputLoopError));
}

Patch ConvertPositionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CONVERT_POSITION,
      .name = "Convert Position",
      .prototype = "builtin.layer.convertPosition",
      .inputs =
          {
              // This port is for the editor to provide us with which layer to
              // hit {"id" : <ident>}
              // We would use an integer, but we don't support a 64-bit unsigned
              // integer in Value / DEValue
              Port{
                  .name = "From Parent",
                  .tag = FromParentLayerID,
                  .typeInfo =
                      {Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = LayerDefaults::UNKNOWN_PARENT,
              },
              Port{
                  .name = "",
                  .tag = Position,
                  .typeInfo = Type::VEC3, // Not a "position" because it can't
                                          // be auto. It must be actual floats
                  .defaultValue = FloatVec3{0.0, 0.0, 0.0},
                  .editorData = PortEditorData{.hiddenName = true},
              },
              Port{
                  .name = "Anchor",
                  .tag = Anchor,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Anchor},
                  .defaultValue = LayerDefaults::ANCHOR,
              },
              Port{
                  .name = "To Parent",
                  .tag = ToParentLayerID,
                  .typeInfo =
                      {Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = LayerDefaults::UNKNOWN_PARENT,
              },
              Port{
                  .name = "To Anchor",
                  .tag = ToAnchor,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Anchor},
                  .defaultValue = LayerDefaults::ANCHOR,
              },
          },
      .outputs = {
          Port{
              .name = "",
              .tag = ConvertedPosition,
              .typeInfo = {Type::VEC3, SubtypeFloat::Position},
              .defaultValue = FloatVec3{0.0, 0.0, 0.0},
          },
          Port{
              .name = "Error",
              .tag = Error,
              .typeInfo = {Type::BOOLEAN},
              .defaultValue = false,
          },
      }};
}
} // namespace diamond::engine
