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

#include "image_detection_patches_utils.h"

#include <EngineConfig/EvalDeviceInfo.h>
#include <EngineConfig/IPatchEvaluationContextEngineConfig.h>
#include <diamond/foundation/render_layer.h>

namespace diamond::engine::image_detection {
std::vector<std::string> DetectorQualityEnumStrings(void) {
  return {
      "Low",
      "High",
  };
}

std::vector<std::string> DetectorPositionEnumStrings(void) {
  return {
      "Relative",
      "Absolute",
  };
}

std::vector<std::string> SaliencyDetectorTypeEnumStrings(void) {
  return {
      "Object Based",
      "Attention Based",
  };
}

PositioningAdjustment positioningAdjustment(
    const IPatchEvaluationContext& ctx,
    const RenderLayer& layer,
    const FloatVec2& imageSize) {
  FloatVec2 offset = {0.0, 0.0};
  FloatVec2 scale = {1.0, 1.0};

  bool hasParentSize = false;
  FloatVec2 parentSize;
  if (!layer.parentLayerPath.empty()) {
    const auto& parentLayer =
        ctx.getLayerMustCheckIfValid(layer.parentLayerPath);
    if (parentLayer.isValid()) {
      parentSize = parentLayer.size;
      hasParentSize = true;
    }
  }
  if (!hasParentSize) {
    if (const auto& deviceInfo = ctx.config()->deviceInfo()) {
      parentSize = deviceInfo->screenSize();
    }
  }

  const ContentMode contentMode = layer.contentMode;
  FloatVec2 layerSize = layer.size;
  const FloatVec3& layerScale = layer.scale;
  const FloatVec2& layerAnchor = layer.relativeTo;

  // TODO: Needs to properly adjust for layer scale, factoring in pivot.
  [[maybe_unused]] FloatVec3 layerPivot = layer.pivot;

  // TODO: Needs to properly adjust for layer rotation?

  // Support auto-sized streams
  if (layerSize.x == 0 && layerSize.y == 0) {
    if (const auto& deviceInfo = ctx.config()->deviceInfo()) {
      const Float screenScale = deviceInfo->screenScale();
      layerSize = {imageSize.x / screenScale, imageSize.y / screenScale};
    } else {
      layerSize = imageSize;
    }
  } else if (layerSize.x == 0) {
    layerSize.x = imageSize.x / imageSize.y * layerSize.y;
  } else if (layerSize.y == 0) {
    layerSize.y = imageSize.y / imageSize.x * layerSize.x;
  }

  // Streams are all aspect fill, so determine offset based on how it would
  // fill.
  FloatVec2 streamSize = {};
  FloatVec2 streamOrigin = {};
  if (contentMode == ContentMode::RESIZE) { // Stretch
    streamSize = layerSize;
    streamOrigin = {0, 0};
  } else if (
      contentMode == ContentMode::RESIZE_ASPECT // Fit
      || contentMode == ContentMode::RESIZE_ASPECT_FILL) { // Fill
    bool isFitMode = contentMode == ContentMode::RESIZE_ASPECT;
    bool isFillMode = !isFitMode;
    bool layerHasWiderAspectThanStream =
        imageSize.x / imageSize.y > layerSize.x / layerSize.y;
    bool layerHasTallerAspectThanStream = !layerHasWiderAspectThanStream;

    if ((layerHasWiderAspectThanStream && isFillMode) ||
        (layerHasTallerAspectThanStream && isFitMode)) {
      const Float height = layerSize.y * layerScale.y;
      streamSize = {
          .x = (height / imageSize.height()) * imageSize.width(), // scale width
          .y = height, // fill height
      };
    } else {
      const Float width = layerSize.x * layerScale.x;
      streamSize = {
          .x = width, // fill width
          .y = (width / imageSize.width()) * imageSize.height(), // scale height
      };
    }
    streamOrigin = {
        .x = (layerSize.x - streamSize.x) / 2,
        .y = (layerSize.y - streamSize.y) / 2,
    };
  }

  // Compute how we need to scale points and offset within the parent.
  scale = {
      .x = streamSize.x / imageSize.x,
      .y = streamSize.y / imageSize.y,
  };
  offset = (FloatVec2){
      .x = layer.position.x +
          (streamOrigin.x + ((parentSize.x - layerSize.x) * layerAnchor.x)),
      .y = layer.position.y +
          (streamOrigin.y + ((parentSize.y - layerSize.y) * layerAnchor.y)),
  };

  return {
      .offset = offset,
      .scale = scale,
  };
}

Value adjustPosition(
    const FloatVec2& p,
    const PositioningAdjustment& adjustment) {
  return Value((FloatVec2){
      .x = p.x * adjustment.scale.x + adjustment.offset.x,
      .y = p.y * adjustment.scale.y + adjustment.offset.y,
  });
}

bool renderLayerNeedsImageDetection(
    const RenderLayer& layer,
    const IPatchEvaluationContext& ctx,
    const ImageDetectionPatchState* state,
    std::optional<DetectedFeature> feature) {
  // feature would be empty when the image hasn't been loaded by the renderer so
  // we need to keep requesting an image detection. Same if any of the inputs on
  // the patch is dirty.
  if (feature == std::nullopt || ctx.anyInputDirty()) {
    return true;
  }

  // Only skip evaluation for image layers where none of the props have changed.
  // For everything else (videos) run the image detector.
  return !(
      layer.type == RenderLayerType::DEFAULT && layer.type == state->type &&
      layer.layerPath == state->layerPath &&
      layer.lastDirtiedEngineFrame == state->lastDirtiedEngineFrame);
}
} // namespace diamond::engine::image_detection
