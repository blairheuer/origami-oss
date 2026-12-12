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

#include <optional>
#include <vector>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/detected_feature.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include "../evaluator/IPatchEvaluationContext.h"
#include "PatchState.h"

namespace diamond::engine::image_detection {
struct PositioningAdjustment {
  FloatVec2 offset = {0.0, 0.0};
  FloatVec2 scale = {1.0, 1.0};
};

enum class DetectorPositionType : uint8_t {
  Relative = 0,
  Absolute = 1,
  MIN = Relative,
  MAX = Absolute,
};

struct ImageDetectionPatchState : PatchState {
  RenderLayerType type;
  PatchIndexPath layerPath;
  FrameNumber lastDirtiedEngineFrame = 0;
};

std::vector<std::string> DetectorQualityEnumStrings(void);
std::vector<std::string> DetectorPositionEnumStrings(void);
std::vector<std::string> SaliencyDetectorTypeEnumStrings(void);

PositioningAdjustment positioningAdjustment(
    const IPatchEvaluationContext& ctx,
    const RenderLayer& layer,
    const FloatVec2& imageSize);

Value adjustPosition(
    const FloatVec2& p,
    const PositioningAdjustment& adjustment);

bool renderLayerNeedsImageDetection(
    const RenderLayer& layer,
    const IPatchEvaluationContext& ctx,
    const ImageDetectionPatchState* state,
    std::optional<DetectedFeature> feature);
} // namespace diamond::engine::image_detection
