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

#include "SmoothPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
void SmoothPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopInput = ctx.readLoop(Ports::Input);
  const Loop& inputLoopReset = ctx.readLoop(Ports::Reset);
  const Loop& inputLoopIncreasingHysteresis =
      ctx.readLoop(Ports::IncreasingHysteresis);
  const Loop& inputLoopDecreasingHysteresis =
      ctx.readLoop(Ports::DecreasingHysteresis);

  Loop outputLoop = ctx.copyOutputLoop(Ports::Output, inputLoopCount);

  // Track if any are smoothing to know whether to schedule for next frame.
  bool anySmoothing = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Read current input and previous output
    const Value& inputValue = valueAtLoopIndex(inputLoopInput, loopIndex);
    const Float input = inputValue;
    Float output = outputLoop.at(loopIndex);

    // Skip if input and output already stable.
    bool smoothing = !diamond::math::FloatsEqual(input, output);
    if (!smoothing) {
      continue;
    }

    if (valueAtLoopIndex(inputLoopReset, loopIndex)) {
      // Stop smoothing, which will write the inputValue to the output below.
      smoothing = false;
    } else {
      // Smooth the output towards the input value.
      // Use separate increasing/decreasing hysteresis
      Float hysteresis = 0.0; // Default to no hysteresis
      const Float increasingHysteresis =
          valueAtLoopIndex(inputLoopIncreasingHysteresis, loopIndex);
      const Float decreasingHysteresis =
          valueAtLoopIndex(inputLoopDecreasingHysteresis, loopIndex);

      // Determine if we're increasing or decreasing
      if (input > output) {
        hysteresis = increasingHysteresis;
      } else if (input < output) {
        // Use decreasing hysteresis if set
        // -1 means "same as increasing"
        hysteresis = (decreasingHysteresis == -1.0) ? increasingHysteresis
                                                    : decreasingHysteresis;
      }

      output = output * hysteresis + (1.0 - hysteresis) * input;

      // Bad hysterisis values can cause this to go off the rails.
      if (std::isnan(output) || std::isinf(output)) {
        output = input;
      }
      // Update whether we are still smoothing.
      smoothing = !diamond::math::FloatsEqual(input, output);
    }

    if (smoothing) {
      // Write computed output value while smoothing.
      outputLoop[loopIndex] = Value(output);
      // Schedule to keep smoothing.
      anySmoothing = true;
    } else {
      // Write input directly when done smoothing to persist source.
      outputLoop[loopIndex] = inputValue;
    }
  }

  ctx.writeLoop(Ports::Output, std::move(outputLoop));

  // Schedule on next frame if any still smoothing.
  if (anySmoothing) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch SmoothPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SMOOTH_VALUE,
      .name = "Smooth Value",
      .prototype = "builtin.smoothValue",
      .inputs =
          {
              Port{
                  .name = "Value",
                  .tag = Ports::Input,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Rising Hysteresis",
                  .tag = Ports::IncreasingHysteresis,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.4,
              },
              Port{
                  .name = "Falling Hysteresis",
                  .tag = Ports::DecreasingHysteresis,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = -1.0,
              },
              Port{
                  .name = "Reset",
                  .tag = Ports::Reset,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::Output,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryAnimation,
                  },
          },
  };
};
} // namespace diamond::engine
