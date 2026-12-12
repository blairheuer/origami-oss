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

#include "BouncyConverterPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/pop_extras.h>

static const std::string kBouncyConverterPatchAbout =
    "This converts Bounciness and Speed to Friction and Tension.";

namespace diamond::engine {
void BouncyConverterPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopBounciness = ctx.readLoop(Ports::Bounciness);
  const Loop& inputLoopSpeed = ctx.readLoop(Ports::Speed);

  Loop outputLoopFriction;
  outputLoopFriction.reserve(inputLoopCount);
  Loop outputLoopTension;
  outputLoopTension.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float bounciness = valueAtLoopIndex(inputLoopBounciness, loopIndex);
    const Float speed = valueAtLoopIndex(inputLoopSpeed, loopIndex);

    Float friction;
    Float tension;
    convertSpeedAndBouncinessToFrictionAndTension(
        speed, bounciness, friction, tension);

    outputLoopFriction.emplace_back(friction);
    outputLoopTension.emplace_back(tension);
  }

  ctx.writeLoop(Ports::Friction, std::move(outputLoopFriction));
  ctx.writeLoop(Ports::Tension, std::move(outputLoopTension));
}

Patch BouncyConverterPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::BOUNCY_CONVERTER,
      .name = "Bouncy Converter",
      .prototype = "builtin.bouncyConverter",
      .inputs =
          {
              Port{
                  .name = "Bounciness",
                  .tag = Ports::Bounciness,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 5.0,
              },
              Port{
                  .name = "Speed",
                  .tag = Ports::Speed,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 10.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Friction",
                  .tag = Ports::Friction,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 16.04479,
              },
              Port{
                  .name = "Tension",
                  .tag = Ports::Tension,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 193.41441,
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
