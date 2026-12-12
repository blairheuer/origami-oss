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

#include "SaliencyDetectionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/image_detector_request_generated.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/value.h>
#include "image_detection_patches_utils.h"

namespace diamond::engine {
using namespace image_detection;

#pragma mark - SaliencyDetectionPatch

std::unique_ptr<PatchState> SaliencyDetectionPatch::initialState() const {
  return std::make_unique<ImageDetectionPatchState>();
}

void SaliencyDetectionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // This patch only runs on the primary evaluator.
  if (!ctx.isPrimaryEvaluator()) {
    return;
  }

  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopLayer = ctx.readLoop(Ports::Layer);
  const Loop& inputLoopType = ctx.readLoop(Ports::Type);

  // Note: This only uses the 0th loop index as it can output a loop of objects.
  const LoopIndex loopIndex = 0;

  image_detection::PositioningAdjustment adjustment;
  SaliencyFeature saliency;

  const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
  if (enabled) {
    const auto layerPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopLayer, loopIndex);

    auto feature = ctx.detectedFeatures(layerPath);
    if (feature.has_value()) {
      // NOTE: Currently a copy so that we can set locally
      saliency = feature->saliencyFeature;
    }

    auto* const state =
        static_cast<ImageDetectionPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    state->layerPath = layerPath;

    const auto& layer = ctx.getLayerMustCheckIfValid(layerPath);
    if (layer.isValid()) {
      const SaliencyDetectorType saliencyType =
          static_cast<SaliencyDetectorType>(
              static_cast<Integer>(valueAtLoopIndex(inputLoopType, loopIndex)));

      if (renderLayerNeedsImageDetection(layer, ctx, state, feature)) {
        ctx.setImageDetectorRequest({
            .detectorType = ImageDetectorType::SALIENCY,
            .layerPath = layerPath,
            .saliencyDetectorType = saliencyType,
        });
        state->type = layer.type;
        state->lastDirtiedEngineFrame = layer.lastDirtiedEngineFrame;
      }

      if (!saliency.relevantRegions.empty()) {
        adjustment = image_detection::positioningAdjustment(
            ctx, layer, saliency.imageSize);
      }
    } else {
      state->type = RenderLayerType::DEFAULT;
      state->lastDirtiedEngineFrame = 0;
    }
  }

  // Always have at least one loop item even when no regions detected.
  const size_t count =
      std::max((size_t)saliency.relevantRegions.size(), (size_t)1);

  Loop rPoint;
  rPoint.reserve(count);
  Loop rSize;
  rSize.reserve(count);

  if (saliency.relevantRegions.empty()) {
    // Fill for no regions found
    rPoint.emplace_back(FloatVec2Zero);
    rSize.emplace_back(FloatVec2Zero);
  } else {
    // Fill out information for regions
    for (const auto& regionInfo : saliency.relevantRegions) {
      rPoint.emplace_back(
          image_detection::adjustPosition(
              {regionInfo.region.x, regionInfo.region.y}, adjustment));
      rSize.emplace_back(
          FloatVec2{
              regionInfo.region.z * adjustment.scale.x,
              regionInfo.region.w * adjustment.scale.y});
    }
  }

  // Write out all the ports!
  ctx.writeLoop(
      Ports::RegionDetected, {Value(!saliency.relevantRegions.empty())});
  ctx.writeLoop(Ports::RegionPosition, std::move(rPoint));
  ctx.writeLoop(Ports::RegionSize, std::move(rSize));
  ctx.writeLoop(Ports::Error, {Value(!saliency.error.empty())});
  ctx.writeLoop(Ports::ErrorDesc, {Value(saliency.error)});

  // If enabled, keep running on the next frame.
  if (enabled) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch SaliencyDetectionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SALIENCY_DETECTION,
      .name = "Object Detection",
      .prototype = "builtin.saliencyDetection",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = SaliencyDetectionPatch::Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Layer",
                  .tag = SaliencyDetectionPatch::Ports::Layer,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Type",
                  .tag = SaliencyDetectionPatch::Ports::Type,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)SaliencyDetectorType::ObjectBased,
                  .editorData =
                      PortEditorData{
                          .enumOptions = image_detection::
                              SaliencyDetectorTypeEnumStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Region Detected",
                  .tag = Ports::RegionDetected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Position",
                  .tag = Ports::RegionPosition,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = (FloatVec2){},
              },
              Port{
                  .name = "Size",
                  .tag = Ports::RegionSize,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = (FloatVec2){},
              },
              Port{
                  .name = "Error",
                  .tag = Ports::Error,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Error Description",
                  .tag = Ports::ErrorDesc,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
}
} // namespace diamond::engine
