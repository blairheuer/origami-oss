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

#include "TextSubstringPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/unicode/text_segmentation.h>

namespace diamond::engine {
void TextSubstringPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopText = ctx.readLoop(Ports::TEXT);
  const Loop& inputLoopPosition = ctx.readLoop(Ports::POSITION);
  const Loop& inputLoopLength = ctx.readLoop(Ports::LENGTH);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const std::string text = valueAtLoopIndex(inputLoopText, loopIndex);
    const Integer position = std::max(
        (Integer)0,
        static_cast<Integer>(valueAtLoopIndex(inputLoopPosition, loopIndex)));
    const Integer length = std::max(
        (Integer)0,
        static_cast<Integer>(valueAtLoopIndex(inputLoopLength, loopIndex)));

    outputLoop.emplace_back(
        unicode::segmentation::substring(text, position, length));
  }

  ctx.writeLoop(Ports::SUBSTRING, std::move(outputLoop));
}

Patch TextSubstringPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_SUBSTRING,
      .name = "Trim Text",
      .prototype = "builtin.textSubstring",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = Ports::TEXT,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
              Port{
                  .name = "Position",
                  .tag = Ports::POSITION,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Length",
                  .tag = Ports::LENGTH,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::SUBSTRING,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"substring"},
                      .category = kEditorDataLibraryInfoCategoryText,
                  },
          },
  };
};
} // namespace diamond::engine
