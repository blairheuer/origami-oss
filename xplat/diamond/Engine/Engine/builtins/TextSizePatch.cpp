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

#include "TextSizePatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/text/TextBuilder.h>
#include "PatchState.h"

namespace diamond::engine {
namespace {
struct TextSizePatchState : PatchState {
  diamond::text::TextBuilder* builder_;
};
} // anonymous namespace

std::unique_ptr<PatchState> TextSizePatch::initialState() const {
  auto s = std::make_unique<TextSizePatchState>();
  s->builder_ = new diamond::text::TextBuilder();
  return s;
}

void TextSizePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopFontName = ctx.readLoop(Ports::FontName);
  const Loop& inputLoopFontSize = ctx.readLoop(Ports::FontSize);
  const Loop& inputLoopBoxSize = ctx.readLoop(Ports::BoxSize);
  const Loop& inputLoopText = ctx.readLoop(Ports::Text);
  const Loop& inputLoopCharacterSpacing = ctx.readLoop(Ports::CharacterSpacing);
  const Loop& inputLoopLineHeight = ctx.readLoop(Ports::LineHeight);
  const Loop& inputLoopParagraphSpacing = ctx.readLoop(Ports::ParagraphSpacing);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<TextSizePatchState*>(ctx.stateAtLoopIndex(loopIndex));
    const auto& textBuilder = state->builder_;

    textBuilder->setText(valueAtLoopIndex(inputLoopText, loopIndex));
    // The font value may be a bare string or a {"name": …, <axis>: …} Map;
    // measure with the base name.
    textBuilder->setFontName(
        fontNameFromValue(valueAtLoopIndex(inputLoopFontName, loopIndex)));
    textBuilder->setFontSize(valueAtLoopIndex(inputLoopFontSize, loopIndex));
    textBuilder->setCharacterSpacing(
        valueAtLoopIndex(inputLoopCharacterSpacing, loopIndex));
    textBuilder->setLineHeight(
        valueAtLoopIndex(inputLoopLineHeight, loopIndex));
    textBuilder->setParagraphSpacing(
        valueAtLoopIndex(inputLoopParagraphSpacing, loopIndex));

    const auto& size = valueAtLoopIndex(inputLoopBoxSize, loopIndex);
    const auto boundingRect = textBuilder->boundingRectWithSize(size);
    outputLoop.emplace_back(boundingRect.size());
  }

  ctx.writeLoop(Ports::Size, std::move(outputLoop));
}

Patch TextSizePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_SIZE,
      .name = "Text Size",
      .prototype = "builtin.textSize",
      .inputs =
          {
              Port{
                  .name = "Box Size",
                  .tag = Ports::BoxSize,
                  .typeInfo = TypeInfo{Type::VEC2, SubtypeFloat::Size},
                  .defaultValue = (FloatVec2){0, 0},
              },
              Port{
                  .name = "Text",
                  .tag = Ports::Text,
                  .typeInfo = TypeInfo{Type::STRING},
                  .defaultValue = "Hello World",
              },
              Port{
                  .name = "Font Name",
                  .tag = Ports::FontName,
                  .typeInfo =
                      TypeInfo{Type::UNSTRUCTURED, SubtypeUnstructured::Font},
                  .defaultValue =
                      Unstructured(std::string("HelveticaNeue-Bold")),
              },
              Port{
                  .name = "Font Size",
                  .tag = Ports::FontSize,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 50.0,
              },
              Port{
                  .name = "Character Spacing",
                  .tag = Ports::CharacterSpacing,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeFloat::CharacterSpacing,
                          TypeInfo::MinimumValue(),
                          TypeInfo::MaximumValue(),
                          TypeInfo::AutoSentinelValue(
                              diamond::engine::LayerDefaults::
                                  CHARACTER_SPACING),
                      },
                  .defaultValue =
                      diamond::engine::LayerDefaults::CHARACTER_SPACING,
              },
              Port{
                  .name = "Line Height",
                  .tag = Ports::LineHeight,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(),
                          TypeInfo::AutoSentinelValue(0.0),
                      },
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Paragraph Spacing",
                  .tag = Ports::ParagraphSpacing,
                  .typeInfo =
                      {
                          Type::FLOAT,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(0.0),
                          TypeInfo::MaximumValue(),
                          TypeInfo::AutoSentinelValue(0.0),
                      },
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Size",
                  .tag = Ports::Size,
                  .typeInfo = TypeInfo{Type::VEC2, SubtypeFloat::Size},
                  .defaultValue = (FloatVec2){0, 0},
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
} // namespace diamond::engine
