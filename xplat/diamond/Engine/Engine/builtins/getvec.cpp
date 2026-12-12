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

#include "getvec.h"

#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void GetSpacingPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::SPACING);

  Loop outputLoopX;
  Loop outputLoopY;
  outputLoopX.reserve(inputLoopCount);
  outputLoopY.reserve(inputLoopCount);

  for (const SpacingVec2 v : inputLoop) {
    outputLoopX.emplace_back(v.x);
    outputLoopY.emplace_back(v.y);
  }

  ctx.writeLoop(Ports::X, std::move(outputLoopX));
  ctx.writeLoop(Ports::Y, std::move(outputLoopY));
}

Patch GetSpacingPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::GET_SPACING_VEC2,
      .name = "Spacing Unpack",
      .prototype = "builtin.getSpacingVec2",
      .inputs =
          {
              Port{
                  .name = "Spacing",
                  .tag = Ports::SPACING,
                  .typeInfo = {Type::SPACING_VEC2},
                  .defaultValue = SpacingVec2(),
                  .editorData =
                      PortEditorData{
                          .hiddenValue = true,
                      }},
          },
      .outputs =
          {
              Port{
                  .tag = Ports::X,
                  .typeInfo = {Type::SPACING},
                  .defaultValue = Spacing(),
              },
              Port{
                  .tag = Ports::Y,
                  .typeInfo = {Type::SPACING},
                  .defaultValue = Spacing(),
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

void GetVec2Patch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::VALUE);

  Loop outputLoopX;
  Loop outputLoopY;
  outputLoopX.reserve(inputLoopCount);
  outputLoopY.reserve(inputLoopCount);

  if (Type::DIMENSION_VEC2 == ctx.typeInfo().type) {
    for (const DimensionVec2 v : inputLoop) {
      outputLoopX.emplace_back(v.x);
      outputLoopY.emplace_back(v.y);
    }
  } else {
    for (const FloatVec2 v : inputLoop) {
      outputLoopX.emplace_back(v.x);
      outputLoopY.emplace_back(v.y);
    }
  }

  ctx.writeLoop(Ports::X, std::move(outputLoopX));
  ctx.writeLoop(Ports::Y, std::move(outputLoopY));
}

std::vector<Patch> GetVec2Patch::prototypePatches() const {
  return {
      Patch{
          .builtin = Builtin::GET_VEC2,
          .name = "Point Unpack",
          .inputs =
              {
                  Port{
                      .tag = Ports::VALUE,
                      .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                      .defaultValue = FloatVec2{0.0, 0.0},
                      .editorData =
                          PortEditorData{
                              .hiddenValue = true,
                              .isVariant = true,
                          },
                  },
              },
          .outputs =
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
              },
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryPoints,
                      },
              },
      },
      Patch{
          .builtin = Builtin::GET_VEC2,
          .name = "Size Unpack",
          .inputs =
              {
                  Port{
                      .tag = Ports::VALUE,
                      .typeInfo = {Type::DIMENSION_VEC2},
                      .defaultValue = DimensionVec2Make({0, 0}),
                      .editorData =
                          PortEditorData{
                              .hiddenValue = true,
                              .isVariant = true,
                          },
                  },
              },
          .outputs =
              {
                  Port{
                      .name = "W",
                      .tag = Ports::X,
                      .typeInfo = {Type::DIMENSION},
                      .defaultValue = 0.0,
                  },
                  Port{
                      .name = "H",
                      .tag = Ports::Y,
                      .typeInfo = {Type::DIMENSION},
                      .defaultValue = 0.0,
                  },
              },
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryPoints,
                      },
              },
      },
  };
}

void GetVec3Patch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoop = ctx.readLoop(Ports::VALUE);

  Loop outputLoopX;
  Loop outputLoopY;
  Loop outputLoopZ;
  outputLoopX.reserve(inputLoopCount);
  outputLoopY.reserve(inputLoopCount);
  outputLoopZ.reserve(inputLoopCount);

  for (const FloatVec3 v : inputLoop) {
    outputLoopX.emplace_back(v.x);
    outputLoopY.emplace_back(v.y);
    outputLoopZ.emplace_back(v.z);
  }

  ctx.writeLoop(Ports::X, std::move(outputLoopX));
  ctx.writeLoop(Ports::Y, std::move(outputLoopY));
  ctx.writeLoop(Ports::Z, std::move(outputLoopZ));
}

Patch GetVec3Patch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::GET_VEC3,
      .name = "Point 3D Unpack",
      .prototype = "builtin.getPoint3D",
      .inputs =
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
      .outputs =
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
