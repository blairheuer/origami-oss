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

#include "trig_patches.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/builtin_to_prototype.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
inline static Float degreesToRadians(const Float degrees) {
  return degrees * M_PI / 180.0;
}

inline static Float radiansToDegrees(const Float radians) {
  return radians * 180.0 / M_PI;
}

void ArctangentPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopX = ctx.readLoop(Ports::X);
  const Loop& inputLoopY = ctx.readLoop(Ports::Y);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float rotation = std::atan2(
        (Float)valueAtLoopIndex(inputLoopY, loopIndex),
        (Float)valueAtLoopIndex(inputLoopX, loopIndex));
    outputLoop.emplace_back(radiansToDegrees(rotation));
  }

  ctx.writeLoop(Ports::Angle, std::move(outputLoop));
}

Patch ArctangentPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ARCTANGENT,
      .name = "Arctangent",
      .prototype = "builtin.math.atan",
      .inputs =
          {
              Port{
                  .name = "Y",
                  .tag = ArctangentPatch::Ports::Y,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "X",
                  .tag = ArctangentPatch::Ports::X,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = ArctangentPatch::Ports::Angle,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Rotation},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"atan2", "atan"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryMath,
                  },
          },
  };
};

void SinePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAngle = ctx.readLoop(Ports::Angle);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const Float angle : inputLoopAngle) {
    outputLoop.push_back(std::sin(degreesToRadians(angle)));
  }

  ctx.writeLoop(Ports::Sine, std::move(outputLoop));
}

Patch SinePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SINE,
      .name = "Sine",
      .prototype = "builtin.math.sin",
      .inputs =
          {
              Port{
                  .name = "Angle",
                  .tag = Angle,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Sine,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .replaceableBuiltins =
          {
              builtinToPrototype(Builtin::COSINE),
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"sin"},
                      .category = kEditorDataLibraryInfoCategoryMath,
                  },
          },
  };
};

void CosinePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAngle = ctx.readLoop(Ports::Angle);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const Float angle : inputLoopAngle) {
    outputLoop.push_back(std::cos(degreesToRadians(angle)));
  }

  ctx.writeLoop(Ports::Cosine, std::move(outputLoop));
}

Patch CosinePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COSINE,
      .name = "Cosine",
      .prototype = "builtin.math.cos",
      .inputs =
          {
              Port{
                  .name = "Angle",
                  .tag = Angle,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Cosine,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .replaceableBuiltins =
          {
              builtinToPrototype(Builtin::SINE),
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"cos"},
                      .category = kEditorDataLibraryInfoCategoryMath,
                  },
          },
  };
};
} // namespace diamond::engine
