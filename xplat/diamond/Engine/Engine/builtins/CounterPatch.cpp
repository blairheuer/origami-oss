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

#include "CounterPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
// The design of this patch is to return the modulo of the count and maxCount.
// When count goes negative, we don't want to return the negative number that
// would result from the truncated division remainder
static Integer counterMod(const Integer a, const Integer b) {
  const Integer r = a % b;
  return r < 0 ? r + b : r;
}

void CounterPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopIncrease = ctx.readLoop(Ports::INCREASE);
  const Loop& inputLoopDecrease = ctx.readLoop(Ports::DECREASE);
  const Loop& inputLoopJump = ctx.readLoop(Ports::JUMP);
  const Loop& inputLoopJumpTo = ctx.readLoop(Ports::JUMP_TO);
  const Loop& inputLoopMaximum = ctx.readLoop(Ports::MAXIMUM);

  Loop outputLoop = ctx.copyOutputLoop(Ports::OUTPUT, inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    Integer count = valueAtLoopIndex(outputLoop, loopIndex);

    // Only consider these on when it's a rising signal
    if (valueAtLoopIndex(inputLoopJump, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::JUMP, loopIndex)) {
      count = valueAtLoopIndex(inputLoopJumpTo, loopIndex);
    } else if (
        valueAtLoopIndex(inputLoopIncrease, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::INCREASE, loopIndex)) {
      count++;
    } else if (
        valueAtLoopIndex(inputLoopDecrease, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::DECREASE, loopIndex)) {
      count--;
    }

    const Integer maxCount = valueAtLoopIndex(inputLoopMaximum, loopIndex);
    if (maxCount > 0) {
      count = counterMod(count, maxCount);
    }

    outputLoop[loopIndex] = Value(count);
  }

  ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
}

Patch CounterPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COUNTER,
      .name = "Counter",
      .prototype = "builtin.counter",
      .inputs =
          {
              Port{
                  .name = "Increase",
                  .tag = Ports::INCREASE,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Decrease",
                  .tag = Ports::DECREASE,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Jump",
                  .tag = Ports::JUMP,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Jump to Number",
                  .tag = Ports::JUMP_TO,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Maximum Count",
                  .tag = Ports::MAXIMUM,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::OUTPUT,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryStates,
                  },
          },
  };
};
} // namespace diamond::engine
