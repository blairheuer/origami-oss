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

#include <array>
#include <string>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/color_utils.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include "color_patches.h"

namespace diamond::engine {
static const GradientColor kColorBlack = GradientColor({0.0, 0.0, 0.0, 1.0});
static const GradientColor kColorCyan = GradientColor({0.0, 1.0, 1.0, 1.0});
static const GradientColor kColorWhite = GradientColor({1.0, 1.0, 1.0, 1.0});
static const TypeInfo kColorTypeInfo = {Type::COLOR};
static const TypeInfo kFloat01Type = {Type::FLOAT, SubtypeFloat::Percent};

void ColorFromRGB::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopR = ctx.readLoop(Ports::R);
  const Loop& inputLoopG = ctx.readLoop(Ports::G);
  const Loop& inputLoopB = ctx.readLoop(Ports::B);
  const Loop& inputLoopA = ctx.readLoop(Ports::A);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    outputLoop.emplace_back(GradientColor(
        FloatVec4{
            engine::clamp(
                static_cast<Float>(valueAtLoopIndex(inputLoopR, loopIndex)),
                0.,
                1.),
            engine::clamp(
                static_cast<Float>(valueAtLoopIndex(inputLoopG, loopIndex)),
                0.,
                1.),
            engine::clamp(
                static_cast<Float>(valueAtLoopIndex(inputLoopB, loopIndex)),
                0.,
                1.),
            engine::clamp(
                static_cast<Float>(valueAtLoopIndex(inputLoopA, loopIndex)),
                0.,
                1.),
        }));
  }

  ctx.writeLoop(Ports::COLOR, std::move(outputLoop));
}

Patch ColorFromRGB::prototypePatch() const {
  return Patch{
      .builtin = Builtin::RGB_COLOR,
      .name = "RGB Color",
      .prototype = "builtin.color.rgb",
      .inputs =
          {
              Port{
                  .name = "Red",
                  .tag = Ports::R,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Green",
                  .tag = Ports::G,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Blue",
                  .tag = Ports::B,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Alpha",
                  .tag = Ports::A,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Color",
                  .tag = Ports::COLOR,
                  .typeInfo = kColorTypeInfo,
                  .defaultValue = kColorBlack,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
          },
  };
}

void ColorToRGB::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::COLOR);

  Loop outputLoopR;
  Loop outputLoopG;
  Loop outputLoopB;
  Loop outputLoopA;
  outputLoopR.reserve(inputLoopCount);
  outputLoopG.reserve(inputLoopCount);
  outputLoopB.reserve(inputLoopCount);
  outputLoopA.reserve(inputLoopCount);

  for (const GradientColor gradientColor : inputLoop) {
    const FloatVec4 color = gradientColor.getFirstColor();
    outputLoopR.emplace_back(color.x);
    outputLoopG.emplace_back(color.y);
    outputLoopB.emplace_back(color.z);
    outputLoopA.emplace_back(color.w);
  }

  ctx.writeLoop(Ports::R, std::move(outputLoopR));
  ctx.writeLoop(Ports::G, std::move(outputLoopG));
  ctx.writeLoop(Ports::B, std::move(outputLoopB));
  ctx.writeLoop(Ports::A, std::move(outputLoopA));
}

Patch ColorToRGB::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COLOR_TO_RGB,
      .name = "Color to RGB",
      .prototype = "builtin.color.toRgb",
      .inputs =
          {
              Port{
                  .name = "Color",
                  .tag = Ports::COLOR,
                  .typeInfo = kColorTypeInfo,
                  .defaultValue = kColorBlack,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Red",
                  .tag = Ports::R,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Green",
                  .tag = Ports::G,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Blue",
                  .tag = Ports::B,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Alpha",
                  .tag = Ports::A,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 1.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
          },
  };
}

void ColorFromHSL::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopH = ctx.readLoop(Ports::H);
  const Loop& inputLoopS = ctx.readLoop(Ports::S);
  const Loop& inputLoopL = ctx.readLoop(Ports::L);
  const Loop& inputLoopA = ctx.readLoop(Ports::A);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const rgba color = HSLATORGBA(
        {valueAtLoopIndex(inputLoopH, loopIndex),
         valueAtLoopIndex(inputLoopS, loopIndex),
         valueAtLoopIndex(inputLoopL, loopIndex),
         valueAtLoopIndex(inputLoopA, loopIndex)});

    outputLoop.emplace_back(GradientColor(color));
  }

  ctx.writeLoop(Ports::COLOR, std::move(outputLoop));
}

Patch ColorFromHSL::prototypePatch() const {
  return Patch{
      .builtin = Builtin::HSL_COLOR,
      .name = "HSL Color",
      .prototype = "builtin.color.hsl",
      .inputs =
          {
              Port{
                  .name = "Hue",
                  .tag = Ports::H,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.5,
              },
              Port{
                  .name = "Saturation",
                  .tag = Ports::S,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 1.0,
              },
              Port{
                  .name = "Lightness",
                  .tag = Ports::L,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.5,
              },
              Port{
                  .name = "Alpha",
                  .tag = Ports::A,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::COLOR,
                  .typeInfo = kColorTypeInfo,
                  .defaultValue = kColorCyan,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
          },
  };
}

void ColorToHSL::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::COLOR);

  Loop outputLoopH;
  Loop outputLoopS;
  Loop outputLoopL;
  Loop outputLoopA;
  outputLoopH.reserve(inputLoopCount);
  outputLoopS.reserve(inputLoopCount);
  outputLoopL.reserve(inputLoopCount);
  outputLoopA.reserve(inputLoopCount);

  for (const GradientColor gradientColor : inputLoop) {
    const FloatVec4 color = gradientColor.getFirstColor();
    const hsla hslVec = RGBATOHSLA({color.x, color.y, color.z, color.w});
    outputLoopH.emplace_back(hslVec.h);
    outputLoopS.emplace_back(hslVec.s);
    outputLoopL.emplace_back(hslVec.l);
    outputLoopA.emplace_back(hslVec.a);
  }

  ctx.writeLoop(Ports::H, std::move(outputLoopH));
  ctx.writeLoop(Ports::S, std::move(outputLoopS));
  ctx.writeLoop(Ports::L, std::move(outputLoopL));
  ctx.writeLoop(Ports::A, std::move(outputLoopA));
}

Patch ColorToHSL::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COLOR_TO_HSL,
      .name = "Color to HSL",
      .prototype = "builtin.color.toHsl",
      .inputs =
          {
              Port{
                  .tag = Ports::COLOR,
                  .typeInfo = kColorTypeInfo,
                  .defaultValue = kColorBlack,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Hue",
                  .tag = Ports::H,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Saturation",
                  .tag = Ports::S,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Lightness",
                  .tag = Ports::L,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Alpha",
                  .tag = Ports::A,
                  .typeInfo = kFloat01Type,
                  .defaultValue = 1.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
          },
  };
}

void ColorFromHex::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::HEX);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const std::string hex : inputLoop) {
    const rgba color = HEXTORGBA(hex);
    outputLoop.emplace_back(GradientColor(color));
  }

  ctx.writeLoop(Ports::COLOR, std::move(outputLoop));
}

Patch ColorFromHex::prototypePatch() const {
  return Patch{
      .builtin = Builtin::HEX_COLOR,
      .name = "Hex Color",
      .prototype = "builtin.color.hex",
      .inputs =
          {
              Port{
                  .name = "Hex",
                  .tag = Ports::HEX,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "#FFFFFF",
              },
          },
      .outputs =
          {
              Port{
                  .name = "Color",
                  .tag = Ports::COLOR,
                  .typeInfo = kColorTypeInfo,
                  .defaultValue = kColorWhite,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
          },
  };
}

inline static int rgbComponentToHex(const Float component) {
  // Clamp between 0 and 255
  return std::round(std::clamp(component, 0., 1.) * 255.);
}

inline static std::string colorToHex(const FloatVec4& rgbColor) {
  const int r = rgbComponentToHex(rgbColor.x);
  const int g = rgbComponentToHex(rgbColor.y);
  const int b = rgbComponentToHex(rgbColor.z);
  // NOTE: Alpha is ignored.

  std::array<char, 8> hex;
  std::sprintf(hex.data(), "#%02X%02X%02X", r, g, b);
  return std::string(hex.data());
}

void ColorToHex::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::COLOR);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const GradientColor gradientColor : inputLoop) {
    const FloatVec4 color = gradientColor.getFirstColor();
    outputLoop.emplace_back(colorToHex(color));
  }

  ctx.writeLoop(Ports::HEX, std::move(outputLoop));
}

Patch ColorToHex::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COLOR_TO_HEX,
      .name = "Color to Hex",
      .prototype = "builtin.color.toHex",
      .inputs =
          {
              Port{
                  .name = "Color",
                  .tag = Ports::COLOR,
                  .typeInfo = kColorTypeInfo,
                  .defaultValue = kColorBlack,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Hex",
                  .tag = Ports::HEX,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "#000000",
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
          },
  };
}
} // namespace diamond::engine
