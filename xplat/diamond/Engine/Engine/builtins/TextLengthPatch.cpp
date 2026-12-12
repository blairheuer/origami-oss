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

#include "TextLengthPatch.h"

#include <diamond/foundation/editor_data.h>
#include <diamond/unicode/text_segmentation.h>

namespace diamond::engine {
void TextLengthPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::Text);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const std::string text : inputLoop) {
    outputLoop.emplace_back(
        static_cast<Integer>(unicode::segmentation::count(text)));
  }

  ctx.writeLoop(Ports::Length, std::move(outputLoop));
}

Patch TextLengthPatch::prototypePatch() const {
  String defaultText = "Lorem ipsum sit dolor";

  return Patch{
      .builtin = Builtin::TEXT_LENGTH,
      .name = "Text Length",
      .prototype = "builtin.textLength",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = TextLengthPatch::Ports::Text,
                  .typeInfo = {Type::STRING},
                  .defaultValue = defaultText,
              },
          },
      .outputs =
          {
              Port{
                  .tag = TextLengthPatch::Ports::Length,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = Integer(defaultText.length()),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"strlen", "length", "string"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryText,
                  },
          },
  };
};
} // namespace diamond::engine
