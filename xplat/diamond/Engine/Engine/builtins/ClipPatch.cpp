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

#include "ClipPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>

namespace diamond::engine {
void ClipPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);
  const Loop& inputLoopMinimum = ctx.readLoop(Ports::MINIMUM);
  const Loop& inputLoopMaximum = ctx.readLoop(Ports::MAXIMUM);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float value = valueAtLoopIndex(inputLoopValue, loopIndex);
    const Float minimum = valueAtLoopIndex(inputLoopMinimum, loopIndex);
    const Float maximum = valueAtLoopIndex(inputLoopMaximum, loopIndex);
    // Not std::clamp: Min may exceed Max, which std::clamp does not allow.
    outputLoop.emplace_back(
        value < minimum ? minimum : (maximum < value ? maximum : value));
  }

  ctx.writeLoop(Ports::CLIPPED, std::move(outputLoop));
}

Patch ClipPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CLIP,
      .name = "Clip",
      .prototype = "builtin.range",
      .inputs =
          {
              Port{
                  .name = "Value",
                  .tag = Ports::VALUE,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Min",
                  .tag = Ports::MINIMUM,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Max",
                  .tag = Ports::MAXIMUM,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::CLIPPED,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Clamp", "Range"},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};
} // namespace diamond::engine
