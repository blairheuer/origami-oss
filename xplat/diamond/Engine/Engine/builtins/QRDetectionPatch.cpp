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

#include "QRDetectionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/image_detector_request_generated.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/value.h>
#include "image_detection_patches_utils.h"

namespace diamond::engine {
using namespace image_detection;

#pragma mark - QRDetectionPatch

std::unique_ptr<PatchState> QRDetectionPatch::initialState() const {
  return std::make_unique<ImageDetectionPatchState>();
}

void QRDetectionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // This patch only runs on the primary evaluator.
  if (!ctx.isPrimaryEvaluator()) {
    return;
  }

  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopStreamLayer = ctx.readLoop(Ports::StreamLayer);
  const Loop& inputLoopQuality = ctx.readLoop(Ports::Quality);

  // Note: This only uses the 0th loop index as it can output a loop of objects.
  const LoopIndex loopIndex = 0;

  image_detection::PositioningAdjustment adjustment;
  std::vector<QRCodeFeature> codes;

  const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
  if (enabled) {
    const auto layerPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopStreamLayer, loopIndex);

    auto feature = ctx.detectedFeatures(layerPath);
    if (feature.has_value()) {
      // NOTE: Currently a copy so that we can set locally
      codes = feature->qrCodes;
    }

    auto* const state =
        static_cast<ImageDetectionPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    state->layerPath = layerPath;

    const auto& layer = ctx.getLayerMustCheckIfValid(layerPath);
    if (layer.isValid()) {
      const ImageDetectorQuality quality = static_cast<ImageDetectorQuality>(
          static_cast<Integer>(valueAtLoopIndex(inputLoopQuality, loopIndex)));
      if (renderLayerNeedsImageDetection(layer, ctx, state, feature)) {
        ctx.setImageDetectorRequest({
            .detectorType = ImageDetectorType::QRCODE,
            .layerPath = layerPath,
            .quality = quality,
        });
        state->type = layer.type;
        state->lastDirtiedEngineFrame = layer.lastDirtiedEngineFrame;
      }
      if (!codes.empty()) {
        adjustment = image_detection::positioningAdjustment(
            ctx, layer, codes.front().imageSize);
      }
    } else {
      state->type = RenderLayerType::DEFAULT;
      state->lastDirtiedEngineFrame = 0;
    }
  }

  // Always have at least one loop item even when no codes detected.
  const size_t count = std::max((size_t)codes.size(), (size_t)1);

  Loop qrDetected;
  qrDetected.reserve(count);
  Loop qrMessage;
  qrMessage.reserve(count);
  Loop qrTopLeft;
  qrTopLeft.reserve(count);
  Loop qrTopRight;
  qrTopRight.reserve(count);
  Loop qrBottomLeft;
  qrBottomLeft.reserve(count);
  Loop qrBottomRight;
  qrBottomRight.reserve(count);

  if (codes.empty()) {
    // Fill for no QR found
    qrDetected.emplace_back(false);
    qrMessage.emplace_back("");
    qrTopLeft.emplace_back(FloatVec2Zero);
    qrTopRight.emplace_back(FloatVec2Zero);
    qrBottomLeft.emplace_back(FloatVec2Zero);
    qrBottomRight.emplace_back(FloatVec2Zero);
  } else {
    // Output all the QR Code information
    for (const auto& code : codes) {
      qrDetected.emplace_back(true);
      qrMessage.emplace_back(code.message);
      qrTopLeft.emplace_back(
          image_detection::adjustPosition(code.topLeft, adjustment));
      qrTopRight.emplace_back(
          image_detection::adjustPosition(code.topRight, adjustment));
      qrBottomLeft.emplace_back(
          image_detection::adjustPosition(code.bottomLeft, adjustment));
      qrBottomRight.emplace_back(
          image_detection::adjustPosition(code.bottomRight, adjustment));
    }
  }

  // Write out all the ports!
  ctx.writeLoop(QRDetectionPatch::Ports::QRDetected, std::move(qrDetected));
  ctx.writeLoop(QRDetectionPatch::Ports::Message, std::move(qrMessage));
  ctx.writeLoop(QRDetectionPatch::Ports::TopLeft, std::move(qrTopLeft));
  ctx.writeLoop(QRDetectionPatch::Ports::TopRight, std::move(qrTopRight));
  ctx.writeLoop(QRDetectionPatch::Ports::BottomLeft, std::move(qrBottomLeft));
  ctx.writeLoop(QRDetectionPatch::Ports::BottomRight, std::move(qrBottomRight));

  // If enabled, keep running on the next frame.
  if (enabled) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch QRDetectionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::QR_DETECTION,
      .name = "QR Code Detection",
      .prototype = "builtin.qrDetection",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = QRDetectionPatch::Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Layer",
                  .tag = QRDetectionPatch::Ports::StreamLayer,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Quality",
                  .tag = QRDetectionPatch::Ports::Quality,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)ImageDetectorQuality::LOW,
                  .editorData =
                      PortEditorData{
                          .enumOptions =
                              image_detection::DetectorQualityEnumStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "QR Detected",
                  .tag = Ports::QRDetected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Message",
                  .tag = Ports::Message,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
              Port{
                  .name = "Top Left",
                  .tag = Ports::TopLeft,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Top Right",
                  .tag = Ports::TopRight,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Bottom Left",
                  .tag = Ports::BottomLeft,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Bottom Right",
                  .tag = Ports::BottomRight,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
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
