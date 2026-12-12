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

#include "text_style_patches.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/path_builder.h>
#include <diamond/foundation/text_attributes.h>
#include "../util/layer_port_creation.h"
#include "layers.h"

namespace diamond::engine {
void TextStylePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopRangeStart =
      ctx.readLoop(TextStyleInputPortTags::RANGE_START);
  const Loop& inputLoopRangeLength =
      ctx.readLoop(TextStyleInputPortTags::RANGE_LENGTH);
  const Loop& inputLoopFontName = ctx.readLoop(LayerPorts::FontName);
  const Loop& inputLoopFontSize = ctx.readLoop(LayerPorts::FontSize);
  const Loop& inputLoopForegroundColor =
      ctx.readLoop(LayerPorts::ForegroundColor);
  const Loop& inputLoopBackgroundColor =
      ctx.readLoop(LayerPorts::BackgroundColor);
  const Loop& inputLoopStrokeColor = ctx.readLoop(LayerPorts::StrokeColor);
  const Loop& inputLoopStrokeWidth = ctx.readLoop(LayerPorts::StrokeWidth);
  const Loop& inputLoopCharacterSpacing =
      ctx.readLoop(LayerPorts::CharacterSpacing);
  const Loop& inputLoopTextDecorator = ctx.readLoop(LayerPorts::TextDecorator);
  const Loop& inputLoopTextTransform = ctx.readLoop(LayerPorts::TextTransform);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Integer loc = std::max(
        (Integer)0, (Integer)valueAtLoopIndex(inputLoopRangeStart, loopIndex));
    const Integer len = std::max(
        (Integer)0, (Integer)valueAtLoopIndex(inputLoopRangeLength, loopIndex));

    const Range range = Range(loc, len);
    // The font value is a bare string (static) or a {"name": …, <axis>: …} Map
    // (variable); keep the base name in `fontName` and the variable-font
    // descriptor (empty for static) in `fontDescriptor`.
    const Value& fontValue = valueAtLoopIndex(inputLoopFontName, loopIndex);

    const TextAttribute attribute = {
        .range = range,
        .fontName = fontNameFromValue(fontValue),
        .fontSize =
            static_cast<Float>(valueAtLoopIndex(inputLoopFontSize, loopIndex)),
        .strokeWidth = static_cast<Float>(
            valueAtLoopIndex(inputLoopStrokeWidth, loopIndex)),
        .characterSpacing = static_cast<Float>(
            valueAtLoopIndex(inputLoopCharacterSpacing, loopIndex)),
        .decoratorStyle = static_cast<TextDecoratorStyle>(
            Integer(valueAtLoopIndex(inputLoopTextDecorator, loopIndex))),
        .textTransform = static_cast<TextTransformType>(
            Integer(valueAtLoopIndex(inputLoopTextTransform, loopIndex))),
        .foregroundColor = static_cast<GradientColor>(
            valueAtLoopIndex(inputLoopForegroundColor, loopIndex)),
        .backgroundColor = static_cast<GradientColor>(
            valueAtLoopIndex(inputLoopBackgroundColor, loopIndex)),
        .strokeColor = static_cast<GradientColor>(
            valueAtLoopIndex(inputLoopStrokeColor, loopIndex)),
        .fontDescriptor = fontDescriptorFromValue(fontValue),
    };

    TextAttributes textStyle = {
        .length = range.maxRange(),
    };

    textStyle.pushAttribute(attribute);

    outputLoop.emplace_back(std::move(textStyle));
  }

  ctx.writeLoop(TextStyleOutputPortTags::STYLE, std::move(outputLoop));
}

Patch TextStylePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_STYLE,
      .name = "Text Style",
      .prototype = "builtin.textStyle",
      .inputs =
          {
              Port{
                  .name = "Range Start",
                  .tag = TextStyleInputPortTags::RANGE_START,
                  .typeInfo =
                      {
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(
                              LayerDefaults::RANGE_START_MIN),
                      },
                  .defaultValue = LayerDefaults::UNKNOWN_RANGE,
              },
              Port{
                  .name = "Range Length",
                  .tag = TextStyleInputPortTags::RANGE_LENGTH,
                  .typeInfo =
                      {
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(
                              LayerDefaults::RANGE_LENGTH_MIN),
                      },
                  .defaultValue = LayerDefaults::UNKNOWN_RANGE,
              },
              makeFontPort(),
              makeFontSizePort(),
              makeForegroundColorPort(
                  "Text Color",
                  LayerDefaults::TEXT_COLOR,
                  LayerDefaults::Categories::TYPOGRAPHY),
              makeBackgroundColorPort(
                  "Background Color",
                  LayerDefaults::TRANSPARENCY,
                  LayerDefaults::Categories::TYPOGRAPHY),
              makeStrokeColorPort(
                  "Stroke Color", LayerDefaults::TEXT_STROKE_COLOR),
              makeStrokeWidthPort(
                  "Stroke Width", LayerDefaults::TEXT_STROKE_WIDTH),
              makeCharacterSpacingPort(),
              makeTextDecoratorStylePort(),
              makeTextTransformPort(),
          },
      .outputs =
          {
              Port{
                  .name = "Style",
                  .tag = TextStyleOutputPortTags::STYLE,
                  .typeInfo = {Type::TEXT_ATTRIBUTES},
                  .defaultValue = TextAttributes::empty(),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryText,
                  },
          },
  };
};

void TextStyleBuilderPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const size_t inputCount = ctx.inputCount();

  // Build a TextAttributes for each loop by going through each input port and
  // merging the value at that loop index to the corresponding TextAttributes.
  std::vector<TextAttributes> textAttributes;
  textAttributes.resize(inputLoopCount);

  for (size_t idx = 0; idx < inputCount; ++idx) {
    const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      textAttributes.at(loopIndex).mergeAttributes(
          valueAtLoopIndex(inputLoop, loopIndex));
    }
  }

  // Transform all the TextAttributes into the final TextAttributes in the
  // output loop.
  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  std::transform(
      textAttributes.begin(),
      textAttributes.end(),
      std::back_inserter(outputLoop),
      [](TextAttributes& textAttributes) -> Value {
        return Value(textAttributes);
      });

  ctx.writeLoop(TextStyleOutputPortTags::STYLE, std::move(outputLoop));
}

Patch TextStyleBuilderPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_STYLE_BUILDER,
      .name = "Text Style Builder",
      .prototype = "builtin.textStyleBuilder",
      .inputs =
          {
              Port{
                  .typeInfo = {Type::TEXT_ATTRIBUTES},
                  .defaultValue = TextAttributes::empty(),
              },
              Port{
                  .typeInfo = {Type::TEXT_ATTRIBUTES},
                  .defaultValue = TextAttributes::empty(),
              },
          },
      .outputs =
          {
              Port{
                  .tag = TextStyleOutputPortTags::STYLE,
                  .typeInfo = {Type::TEXT_ATTRIBUTES},
                  .defaultValue = TextAttributes::empty(),
              },
          },
      .editorData = PatchEditorData{
          .libraryInfo =
              {
                  .category = kEditorDataLibraryInfoCategoryText,
              },
          .variableInputCount = {2, kVariablePortCountMaxDefault},
      }};
}
} // namespace diamond::engine
