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

#include "CompareEqualsApproxPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include "../util/shortcutkey_utils.h"

namespace diamond::engine {
using namespace shortcut;

void CompareEqualsApproxPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopA = ctx.readLoop(Ports::A);
  const Loop& inputLoopB = ctx.readLoop(Ports::B);
  const Loop& inputLoopTolerance = ctx.readLoop(Ports::TOLERANCE);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  const Float minimumEpsilon = std::numeric_limits<Float>::epsilon();
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float a = valueAtLoopIndex(inputLoopA, loopIndex);
    const Float b = valueAtLoopIndex(inputLoopB, loopIndex);
    const Float t = valueAtLoopIndex(inputLoopTolerance, loopIndex);

    // We add the minimum epsilon that the machine can support to the threshold
    // in order to capture the case where a = b + threshold. Otherwise, we would
    // return false when a and b are equal with a threshold of zero and when a
    // and b are exactly different by the threshold, which is not what people
    // would expect.
    outputLoop.emplace_back(fabs(a - b) <= t + minimumEpsilon);
  }

  ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
}

Patch CompareEqualsApproxPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COMPARE_EQ_APPROX,
      .name = "Equals",
      .prototype = "builtin.compare.equalApprox",
      .inputs =
          {
              Port{
                  .name = "First Value",
                  .tag = Ports::A,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Second Value",
                  .tag = Ports::B,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Tolerance",
                  .tag = Ports::TOLERANCE,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::OUTPUT,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases =
                          {kEditorDataLibraryInfoAliasMath,
                           kEditorDataLibraryInfoAliasConditional},
                      .hotkeys = {EqualShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryLogic,
                  },
          },
  };
};
} // namespace diamond::engine
