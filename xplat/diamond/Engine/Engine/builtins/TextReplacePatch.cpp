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

#include "TextReplacePatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/unicode/text_utils.h>

namespace diamond::engine {
void TextReplacePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopText = ctx.readLoop(Ports::Text);
  const Loop& inputLoopFind = ctx.readLoop(Ports::Find);
  const Loop& inputLoopReplace = ctx.readLoop(Ports::Replace);
  const Loop& inputLoopCaseSensitive = ctx.readLoop(Ports::CaseSensitive);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const std::string text = valueAtLoopIndex(inputLoopText, loopIndex);
    const std::string find = valueAtLoopIndex(inputLoopFind, loopIndex);
    const std::string replace = valueAtLoopIndex(inputLoopReplace, loopIndex);
    const bool caseSensitive =
        valueAtLoopIndex(inputLoopCaseSensitive, loopIndex);

    outputLoop.emplace_back(
        unicode::text_replace(text, find, replace, caseSensitive));
  }

  ctx.writeLoop(Ports::Result, std::move(outputLoop));
}

Patch TextReplacePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_REPLACE,
      .name = "Text Replace",
      .prototype = "builtin.textReplace",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = TextReplacePatch::Ports::Text,
                  .typeInfo = {Type::STRING},
                  .defaultValue = Value::defaultValue(Type::STRING),
              },
              Port{
                  .name = "Find",
                  .tag = TextReplacePatch::Ports::Find,
                  .typeInfo = {Type::STRING},
                  .defaultValue = Value::defaultValue(Type::STRING),
              },
              Port{
                  .name = "Replace",
                  .tag = TextReplacePatch::Ports::Replace,
                  .typeInfo = {Type::STRING},
                  .defaultValue = Value::defaultValue(Type::STRING),
              },
              Port{
                  .name = "Case Sensitive",
                  .tag = TextReplacePatch::Ports::CaseSensitive,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .outputs =
          {
              Port{
                  .tag = TextReplacePatch::Ports::Result,
                  .typeInfo = {Type::STRING},
                  .defaultValue = Value::defaultValue(Type::STRING),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"replace", "string", "find"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryText,
                  },
          },
  };
};
} // namespace diamond::engine
