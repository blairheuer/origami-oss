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

#include "RoundPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>

namespace diamond::engine {
void RoundPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::INPUT);
  const Loop& inputPlaces = ctx.readLoop(Ports::PLACES);

  Loop outputLoopRounded;
  Loop outputLoopFloored;
  Loop outputLoopCeiled;
  outputLoopRounded.reserve(inputLoopCount);
  outputLoopFloored.reserve(inputLoopCount);
  outputLoopCeiled.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float value = valueAtLoopIndex(inputLoop, loopIndex);
    const Integer places = valueAtLoopIndex(inputPlaces, loopIndex);

    // Get a factor with (10^places) to get a value to multiple by the value to
    // grow/shrink it so that the rounding functions will keep/remove decimal
    // places. Then we divide by this number after the rounding to restore to
    // the right magnitude.
    const Float factor = std::pow(10, places);
    const Float valueByFactor = value * factor;

    outputLoopRounded.emplace_back(std::round(valueByFactor) / factor);
    outputLoopFloored.emplace_back(std::floor(valueByFactor) / factor);
    outputLoopCeiled.emplace_back(std::ceil(valueByFactor) / factor);
  }

  ctx.writeLoop(Ports::ROUNDED, std::move(outputLoopRounded));
  ctx.writeLoop(Ports::FLOORED, std::move(outputLoopFloored));
  ctx.writeLoop(Ports::CEILED, std::move(outputLoopCeiled));
}

Patch RoundPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ROUND,
      .name = "Round",
      .prototype = "builtin.math.round",
      .inputs =
          {
              Port{
                  .tag = Ports::INPUT,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Places",
                  .tag = Ports::PLACES,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Rounded",
                  .tag = Ports::ROUNDED,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Rounded Down",
                  .tag = Ports::FLOORED,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Rounded Up",
                  .tag = Ports::CEILED,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryMath,
                  },
          },
  };
};
} // namespace diamond::engine
