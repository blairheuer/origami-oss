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

#include "prototype.h"

namespace diamond::engine {
enum InputPortTags : PortTag {
  LAYER_EFFECT_SELECTION = 1102,
  LAYER_EFFECT_INPUT_VALUE = 1103,
  LAYER_EFFECTS_INPUT = 1104,
  LAYER_EFFECT_HARD_EDGES = 1105,
  LAYER_EFFECT_INPUT_COLOR = 1106,
  LAYER_EFFECT_INPUT_RED_OFFSET = 1107,
  LAYER_EFFECT_INPUT_GREEN_OFFSET = 1108,
  LAYER_EFFECT_INPUT_BLUE_OFFSET = 1109,
  LAYER_EFFECT_INPUT_MASK_IMAGE = 1110,
  LAYER_EFFECT_INPUT_OFFSET = 1111,
  LAYER_EFFECT_NORMALIZE_EDGES = 1112,
  LAYER_EFFECT_NORMALIZE_EDGES_TRANSPARENT = 1113,
  LAYER_EFFECT_DITHER = 1114,
  LAYER_EFFECT_RENDER_MODE = 1115,
  LAYER_EFFECT_INVERTS_SHAPE = 1116,
  LAYER_EFFECT_FOREGROUND_COLOR = 1117,
  LAYER_EFFECT_OFFSET = 1118,
  LAYER_EFFECT_SHARPNESS = 1119,
  LAYER_EFFECT_LINE_WIDTH = 1120,
  LAYER_EFFECT_INPUT_COLOR_0 = 1121,
  LAYER_EFFECT_INPUT_COLOR_1 = 1122,
  LAYER_EFFECT_REVERSED = 1123,
  LAYER_EFFECT_INPUT_VALUES = 1124,
  LAYER_EFFECT_INPUT_VALUES_TRANSPARENT = 1125,
  LAYER_EFFECT_INPUT_SCALE = 1126,
  LAYER_EFFECT_INPUT_USE_P3_SPACE = 1127,
  LAYER_EFFECT_INPUT_DISPLAY_INVERT_AWARE = 1128,
  LAYER_EFFECT_CLAMP_PRESERVE_HUE = 1129,
  LAYER_EFFECT_ALLOWS_GROUP = 1130,
  LAYER_EFFECT_ADAPTIVE = 1131,
  LAYER_EFFECT_START = 1132,
  LAYER_EFFECT_END = 1133,
  LAYER_EFFECT_INPUT_COLOR_MAP = 1134,
  LAYER_EFFECT_INPUT_RED_VALUES = 1135,
  LAYER_EFFECT_INPUT_GREEN_VALUES = 1136,
  LAYER_EFFECT_INPUT_BLUE_VALUES = 1137,
  LAYER_EFFECT_INPUT_ALPHA_VALUES = 1138,
};

enum OutputPortTags : PortTag {
  LAYER_EFFECTS = 1200,
};

#pragma mark Blur Layer Effect

class BlurLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Brightness Layer Effect

class BrightnessLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Contrast Layer Effect

class ContrastLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Saturation Layer Effect

class SaturationLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Hue-Rotate Layer Effect

class HueRotateLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Invert Layer Effect

class InvertLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Sepia Layer Effect

class SepiaLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark EDR Gain Layer Effect

class EDRGainLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Meteor Layer Effect

class MeteorLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Multiply Color Layer Effect

class MultiplyColorLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Color Add Layer Effect

class ColorAddLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Color Subtract Layer Effect

class ColorSubtractLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Alpha Threshold Layer Effect

class AlphaThresholdLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Alpha Smooth Threshold Layer Effect

class AlphaSmoothThresholdLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Luminance To Alpha Layer Effect

class LuminanceToAlphaLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Chromatic Aberration Layer Effect

class ChromaticAberrationLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Chromatic Aberration Map Layer Effect

class ChromaticAberrationMapLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Displacement Map Layer Effect

class DisplacementMapLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Variable Blur Layer Effect

class VariableBlurLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Distance Field Layer Effect

class DistanceFieldLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark SRL Layer Effect

class SRLLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Compress Luminance Layer Effect

class CompressLuminanceLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Vibrant Light Layer Effect

class VibrantLightLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Vibrant Dark Layer Effect

class VibrantDarkLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Vibrant Luminance Curve Ignore Alpha Layer Effect

class VibrantLuminanceCurveIgnoreAlphaLayerEffectPatch final
    : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Limit Average Pixel Luminance Layer Effect

class LimitAveragePixelLuminanceLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark SDR Normalize Layer Effect

class SDRNormalizeLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark EDR Gain Multiply Layer Effect

class EDRGainMultiplyLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Luminance Map Layer Effect

class LuminanceMapLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Luminance Curve Map Layer Effect

class LuminanceCurveMapLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark LUT Layer Effect

class LUTLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Curves Layer Effect

class CurvesLayerEffectPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark Layer Effect Combiner

class LayerEffectCombinerPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
