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

#include "HandJointDetectionPatch.h"

#include <algorithm>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/hand_joint_generated.h>
#include <diamond/foundation/image_detector_request_generated.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/value.h>
#include "image_detection_patches_utils.h"

namespace diamond::engine {
using namespace image_detection;

std::unique_ptr<PatchState> HandJointDetectionPatch::initialState() const {
  return std::make_unique<ImageDetectionPatchState>();
}

namespace {

Unstructured::Map jointToMap(
    const FloatVec2& position,
    const PositioningAdjustment& adjustment) {
  const FloatVec2 adjusted = adjustPosition(position, adjustment);
  return Unstructured::Map{
      {"x", Unstructured(static_cast<Float>(adjusted.x))},
      {"y", Unstructured(static_cast<Float>(adjusted.y))},
  };
}

Unstructured::Array jointGroupToArray(
    const HandJointGroup& group,
    const PositioningAdjustment& adjustment) {
  return Unstructured::Array{
      Unstructured(jointToMap(group.tip.position, adjustment)),
      Unstructured(jointToMap(group.dip.position, adjustment)),
      Unstructured(jointToMap(group.pip.position, adjustment)),
      Unstructured(jointToMap(group.mcp.position, adjustment)),
  };
}

Unstructured::Map handToMap(
    const DetectedHand& hand,
    const PositioningAdjustment& adjustment) {
  return Unstructured::Map{
      {"chirality", Unstructured(static_cast<Integer>(hand.chirality))},
      {"wrist", Unstructured(jointToMap(hand.wrist.position, adjustment))},
      {"fingers",
       Unstructured(
           Unstructured::Array{
               Unstructured(jointGroupToArray(hand.thumb, adjustment)),
               Unstructured(jointGroupToArray(hand.index, adjustment)),
               Unstructured(jointGroupToArray(hand.middle, adjustment)),
               Unstructured(jointGroupToArray(hand.ring, adjustment)),
               Unstructured(jointGroupToArray(hand.little, adjustment)),
           })},
  };
}

} // namespace

void HandJointDetectionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  if (!ctx.isPrimaryEvaluator()) {
    return;
  }

  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopStreamLayer = ctx.readLoop(Ports::StreamLayer);
  const Loop& inputLoopMaxHands = ctx.readLoop(Ports::MaxHands);
  const Loop& inputLoopPositioning = ctx.readLoop(Ports::Positioning);

  const LoopIndex loopIndex = 0;

  const Integer maxHands = valueAtLoopIndex(inputLoopMaxHands, loopIndex);

  std::vector<DetectedHand> hands;
  std::optional<RenderLayer> l = std::nullopt;

  const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
  if (enabled) {
    const auto layerPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopStreamLayer, loopIndex);

    auto feature = ctx.detectedFeatures(layerPath);
    if (feature.has_value()) {
      hands = feature->hands;
    }

    auto* const state =
        static_cast<ImageDetectionPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    state->layerPath = layerPath;

    const auto& layer = ctx.getLayerMustCheckIfValid(layerPath);
    if (layer.isValid()) {
      l = layer;
      if (renderLayerNeedsImageDetection(layer, ctx, state, feature)) {
        ctx.setImageDetectorRequest({
            .detectorType = ImageDetectorType::HAND,
            .layerPath = layerPath,
            .maxFeatures = static_cast<int32_t>(maxHands),
        });
        state->type = layer.type;
        state->lastDirtiedEngineFrame = layer.lastDirtiedEngineFrame;
      }
    } else {
      state->type = RenderLayerType::DEFAULT;
      state->lastDirtiedEngineFrame = 0;
    }
  }

  const Integer numHandsDetected =
      std::min(static_cast<Integer>(hands.size()), maxHands);

  PositioningAdjustment adjustment;
  if (enabled && numHandsDetected > 0) {
    const bool relativePositioning =
        static_cast<DetectorPositionType>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopPositioning, loopIndex))) ==
        DetectorPositionType::Relative;
    if (l.has_value() && relativePositioning) {
      adjustment = positioningAdjustment(ctx, *l, hands.front().imageSize);
    }
  }

  Unstructured::Array handsArray;
  const size_t count = static_cast<size_t>(numHandsDetected);
  handsArray.reserve(count);

  for (size_t i = 0; i < count; ++i) {
    handsArray.emplace_back(handToMap(hands[i], adjustment));
  }

  Loop handsLoop;
  handsLoop.emplace_back(Unstructured(std::move(handsArray)));
  ctx.writeLoop(Ports::Hands, std::move(handsLoop));

  if (enabled) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch HandJointDetectionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::HAND_JOINT_DETECTION,
      .name = "Hand Joint Detection",
      .prototype = "builtin.handJointDetection",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Layer",
                  .tag = Ports::StreamLayer,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Max Hands",
                  .tag = Ports::MaxHands,
                  .typeInfo =
                      TypeInfo{
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(Integer(1)),
                      },
                  .defaultValue = 2,
              },
              Port{
                  .name = "Positioning",
                  .tag = Ports::Positioning,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)DetectorPositionType::Relative,
                  .editorData =
                      PortEditorData{
                          .enumOptions = DetectorPositionEnumStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Hands",
                  .tag = Ports::Hands,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::emptyArray()),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases =
                          {"hand",
                           "joint",
                           "pose",
                           "finger",
                           "gesture",
                           "vision",
                           "tracking"},
                      .tags = {kEditorDataLibraryInfoTagHidden},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
}
} // namespace diamond::engine
