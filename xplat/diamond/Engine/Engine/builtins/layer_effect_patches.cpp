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

#include "layer_effect_patches.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/builtin_to_prototype.h>
#include <diamond/foundation/builtins_generated.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_effects.h>
#include <diamond/foundation/layer_effects_defaults.h>
#include <diamond/foundation/layer_ports.h>
#include "../util/layer_port_creation.h"
#include "layers.h"

namespace diamond::engine {
#pragma mark Utility

static Port createInputPort(
    const LayerEffectsDefaults::CoreImageFilterMetadata& metadata) {
  return {
      .name = metadata.portName,
      .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
      .typeInfo =
          {
              Type::FLOAT,
              SubtypeGeneric,
              TypeInfo::MinimumValue(metadata.minimumValue),
              TypeInfo::MaximumValue(metadata.maximumValue),
          },
      .defaultValue = metadata.defaultValue,
  };
}

static Port layerEffectsOutputPort() {
  return {
      .name = "Layer Effect",
      .tag = OutputPortTags::LAYER_EFFECTS,
      .typeInfo = {Type::LAYER_EFFECTS},
      .defaultValue = LayerEffects::empty(),
  };
}

static LayerEffects initializeLayerEffectsForEvaluation(
    const LayerEffectsDefaults::CoreImageFilterMetadata& metadata,
    const Float layerEffectCurrentValue) {
  return {
      .effects = {{
          .filterName = metadata.filterName,
          .filterInputKey = metadata.inputKey,
          .currentValue = std::clamp(
              layerEffectCurrentValue,
              metadata.minimumValue,
              metadata.maximumValue),
      }}};
}

static PatchEditorData createEditorDataWithAliases(
    std::vector<std::string> aliases,
    std::vector<std::string> tags = {}) {
  return PatchEditorData{
      .libraryInfo =
          {
              .aliases = std::move(aliases),
              .tags = std::move(tags),
              .category = kEditorDataLibraryInfoCategoryLayerEffects,
          },
  };
}

static std::vector<std::string> distanceFieldRenderModes() {
  return {
      "Fill",
      "Stroke",
      "Fill Stroke",
  };
}

static bool isNumericUnstructured(const Unstructured& value) {
  return value.type() == Unstructured::Type::FLOAT ||
      value.type() == Unstructured::Type::INTEGER;
}

static std::optional<Unstructured::Array> validatedNumericArray(
    const Value& value) {
  const auto uu = value.asUnstructuredRefOrCopy();
  const Unstructured& input = uu.unstructured;
  if (input.type() != Unstructured::Type::ARRAY) {
    return std::nullopt;
  }

  const Unstructured::Array& inputArray = input.asArray();
  for (const Unstructured& item : inputArray) {
    if (!isNumericUnstructured(item)) {
      return std::nullopt;
    }
  }

  return inputArray;
}

static Array<std::string> layerEffectReplaceables(void) {
  static Array<std::string> mathReplaceables = {
      builtinToPrototype(Builtin::BLUR_LAYER_EFFECT),
      builtinToPrototype(Builtin::BRIGHTNESS_LAYER_EFFECT),
      builtinToPrototype(Builtin::CONTRAST_LAYER_EFFECT),
      builtinToPrototype(Builtin::SATURATION_LAYER_EFFECT),
      builtinToPrototype(Builtin::HUE_ROTATE_LAYER_EFFECT),
      builtinToPrototype(Builtin::INVERT_LAYER_EFFECT),
      builtinToPrototype(Builtin::SEPIA_LAYER_EFFECT),
  };
  return mathReplaceables;
}

#pragma mark Blur Layer Effect

void BlurLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputHardEdges =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_HARD_EDGES);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForBlurEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    const Bool hardEdgesValue = valueAtLoopIndex(inputHardEdges, loopIndex);
    auto layerEffects =
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue);
    if (hardEdgesValue && !layerEffects.effects.empty()) {
      layerEffects.effects.back().additionalParameters = {
          {"inputHardEdges", Unstructured(true)},
      };
    }
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch BlurLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::BLUR_LAYER_EFFECT,
      .name = "Blur Effect",
      .prototype = "builtin.blurLayerEffect",
      .inputs =
          {
              createInputPort(LayerEffectsDefaults::metadataForBlurEffect()),
              {
                  .name = "Hard Edges",
                  .tag = InputPortTags::LAYER_EFFECT_HARD_EDGES,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData =
          createEditorDataWithAliases({"blur", "layer", "effect", "filter"}),
  };
}

#pragma mark Brightness Layer Effect

void BrightnessLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForBrightnessEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch BrightnessLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::BRIGHTNESS_LAYER_EFFECT,
      .name = "Brightness Effect",
      .prototype = "builtin.brightnessLayerEffect",
      .inputs =
          {
              createInputPort(
                  LayerEffectsDefaults::metadataForBrightnessEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"brightness", "layer", "effect", "filter"}),
  };
}

#pragma mark Contrast Layer Effect

void ContrastLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForContrastEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch ContrastLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CONTRAST_LAYER_EFFECT,
      .name = "Contrast Effect",
      .prototype = "builtin.contrastLayerEffect",
      .inputs =
          {
              createInputPort(
                  LayerEffectsDefaults::metadataForContrastEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"contrast", "layer", "effect", "filter"}),
  };
}

#pragma mark Saturation Layer Effect

void SaturationLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForSaturationEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch SaturationLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SATURATION_LAYER_EFFECT,
      .name = "Saturation Effect",
      .prototype = "builtin.saturationLayerEffect",
      .inputs =
          {
              createInputPort(
                  LayerEffectsDefaults::metadataForSaturationEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"saturation", "layer", "effect", "filter"}),
  };
}

#pragma mark Hue Rotate Layer Effect

void HueRotateLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForHueRotateEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // The Hue Rotate filter is in radians (±π ±3.14159...), but we display this
    // in degrees (±360.0) So we need to convert the degress back to radians
    // before passing it along to the renderer where the CIFilter is
    // initialized.
    const Float layerEffectCurrentValueInDegrees =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    const Float layerEffectCurrentValueInRadians =
        ((layerEffectCurrentValueInDegrees * M_PI) / 180.0);
    outputLoop.emplace_back(initializeLayerEffectsForEvaluation(
        metadata, layerEffectCurrentValueInRadians));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch HueRotateLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::HUE_ROTATE_LAYER_EFFECT,
      .name = "Hue-Rotate Effect",
      .prototype = "builtin.hueRotateLayerEffect",
      .inputs =
          {
              createInputPort(
                  LayerEffectsDefaults::metadataForHueRotateEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"hue", "rotate", "Hue adjust", "layer", "effect", "filter"}),
  };
}

#pragma mark Invert Layer Effect

void InvertLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const LayerEffects layerEffects = {
      .effects =
          {
              {
                  .filterName = "CIColorInvert",
                  .filterInputKey = "inputImage",
              },
          },
  };

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    outputLoop.emplace_back(layerEffects);
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch InvertLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::INVERT_LAYER_EFFECT,
      .name = "Invert Effect",
      .prototype = "builtin.invertLayerEffect",
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"invert", "color invert", "layer", "effect", "filter"}),
  };
}

#pragma mark Sepia Layer Effect

void SepiaLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForSepiaEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch SepiaLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SEPIA_LAYER_EFFECT,
      .name = "Sepia Effect",
      .prototype = "builtin.sepiaLayerEffect",
      .inputs =
          {
              createInputPort(LayerEffectsDefaults::metadataForSepiaEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData =
          createEditorDataWithAliases({"sepia", "layer", "effect", "filter"}),
  };
}

#pragma mark EDR Gain Layer Effect

void EDRGainLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForEDRGainEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch EDRGainLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::EDR_GAIN_LAYER_EFFECT,
      .name = "EDR Gain Effect",
      .prototype = "builtin.edrGainLayerEffect",
      .inputs =
          {
              createInputPort(LayerEffectsDefaults::metadataForEDRGainEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"edr", "gain", "hdr", "layer", "effect", "filter"}),
  };
}

#pragma mark Meteor Layer Effect

void MeteorLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForMeteorEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch MeteorLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::METEOR_LAYER_EFFECT,
      .name = "Meteor Effect",
      .prototype = "builtin.meteorLayerEffect",
      .inputs =
          {
              createInputPort(LayerEffectsDefaults::metadataForMeteorEffect()),
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData =
          createEditorDataWithAliases({"meteor", "layer", "effect", "filter"}),
  };
}

#pragma mark Multiply Color Layer Effect

void MultiplyColorLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopColor =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const GradientColor& color = valueAtLoopIndex(inputLoopColor, loopIndex);
    FloatVec4 rgba = color.getFirstColor();
    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondMultiplyColor",
            .additionalParameters = {{"inputColor", Unstructured(rgba)}},
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch MultiplyColorLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MULTIPLY_COLOR_LAYER_EFFECT,
      .name = "Multiply Color Effect",
      .prototype = "builtin.multiplyColorLayerEffect",
      .inputs =
          {
              {
                  .name = "Color",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({1.0, 1.0, 1.0, 1.0}),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"multiply", "color", "tint", "layer", "effect", "filter"}),
  };
}

#pragma mark Color Add Layer Effect

void ColorAddLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopColor =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const GradientColor& color = valueAtLoopIndex(inputLoopColor, loopIndex);
    FloatVec4 rgba = color.getFirstColor();
    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondColorAdd",
            .additionalParameters = {{"inputColor", Unstructured(rgba)}},
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch ColorAddLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COLOR_ADD_LAYER_EFFECT,
      .name = "Color Add Effect",
      .prototype = "builtin.colorAddLayerEffect",
      .inputs =
          {
              {
                  .name = "Color",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({0.0, 0.0, 0.0, 0.0}),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"color", "add", "layer", "effect", "filter"}),
  };
}

#pragma mark Color Subtract Layer Effect

void ColorSubtractLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopColor =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const GradientColor& color = valueAtLoopIndex(inputLoopColor, loopIndex);
    FloatVec4 rgba = color.getFirstColor();
    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondColorSubtract",
            .additionalParameters = {{"inputColor", Unstructured(rgba)}},
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch ColorSubtractLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COLOR_SUBTRACT_LAYER_EFFECT,
      .name = "Color Subtract Effect",
      .prototype = "builtin.colorSubtractLayerEffect",
      .inputs =
          {
              {
                  .name = "Color",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({0.0, 0.0, 0.0, 0.0}),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"color", "subtract", "layer", "effect", "filter"}),
  };
}

#pragma mark Alpha Threshold Layer Effect

void AlphaThresholdLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAmount =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopColor =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopAmount, loopIndex);
    const GradientColor& color = valueAtLoopIndex(inputLoopColor, loopIndex);
    FloatVec4 rgba = color.getFirstColor();

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondAlphaThreshold",
            .currentValue = amount,
            .additionalParameters =
                {
                    {"inputColor", Unstructured(rgba)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch AlphaThresholdLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ALPHA_THRESHOLD_LAYER_EFFECT,
      .name = "Alpha Threshold Effect",
      .prototype = "builtin.alphaThresholdLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 0.5,
              },
              {
                  .name = "Color",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({0.0, 0.0, 0.0, 1.0}),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"alpha", "threshold", "layer", "effect", "filter"}),
  };
}

#pragma mark Alpha Smooth Threshold Layer Effect

void AlphaSmoothThresholdLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopStart = ctx.readLoop(InputPortTags::LAYER_EFFECT_START);
  const Loop& inputLoopEnd = ctx.readLoop(InputPortTags::LAYER_EFFECT_END);
  const Loop& inputLoopAmount =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopColor =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float start = valueAtLoopIndex(inputLoopStart, loopIndex);
    const Float end = valueAtLoopIndex(inputLoopEnd, loopIndex);
    const Float amount = valueAtLoopIndex(inputLoopAmount, loopIndex);
    const GradientColor& color = valueAtLoopIndex(inputLoopColor, loopIndex);
    const FloatVec4 rgba = color.getFirstColor();

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondAlphaSmoothThreshold",
            .currentValue = amount,
            .additionalParameters =
                {
                    {"inputStart", Unstructured(start)},
                    {"inputEnd", Unstructured(end)},
                    {"inputColor", Unstructured(rgba)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch AlphaSmoothThresholdLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ALPHA_SMOOTH_THRESHOLD_LAYER_EFFECT,
      .name = "Alpha Smooth Threshold Effect",
      .prototype = "builtin.alphaSmoothThresholdLayerEffect",
      .inputs =
          {
              {
                  .name = "Start",
                  .tag = InputPortTags::LAYER_EFFECT_START,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 0.0,
              },
              {
                  .name = "End",
                  .tag = InputPortTags::LAYER_EFFECT_END,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 0.0,
              },
              {
                  .name = "Color",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({0.0, 0.0, 0.0, 1.0}),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"alpha", "smooth", "threshold", "layer", "effect", "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Luminance To Alpha Layer Effect

void LuminanceToAlphaLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const LayerEffects layerEffects = {
      .effects =
          {
              {
                  .filterName = "DiamondLuminanceToAlpha",
              },
          },
  };

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    outputLoop.emplace_back(layerEffects);
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch LuminanceToAlphaLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::LUMINANCE_TO_ALPHA_LAYER_EFFECT,
      .name = "Luminance to Alpha Effect",
      .prototype = "builtin.luminanceToAlphaLayerEffect",
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"luminance", "alpha", "luma", "layer", "effect", "filter"}),
  };
}

#pragma mark Chromatic Aberration Layer Effect

void ChromaticAberrationLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopRed =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_RED_OFFSET);
  const Loop& inputLoopGreen =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_GREEN_OFFSET);
  const Loop& inputLoopBlue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_BLUE_OFFSET);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const FloatVec2 redOffset = valueAtLoopIndex(inputLoopRed, loopIndex);
    const FloatVec2 greenOffset = valueAtLoopIndex(inputLoopGreen, loopIndex);
    const FloatVec2 blueOffset = valueAtLoopIndex(inputLoopBlue, loopIndex);

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondChromaticAberration",
            .additionalParameters =
                {
                    {"inputRedOffset", Unstructured(redOffset)},
                    {"inputGreenOffset", Unstructured(greenOffset)},
                    {"inputBlueOffset", Unstructured(blueOffset)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch ChromaticAberrationLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CHROMATIC_ABERRATION_LAYER_EFFECT,
      .name = "Chromatic Aberration Effect",
      .prototype = "builtin.chromaticAberrationLayerEffect",
      .inputs =
          {
              {
                  .name = "Red Offset",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_RED_OFFSET,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              {
                  .name = "Green Offset",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_GREEN_OFFSET,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              {
                  .name = "Blue Offset",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_BLUE_OFFSET,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"chromatic",
           "aberration",
           "rgb",
           "offset",
           "layer",
           "effect",
           "filter"}),
  };
}

#pragma mark Chromatic Aberration Map Layer Effect

void ChromaticAberrationMapLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAmount =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopOffset =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_OFFSET);
  const Loop& inputLoopMaskImage =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_MASK_IMAGE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopAmount, loopIndex);
    const FloatVec2 offset = valueAtLoopIndex(inputLoopOffset, loopIndex);
    const ID imageId = valueAtLoopIndex(inputLoopMaskImage, loopIndex);

    Unstructured::Map params = {
        {"inputOffset", Unstructured(offset)},
    };
    if (imageId != IDInvalid) {
      params["inputMaskImage"] =
          Unstructured(ResourceReference{Type::IMAGE, imageId});
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondChromaticAberrationMap",
            .currentValue = amount,
            .additionalParameters = std::move(params),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch ChromaticAberrationMapLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CHROMATIC_ABERRATION_MAP_LAYER_EFFECT,
      .name = "Chromatic Aberration Map Effect",
      .prototype = "builtin.chromaticAberrationMapLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Offset",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_OFFSET,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              {
                  .name = "Mask Image",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_MASK_IMAGE,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Unstructured(IDInvalid),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"chromatic",
           "aberration",
           "map",
           "rgb",
           "offset",
           "mask",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Displacement Map Layer Effect

void DisplacementMapLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAmount =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopOffset =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_OFFSET);
  const Loop& inputLoopMaskImage =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_MASK_IMAGE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopAmount, loopIndex);
    const FloatVec2 offset = valueAtLoopIndex(inputLoopOffset, loopIndex);
    const ID imageId = valueAtLoopIndex(inputLoopMaskImage, loopIndex);

    Unstructured::Map params = {
        {"inputOffset", Unstructured(offset)},
    };
    if (imageId != IDInvalid) {
      params["inputMaskImage"] =
          Unstructured(ResourceReference{Type::IMAGE, imageId});
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondDisplacementMap",
            .currentValue = amount,
            .additionalParameters = std::move(params),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch DisplacementMapLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DISPLACEMENT_MAP_LAYER_EFFECT,
      .name = "Displacement Map Effect",
      .prototype = "builtin.displacementMapLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(100.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Offset",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_OFFSET,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Anchor},
                  .defaultValue = FloatVec2{0.5, 0.5},
              },
              {
                  .name = "Mask Image",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_MASK_IMAGE,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Unstructured(IDInvalid),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"displacement", "map", "distort", "layer", "effect", "filter"}),
  };
}

#pragma mark Variable Blur Layer Effect

void VariableBlurLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopRadius =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopMaskImage =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_MASK_IMAGE);
  const Loop& inputLoopNormalizeEdges =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_NORMALIZE_EDGES);
  const Loop& inputLoopNormalizeEdgesTransparent =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_NORMALIZE_EDGES_TRANSPARENT);
  const Loop& inputLoopDither =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_DITHER);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float radius = valueAtLoopIndex(inputLoopRadius, loopIndex);
    const ID imageId = valueAtLoopIndex(inputLoopMaskImage, loopIndex);
    const Bool normalizeEdges =
        valueAtLoopIndex(inputLoopNormalizeEdges, loopIndex);
    const Bool normalizeEdgesTransparent =
        valueAtLoopIndex(inputLoopNormalizeEdgesTransparent, loopIndex);
    const Bool dither = valueAtLoopIndex(inputLoopDither, loopIndex);

    Unstructured::Map params;
    if (imageId != IDInvalid) {
      params["inputMaskImage"] =
          Unstructured(ResourceReference{Type::IMAGE, imageId});
    }
    if (normalizeEdges) {
      params["inputNormalizeEdges"] = Unstructured(true);
    }
    if (normalizeEdgesTransparent) {
      params["inputNormalizeEdgesTransparent"] = Unstructured(true);
    }
    if (dither) {
      params["inputDither"] = Unstructured(true);
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondVariableBlur",
            .currentValue = radius,
            .additionalParameters = std::move(params),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch VariableBlurLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::VARIABLE_BLUR_LAYER_EFFECT,
      .name = "Variable Blur Effect",
      .prototype = "builtin.variableBlurLayerEffect",
      .inputs =
          {
              {
                  .name = "Radius",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(100.0),
                      },
                  .defaultValue = 10.0,
              },
              {
                  .name = "Mask Image",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_MASK_IMAGE,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Unstructured(IDInvalid),
              },
              {
                  .name = "Normalize Edges",
                  .tag = InputPortTags::LAYER_EFFECT_NORMALIZE_EDGES,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              {
                  .name = "Normalize Transparent Edges",
                  .tag =
                      InputPortTags::LAYER_EFFECT_NORMALIZE_EDGES_TRANSPARENT,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              {
                  .name = "Dither",
                  .tag = InputPortTags::LAYER_EFFECT_DITHER,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"variable", "blur", "mask", "layer", "effect", "filter"}),
  };
}

#pragma mark Distance Field Layer Effect

void DistanceFieldLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopRenderMode =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_RENDER_MODE);
  const Loop& inputLoopInvertsShape =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INVERTS_SHAPE);
  const Loop& inputLoopForegroundColor =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_FOREGROUND_COLOR);
  const Loop& inputLoopOffset =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_OFFSET);
  const Loop& inputLoopSharpness =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_SHARPNESS);
  const Loop& inputLoopLineWidth =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_LINE_WIDTH);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Integer renderMode = valueAtLoopIndex(inputLoopRenderMode, loopIndex);
    const Bool invertsShape =
        valueAtLoopIndex(inputLoopInvertsShape, loopIndex);
    const GradientColor& foregroundColor =
        valueAtLoopIndex(inputLoopForegroundColor, loopIndex);
    const Float offset = valueAtLoopIndex(inputLoopOffset, loopIndex);
    const Float sharpness = valueAtLoopIndex(inputLoopSharpness, loopIndex);
    const Float lineWidth = valueAtLoopIndex(inputLoopLineWidth, loopIndex);

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondDistanceField",
            .additionalParameters =
                {
                    {"renderMode", Unstructured(renderMode)},
                    {"invertsShape", Unstructured(invertsShape)},
                    {"foregroundColor",
                     Unstructured(foregroundColor.getFirstColor())},
                    {"offset", Unstructured(offset)},
                    {"sharpness", Unstructured(sharpness)},
                    {"lineWidth", Unstructured(lineWidth)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch DistanceFieldLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DISTANCE_FIELD_LAYER_EFFECT,
      .name = "Distance Field Effect",
      .prototype = "builtin.distanceFieldLayerEffect",
      .inputs =
          {
              {
                  .name = "Render Mode",
                  .tag = InputPortTags::LAYER_EFFECT_RENDER_MODE,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = Integer(0),
                  .editorData =
                      PortEditorData{
                          .enumOptions = distanceFieldRenderModes(),
                      },
              },
              {
                  .name = "Inverts Shape",
                  .tag = InputPortTags::LAYER_EFFECT_INVERTS_SHAPE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              {
                  .name = "Foreground Color",
                  .tag = InputPortTags::LAYER_EFFECT_FOREGROUND_COLOR,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({1.0, 1.0, 1.0, 1.0}),
              },
              {
                  .name = "Offset",
                  .tag = InputPortTags::LAYER_EFFECT_OFFSET,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(-100.0),
                          TypeInfo::MaximumValue(100.0),
                      },
                  .defaultValue = 0.0,
              },
              {
                  .name = "Sharpness",
                  .tag = InputPortTags::LAYER_EFFECT_SHARPNESS,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(10.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Line Width",
                  .tag = InputPortTags::LAYER_EFFECT_LINE_WIDTH,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(100.0),
                      },
                  .defaultValue = 1.0,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"distance",
           "field",
           "text",
           "outline",
           "stroke",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark SRL Layer Effect

void SRLLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata = LayerEffectsDefaults::metadataForSRLEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch SRLLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SRL_LAYER_EFFECT,
      .name = "SRL Effect",
      .prototype = "builtin.srlLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 0.5,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"srl", "layer", "effect", "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Compress Luminance Layer Effect

void CompressLuminanceLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const auto& metadata =
      LayerEffectsDefaults::metadataForCompressLuminanceEffect();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float layerEffectCurrentValue =
        valueAtLoopIndex(inputLoopValue, loopIndex);
    outputLoop.emplace_back(
        initializeLayerEffectsForEvaluation(metadata, layerEffectCurrentValue));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch CompressLuminanceLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COMPRESS_LUMINANCE_LAYER_EFFECT,
      .name = "Compress Luminance Effect",
      .prototype = "builtin.compressLuminanceLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"compress",
           "luminance",
           "brightness",
           "highlights",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Vibrant Light Layer Effect

void VibrantLightLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopColor0 =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR_0);
  const Loop& inputLoopColor1 =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR_1);
  const Loop& inputLoopReversed =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_REVERSED);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const GradientColor& color0 = valueAtLoopIndex(inputLoopColor0, loopIndex);
    const GradientColor& color1 = valueAtLoopIndex(inputLoopColor1, loopIndex);
    const Bool reversed = valueAtLoopIndex(inputLoopReversed, loopIndex);
    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondVibrantLight",
            .additionalParameters =
                {
                    {"inputColor0", Unstructured(color0.getFirstColor())},
                    {"inputColor1", Unstructured(color1.getFirstColor())},
                    {"inputReversed", Unstructured(reversed)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch VibrantLightLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::VIBRANT_LIGHT_LAYER_EFFECT,
      .name = "Vibrant Light Effect",
      .prototype = "builtin.vibrantLightLayerEffect",
      .inputs =
          {
              {
                  .name = "Color 0",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR_0,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({1.0, 1.0, 1.0, 1.0}),
              },
              {
                  .name = "Color 1",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR_1,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({0.0, 0.75, 1.0, 1.0}),
              },
              {
                  .name = "Reversed",
                  .tag = InputPortTags::LAYER_EFFECT_REVERSED,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"vibrant",
           "light",
           "vibrancy",
           "color",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Vibrant Dark Layer Effect

void VibrantDarkLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopColor0 =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR_0);
  const Loop& inputLoopColor1 =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR_1);
  const Loop& inputLoopReversed =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_REVERSED);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const GradientColor& color0 = valueAtLoopIndex(inputLoopColor0, loopIndex);
    const GradientColor& color1 = valueAtLoopIndex(inputLoopColor1, loopIndex);
    const Bool reversed = valueAtLoopIndex(inputLoopReversed, loopIndex);
    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondVibrantDark",
            .additionalParameters =
                {
                    {"inputColor0", Unstructured(color0.getFirstColor())},
                    {"inputColor1", Unstructured(color1.getFirstColor())},
                    {"inputReversed", Unstructured(reversed)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch VibrantDarkLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::VIBRANT_DARK_LAYER_EFFECT,
      .name = "Vibrant Dark Effect",
      .prototype = "builtin.vibrantDarkLayerEffect",
      .inputs =
          {
              {
                  .name = "Color 0",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR_0,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({1.0, 1.0, 1.0, 1.0}),
              },
              {
                  .name = "Color 1",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR_1,
                  .typeInfo = {Type::COLOR, SubtypeColor::SolidOnly},
                  .defaultValue = GradientColor({0.0, 0.0, 0.0, 1.0}),
              },
              {
                  .name = "Reversed",
                  .tag = InputPortTags::LAYER_EFFECT_REVERSED,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"vibrant", "dark", "vibrancy", "color", "layer", "effect", "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Vibrant Luminance Curve Ignore Alpha Layer Effect

void VibrantLuminanceCurveIgnoreAlphaLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUES);
  const Loop& inputLoopValuesTransparent =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUES_TRANSPARENT);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    Unstructured::Map additionalParameters;

    if (auto values = validatedNumericArray(
            valueAtLoopIndex(inputLoopValues, loopIndex))) {
      additionalParameters["inputValues"] = Unstructured(std::move(*values));
    }

    if (auto valuesTransparent = validatedNumericArray(
            valueAtLoopIndex(inputLoopValuesTransparent, loopIndex))) {
      additionalParameters["inputValuesTransparent"] =
          Unstructured(std::move(*valuesTransparent));
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondVibrantLuminanceCurveIgnoreAlpha",
            .additionalParameters = std::move(additionalParameters),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch VibrantLuminanceCurveIgnoreAlphaLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::VIBRANT_LUMINANCE_CURVE_IGNORE_ALPHA_LAYER_EFFECT,
      .name = "Vibrant Luminance Curve Ignore Alpha Effect",
      .prototype = "builtin.vibrantLuminanceCurveIgnoreAlphaLayerEffect",
      .inputs =
          {
              {
                  .name = "Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              {
                  .name = "Values Transparent",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUES_TRANSPARENT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"vibrant",
           "luminance",
           "curve",
           "ignore",
           "alpha",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Limit Average Pixel Luminance Layer Effect

void LimitAveragePixelLuminanceLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopScale =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_SCALE);
  const Loop& inputLoopValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUES);
  const Loop& inputLoopUseP3Space =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_USE_P3_SPACE);
  const Loop& inputLoopDisplayInvertAware =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_DISPLAY_INVERT_AWARE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopValue, loopIndex);
    const Float scale = valueAtLoopIndex(inputLoopScale, loopIndex);
    const Bool useP3Space = valueAtLoopIndex(inputLoopUseP3Space, loopIndex);
    const Bool displayInvertAware =
        valueAtLoopIndex(inputLoopDisplayInvertAware, loopIndex);

    Unstructured::Map additionalParameters = {
        {"inputScale", Unstructured(scale)},
        {"inputUseP3Space", Unstructured(useP3Space)},
        {"inputDisplayInvertAware", Unstructured(displayInvertAware)},
    };

    if (auto values = validatedNumericArray(
            valueAtLoopIndex(inputLoopValues, loopIndex))) {
      additionalParameters["inputValues"] = Unstructured(std::move(*values));
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondLimitAveragePixelLuminance",
            .currentValue = amount,
            .additionalParameters = std::move(additionalParameters),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch LimitAveragePixelLuminanceLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::LIMIT_AVERAGE_PIXEL_LUMINANCE_LAYER_EFFECT,
      .name = "Limit Average Pixel Luminance Effect",
      .prototype = "builtin.limitAveragePixelLuminanceLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Scale",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_SCALE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(10.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              {
                  .name = "Use P3 Space",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_USE_P3_SPACE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              {
                  .name = "Display Invert Aware",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_DISPLAY_INVERT_AWARE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"limit",
           "average",
           "pixel",
           "luminance",
           "brightness",
           "hdr",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark SDR Normalize Layer Effect

void SDRNormalizeLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopClampPreserveHue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_CLAMP_PRESERVE_HUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float clamp = valueAtLoopIndex(inputLoopValue, loopIndex);
    const Bool clampPreserveHue =
        valueAtLoopIndex(inputLoopClampPreserveHue, loopIndex);

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondSDRNormalize",
            .currentValue = clamp,
            .additionalParameters =
                {
                    {"inputClampPreserveHue", Unstructured(clampPreserveHue)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch SDRNormalizeLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SDR_NORMALIZE_LAYER_EFFECT,
      .name = "SDR Normalize Effect",
      .prototype = "builtin.sdrNormalizeLayerEffect",
      .inputs =
          {
              {
                  .name = "Clamp",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(2.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Clamp Preserve Hue",
                  .tag = InputPortTags::LAYER_EFFECT_CLAMP_PRESERVE_HUE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"sdr",
           "normalize",
           "clamp",
           "hue",
           "hdr",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark EDR Gain Multiply Layer Effect

void EDRGainMultiplyLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopScale =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_SCALE);
  const Loop& inputLoopAllowsGroup =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_ALLOWS_GROUP);
  const Loop& inputLoopAdaptive =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_ADAPTIVE);
  const Loop& inputLoopStart = ctx.readLoop(InputPortTags::LAYER_EFFECT_START);
  const Loop& inputLoopEnd = ctx.readLoop(InputPortTags::LAYER_EFFECT_END);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopValue, loopIndex);
    const Float scale = valueAtLoopIndex(inputLoopScale, loopIndex);
    const Bool allowsGroup = valueAtLoopIndex(inputLoopAllowsGroup, loopIndex);
    const Bool adaptive = valueAtLoopIndex(inputLoopAdaptive, loopIndex);
    const Float start = valueAtLoopIndex(inputLoopStart, loopIndex);
    const Float end = valueAtLoopIndex(inputLoopEnd, loopIndex);

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondEDRGainMultiply",
            .currentValue = amount,
            .additionalParameters =
                {
                    {"inputScale", Unstructured(scale)},
                    {"inputAllowsGroup", Unstructured(allowsGroup)},
                    {"inputAdaptive", Unstructured(adaptive)},
                    {"inputStart", Unstructured(start)},
                    {"inputEnd", Unstructured(end)},
                },
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch EDRGainMultiplyLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::EDR_GAIN_MULTIPLY_LAYER_EFFECT,
      .name = "EDR Gain Multiply Effect",
      .prototype = "builtin.edrGainMultiplyLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Scale",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_SCALE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(10.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Allows Group",
                  .tag = InputPortTags::LAYER_EFFECT_ALLOWS_GROUP,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              {
                  .name = "Adaptive",
                  .tag = InputPortTags::LAYER_EFFECT_ADAPTIVE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              {
                  .name = "Start",
                  .tag = InputPortTags::LAYER_EFFECT_START,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 0.0,
              },
              {
                  .name = "End",
                  .tag = InputPortTags::LAYER_EFFECT_END,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"edr",
           "gain",
           "multiply",
           "hdr",
           "brightness",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Luminance Map Layer Effect

void LuminanceMapLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAmount =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopColorMap =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR_MAP);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopAmount, loopIndex);
    const ID imageId = valueAtLoopIndex(inputLoopColorMap, loopIndex);

    Unstructured::Map params;
    if (imageId != IDInvalid) {
      params["inputColorMap"] =
          Unstructured(ResourceReference{Type::IMAGE, imageId});
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondLuminanceMap",
            .currentValue = amount,
            .additionalParameters = std::move(params),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch LuminanceMapLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::LUMINANCE_MAP_LAYER_EFFECT,
      .name = "Luminance Map Effect",
      .prototype = "builtin.luminanceMapLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Color Map",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR_MAP,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Unstructured(IDInvalid),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"luminance",
           "map",
           "lookup",
           "color",
           "image",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Luminance Curve Map Layer Effect

void LuminanceCurveMapLayerEffectPatch::evaluate(
    IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAmount =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUE);
  const Loop& inputLoopValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUES);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float amount = valueAtLoopIndex(inputLoopAmount, loopIndex);

    Unstructured::Map additionalParameters;
    if (auto values = validatedNumericArray(
            valueAtLoopIndex(inputLoopValues, loopIndex))) {
      additionalParameters["inputValues"] = Unstructured(std::move(*values));
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondLuminanceCurveMap",
            .currentValue = amount,
            .additionalParameters = std::move(additionalParameters),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch LuminanceCurveMapLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::LUMINANCE_CURVE_MAP_LAYER_EFFECT,
      .name = "Luminance Curve Map Effect",
      .prototype = "builtin.luminanceCurveMapLayerEffect",
      .inputs =
          {
              {
                  .name = "Amount",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::Percent,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(1.0),
                      },
                  .defaultValue = 1.0,
              },
              {
                  .name = "Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"luminance",
           "curve",
           "map",
           "lookup",
           "values",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark LUT Layer Effect

void LUTLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_VALUES);
  const Loop& inputLoopColorMap =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_COLOR_MAP);
  const Loop& inputLoopScale =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_SCALE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const ID imageId = valueAtLoopIndex(inputLoopColorMap, loopIndex);
    const Float scale = valueAtLoopIndex(inputLoopScale, loopIndex);

    Unstructured::Map additionalParameters = {
        {"inputScale", Unstructured(scale)},
    };
    if (auto values = validatedNumericArray(
            valueAtLoopIndex(inputLoopValues, loopIndex))) {
      additionalParameters["inputValues"] = Unstructured(std::move(*values));
    }
    if (imageId != IDInvalid) {
      additionalParameters["inputColorMap"] =
          Unstructured(ResourceReference{Type::IMAGE, imageId});
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondLUT",
            .additionalParameters = std::move(additionalParameters),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch LUTLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::LUT_LAYER_EFFECT,
      .name = "LUT Effect",
      .prototype = "builtin.lutLayerEffect",
      .inputs =
          {
              {
                  .name = "Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              {
                  .name = "Color Map",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_COLOR_MAP,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Unstructured(IDInvalid),
              },
              {
                  .name = "Scale",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_SCALE,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(10.0),
                      },
                  .defaultValue = 1.0,
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"lut",
           "lookup",
           "table",
           "color",
           "map",
           "values",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Curves Layer Effect

void CurvesLayerEffectPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopRedValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_RED_VALUES);
  const Loop& inputLoopGreenValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_GREEN_VALUES);
  const Loop& inputLoopBlueValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_BLUE_VALUES);
  const Loop& inputLoopAlphaValues =
      ctx.readLoop(InputPortTags::LAYER_EFFECT_INPUT_ALPHA_VALUES);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    Unstructured::Map additionalParameters;

    if (auto redValues = validatedNumericArray(
            valueAtLoopIndex(inputLoopRedValues, loopIndex))) {
      additionalParameters["inputRedValues"] =
          Unstructured(std::move(*redValues));
    }
    if (auto greenValues = validatedNumericArray(
            valueAtLoopIndex(inputLoopGreenValues, loopIndex))) {
      additionalParameters["inputGreenValues"] =
          Unstructured(std::move(*greenValues));
    }
    if (auto blueValues = validatedNumericArray(
            valueAtLoopIndex(inputLoopBlueValues, loopIndex))) {
      additionalParameters["inputBlueValues"] =
          Unstructured(std::move(*blueValues));
    }
    if (auto alphaValues = validatedNumericArray(
            valueAtLoopIndex(inputLoopAlphaValues, loopIndex))) {
      additionalParameters["inputAlphaValues"] =
          Unstructured(std::move(*alphaValues));
    }

    LayerEffects layerEffects = {
        .effects = {{
            .filterName = "DiamondCurves",
            .additionalParameters = std::move(additionalParameters),
        }}};
    outputLoop.emplace_back(std::move(layerEffects));
  }

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
}

Patch CurvesLayerEffectPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CURVES_LAYER_EFFECT,
      .name = "Curves Effect",
      .prototype = "builtin.curvesLayerEffect",
      .inputs =
          {
              {
                  .name = "Red Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_RED_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              {
                  .name = "Green Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_GREEN_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              {
                  .name = "Blue Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_BLUE_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              {
                  .name = "Alpha Values",
                  .tag = InputPortTags::LAYER_EFFECT_INPUT_ALPHA_VALUES,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
          },
      .outputs = {layerEffectsOutputPort()},
      .replaceableBuiltins = layerEffectReplaceables(),
      .editorData = createEditorDataWithAliases(
          {"curves",
           "curve",
           "rgb",
           "alpha",
           "color",
           "layer",
           "effect",
           "filter"},
          {kEditorDataLibraryInfoTagHidden}),
  };
}

#pragma mark Layer Effect Combiner Patch

void LayerEffectCombinerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const size_t inputCount = ctx.inputCount();

  // Build a LayerEffects for each loop by going through each input port and
  // merging the value at that loop index to the corresponding LayerEffects.
  std::vector<LayerEffects> layerEffects;
  layerEffects.resize(inputLoopCount);

  for (size_t idx = 0; idx < inputCount; ++idx) {
    const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      layerEffects.at(loopIndex).mergeLayerEffects(
          valueAtLoopIndex(inputLoop, loopIndex));
    }
  }

  // Transform all the PathBuilders into the final Path in the output loop.
  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  std::transform(
      layerEffects.begin(),
      layerEffects.end(),
      std::back_inserter(outputLoop),
      [](LayerEffects& layerEffects) -> Value { return Value(layerEffects); });

  ctx.writeLoop(OutputPortTags::LAYER_EFFECTS, std::move(outputLoop));
};

Patch LayerEffectCombinerPatch::prototypePatch() const {
  Port layerEffectInputPort = {
      .typeInfo = {Type::LAYER_EFFECTS},
      .defaultValue = LayerEffects::empty(),
  };

  return Patch{
      .builtin = Builtin::LAYER_EFFECT_COMBINER,
      .name = "Layer Effect Combiner",
      .inputs =
          {
              layerEffectInputPort,
              layerEffectInputPort,
              layerEffectInputPort,
              layerEffectInputPort,
              layerEffectInputPort,
          },
      .outputs =
          {
              Port{
                  .name = "Layer Effects",
                  .tag = OutputPortTags::LAYER_EFFECTS,
                  .typeInfo = {Type::LAYER_EFFECTS},
                  .defaultValue = LayerEffects::empty(),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases =
                          {"layer",
                           "effect",
                           "filter",
                           "combiner",
                           "layer combiner",
                           "effect stack"},
                      .category = kEditorDataLibraryInfoCategoryOther,
                  },
              .variableInputCount = {2, kVariablePortCountMaxDefault},
          },
  };
};

} // namespace diamond::engine
