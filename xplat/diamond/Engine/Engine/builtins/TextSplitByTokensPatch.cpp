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

#include "TextSplitByTokensPatch.h"

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/utils/string.h>

namespace diamond::engine {
void TextSplitByTokensPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopText = ctx.readLoop(Ports::TEXT);
  const Loop& inputLoopToken = ctx.readLoop(Ports::TOKEN);

  // NOTE: This patch was never written to handle looped inputs because it
  // writes one looped output. So the original logic would always overwrite
  // the output with the last loop index. So in making this loop aware, we
  // only handle the last loop index to replicate that behavior.
  const LoopIndex loopIndex = std::max(inputLoopCount - 1, (LoopCount)0);

  const std::string input = valueAtLoopIndex(inputLoopText, loopIndex);
  const std::string token = valueAtLoopIndex(inputLoopToken, loopIndex);

  // Split
  auto list = string::split_with_token(input, token);

  Loop outputLoop;
  outputLoop.reserve(list.size());
  for (auto& str : list) {
    outputLoop.emplace_back(std::move(str));
  }
  ctx.writeLoop(Ports::SPLIT_TEXT, std::move(outputLoop));
}

Patch TextSplitByTokensPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_SPLIT_BY_TOKEN,
      .name = "Split Text",
      .prototype = "builtin.textSplitByToken",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = Ports::TEXT,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
              Port{
                  .name = "Token",
                  .tag = Ports::TOKEN,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::SPLIT_TEXT,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"split", "tokens", "substring"},
                      .category = kEditorDataLibraryInfoCategoryText,
                  },
          },
  };
};
} // namespace diamond::engine
