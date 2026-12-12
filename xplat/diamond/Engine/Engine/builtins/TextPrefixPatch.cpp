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

#include "TextPrefixPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/utils/string.h>

namespace diamond::engine {
void TextPrefixPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopText = ctx.readLoop(Ports::Text);
  const Loop& inputLoopPrefix = ctx.readLoop(Ports::Prefix);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const bool hasPrefix = string::starts_with(
        valueAtLoopIndex(inputLoopText, loopIndex),
        valueAtLoopIndex(inputLoopPrefix, loopIndex));
    outputLoop.emplace_back(hasPrefix);
  }

  ctx.writeLoop(Ports::Result, std::move(outputLoop));
}

Patch TextPrefixPatch::prototypePatch() const {
  String defaultText;

  return Patch{
      .builtin = Builtin::TEXT_PREFIX,
      .name = "Text Starts With",
      .prototype = "builtin.textPrefix",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = TextPrefixPatch::Ports::Text,
                  .typeInfo = {Type::STRING},
                  .defaultValue = defaultText,
              },
              Port{
                  .name = "Prefix",
                  .tag = TextPrefixPatch::Ports::Prefix,
                  .typeInfo = {Type::STRING},
                  .defaultValue = defaultText,
              },
          },
      .outputs =
          {
              Port{
                  .tag = TextPrefixPatch::Ports::Result,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"compare", "string", "prefix", "starts"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryText,
                  },
          },
  };
};
} // namespace diamond::engine
