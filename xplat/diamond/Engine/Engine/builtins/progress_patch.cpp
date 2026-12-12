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

#include "progress_patch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include "../util/shortcutkey_utils.h"

namespace diamond::engine {
using namespace shortcut;

#pragma mark - Progress Patch

void ProgressPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Float minimumEpsilon = std::numeric_limits<Float>::epsilon();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopMinimum = ctx.readLoop(Ports::MINIMUM);
  const Loop& inputLoopMaximum = ctx.readLoop(Ports::MAXIMUM);
  const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float minimum = valueAtLoopIndex(inputLoopMinimum, loopIndex);
    const Float maximum = valueAtLoopIndex(inputLoopMaximum, loopIndex);

    const Float divisor = (maximum - minimum);
    if (std::fabs(divisor) < minimumEpsilon) {
      // Avoid dividing by zero. Just return zero as the progress.
      outputLoop.emplace_back(0.);
    } else {
      const Float value = valueAtLoopIndex(inputLoopValue, loopIndex);
      const Float dividend = (value - minimum);
      outputLoop.emplace_back(dividend / divisor);
    }
  }

  ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
}

Patch ProgressPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::PROGRESS,
      .name = "Progress",
      .prototype = "builtin.progress",
      .inputs =
          {
              Port{
                  .name = "Value",
                  .tag = Ports::VALUE,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Start Value",
                  .tag = Ports::MINIMUM,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "End Value",
                  .tag = Ports::MAXIMUM,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::OUTPUT,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Convert Range"},
                      .hotkeys = {ProgressShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryAnimation,
                  },
          },
  };
};

#pragma mark - Reverse Progress

void ReverseProgressPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::INPUT);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const Float inputValue : inputLoopValue) {
    outputLoop.emplace_back(1 - inputValue);
  }

  ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
}

Patch ReverseProgressPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::REVERSE_PROGRESS,
      .name = "Reverse Progress",
      .prototype = "origami.reverseProgress",
      .inputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::INPUT,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::OUTPUT,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = 1.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {ReverseProgressShortcut},
                      .category = kEditorDataLibraryInfoCategoryAnimation,
                  },
          },
  };
};
} // namespace diamond::engine
