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

#include "makevec.h"

#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
#pragma mark - Spacing

void MakeSpacingPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopX = ctx.readLoop(Ports::X);
  const Loop& inputLoopY = ctx.readLoop(Ports::Y);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    outputLoop.emplace_back(Value(SpacingVec2(
        valueAtLoopIndex(inputLoopX, loopIndex),
        valueAtLoopIndex(inputLoopY, loopIndex))));
  }

  ctx.writeLoop(Ports::SPACING, std::move(outputLoop));
}

Patch MakeSpacingPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MAKE_SPACING_VEC2,
      .name = "Spacing",
      .prototype = "builtin.makeSpacingVec2",
      .inputs =
          {
              Port{
                  .name = "X",
                  .tag = Ports::X,
                  .typeInfo = {Type::SPACING},
                  .defaultValue = SpacingMake(0),
              },
              Port{
                  .name = "Y",
                  .tag = Ports::Y,
                  .typeInfo = {Type::SPACING},
                  .defaultValue = SpacingMake(0),
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::SPACING,
                  .typeInfo = {Type::SPACING_VEC2},
                  .defaultValue = SpacingVec2Make({0, 0}),
                  .editorData =
                      PortEditorData{
                          .hiddenValue = true,
                      },
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
}

#pragma mark - Vec3

void MakeVec3Patch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopX = ctx.readLoop(Ports::X);
  const Loop& inputLoopY = ctx.readLoop(Ports::Y);
  const Loop& inputLoopZ = ctx.readLoop(Ports::Z);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    outputLoop.emplace_back((FloatVec3){
        .x = (Float)valueAtLoopIndex(inputLoopX, loopIndex),
        .y = (Float)valueAtLoopIndex(inputLoopY, loopIndex),
        .z = (Float)valueAtLoopIndex(inputLoopZ, loopIndex),
    });
  }

  ctx.writeLoop(Ports::VALUE, std::move(outputLoop));
}

Patch MakeVec3Patch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MAKE_VEC3,
      .name = "Point 3D",
      .prototype = "builtin.point3D",
      .inputs =
          {
              Port{
                  .name = "X",
                  .tag = Ports::X,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Position},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Y",
                  .tag = Ports::Y,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Position},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Z",
                  .tag = Ports::Z,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Position},
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::VALUE,
                  .typeInfo = {Type::VEC3, SubtypeFloat::Position},
                  .defaultValue = FloatVec3{0.0, 0.0, 0.0},
                  .editorData =
                      PortEditorData{
                          .hiddenValue = true,
                          .isVariant = true,
                      },
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryPoints,
                  },
          },
  };
}
} // namespace diamond::engine
