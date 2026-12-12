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

#include "RandomPatch.h"

#include <random>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
RandomPatch::RandomPatch(void) {
  std::random_device rd;
  generator_ = std::mt19937(rd());
}

void RandomPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopRandomize = ctx.readLoop(Ports::Randomize);
  const Loop& inputLoopStartValue = ctx.readLoop(Ports::StartValue);
  const Loop& inputLoopEndValue = ctx.readLoop(Ports::EndValue);

  // This will run when the pulses turn off, too, so possible to skip writing at
  // end.
  bool anyUpdated = false;

  // We have to keep same values for loop indices that are not pulsed.
  Loop outputLoop = ctx.readOutputLoop(Ports::Result);
  if (outputLoop.size() != inputLoopCount) {
    outputLoop.resize(inputLoopCount, Value::defaultValue(Type::FLOAT));
    anyUpdated = true;
  }

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Only update if port is on and dirty for this loop index.
    if (valueAtLoopIndex(inputLoopRandomize, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::Randomize, loopIndex)) {
      // Create a uniform distribution for the desired range.
      const Float start = valueAtLoopIndex(inputLoopStartValue, loopIndex);
      const Float end = valueAtLoopIndex(inputLoopEndValue, loopIndex);
      std::uniform_real_distribution<Float> distribution(start, end);

      // Use instance's generator to get a random number from distribution.
      const Float result = distribution(generator_);
      outputLoop[loopIndex] = Value(result);
      anyUpdated = true;
    }
  }

  if (anyUpdated) {
    ctx.writeLoop(Ports::Result, std::move(outputLoop));
  }
};

Patch RandomPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::RANDOM,
      .name = "Random",
      .prototype = "builtin.random",
      .inputs =
          {
              Port{
                  .name = "Randomize",
                  .tag = Ports::Randomize,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Start Value",
                  .tag = Ports::StartValue,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "End Value",
                  .tag = Ports::EndValue,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Value",
                  .tag = Ports::Result,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};
} // namespace diamond::engine
