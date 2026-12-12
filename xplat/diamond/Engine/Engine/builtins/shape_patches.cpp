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

#include "shape_patches.h"

#include <diamond/core/didentifier.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/path_builder.h>
#include "../util/layer_port_creation.h"

namespace diamond::engine {
void ShapeRoundRect::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopOrigin = ctx.readLoop(Ports::ORIGIN);
  const Loop& inputLoopSize = ctx.readLoop(Ports::SIZE);
  const Loop& inputLoopRadius = ctx.readLoop(Ports::RADIUS);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const FloatVec2 pt = valueAtLoopIndex(inputLoopOrigin, loopIndex);
    const FloatVec2 sz = valueAtLoopIndex(inputLoopSize, loopIndex);
    const Float r = valueAtLoopIndex(inputLoopRadius, loopIndex);

    Path path = PathBuilder().roundRect(pt, sz, r).build(DIdentifierCreate());

    outputLoop.emplace_back(std::move(path));
  }

  ctx.writeLoop(Ports::SHAPE, std::move(outputLoop));
}

Patch ShapeRoundRect::prototypePatch() const {
  FloatVec2 defaultPosition = FloatVec2{0.0, 0.0};
  FloatVec2 defaultSize = FloatVec2{100.0, 100.0};
  Float defaultRadius = 10.0;

  Path defaultShape =
      PathBuilder()
          .roundRect(defaultPosition, defaultSize, defaultRadius)
          .build();

  return Patch{
      .builtin = Builtin::SHAPE_ROUND_RECT,
      .name = "Rounded Rectangle",
      .inputs =
          {
              Port{
                  .name = "Position",
                  .tag = Ports::ORIGIN,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultPosition,
              },
              Port{
                  .name = "Size",
                  .tag = Ports::SIZE,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultSize,
              },
              Port{
                  .name = "Radius",
                  .tag = Ports::RADIUS,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = defaultRadius,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Shape",
                  .tag = Ports::SHAPE,
                  .typeInfo = {Type::PATH},
                  .defaultValue = defaultShape,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryShapes,
                  },
          },
  };
};

void ShapeCircle::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopOrigin = ctx.readLoop(Ports::CENTER);
  const Loop& inputLoopRadius = ctx.readLoop(Ports::RADIUS);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const FloatVec2 pt = valueAtLoopIndex(inputLoopOrigin, loopIndex);
    const Float r = valueAtLoopIndex(inputLoopRadius, loopIndex);

    Path path = PathBuilder().circle(pt, r).build(DIdentifierCreate());

    outputLoop.emplace_back(std::move(path));
  }

  ctx.writeLoop(Ports::SHAPE, std::move(outputLoop));
}

Patch ShapeCircle::prototypePatch() const {
  FloatVec2 defaultPosition = FloatVec2{0.0, 0.0};
  Float defaultRadius = 10.0;

  Path defaultShape =
      PathBuilder().circle(defaultPosition, defaultRadius).build();

  return Patch{
      .builtin = Builtin::SHAPE_CIRCLE,
      .name = "Circle",
      .inputs =
          {
              Port{
                  .name = "Position",
                  .tag = Ports::CENTER,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultPosition,
              },
              Port{
                  .name = "Radius",
                  .tag = Ports::RADIUS,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = defaultRadius,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Shape",
                  .tag = Ports::SHAPE,
                  .typeInfo = {Type::PATH},
                  .defaultValue = defaultShape,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryShapes,
                  },
          },
  };
};

void ShapeEllipse::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopOrigin = ctx.readLoop(Ports::Center);
  const Loop& inputLoopSize = ctx.readLoop(Ports::Size);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const FloatVec2 pt = valueAtLoopIndex(inputLoopOrigin, loopIndex);
    const FloatVec2 size = valueAtLoopIndex(inputLoopSize, loopIndex);

    Path path =
        PathBuilder().ellipse(pt, size * 0.5).build(DIdentifierCreate());

    outputLoop.emplace_back(std::move(path));
  }

  ctx.writeLoop(Ports::Shape, std::move(outputLoop));
}

Patch ShapeEllipse::prototypePatch() const {
  FloatVec2 defaultPosition = FloatVec2{0.0, 0.0};
  FloatVec2 defaultSize = FloatVec2{20.0, 20.0};

  Path defaultShape =
      PathBuilder().ellipse(defaultPosition, defaultSize * 0.5).build();

  return Patch{
      .builtin = Builtin::SHAPE_ELLIPSE,
      .name = "Oval",
      .inputs =
          {
              Port{
                  .name = "Position",
                  .tag = Ports::Center,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultPosition,
              },
              Port{
                  .name = "Size",
                  .tag = Ports::Size,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultSize,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Shape",
                  .tag = Ports::Shape,
                  .typeInfo = {Type::PATH},
                  .defaultValue = defaultShape,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"circle", "ellipse"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryShapes,
                  },
          },
  };
};

void ShapeTriangle::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopFirstPoint = ctx.readLoop(Ports::FirstPoint);
  const Loop& inputLoopSecondPoint = ctx.readLoop(Ports::SecondPoint);
  const Loop& inputLoopThirdPoint = ctx.readLoop(Ports::ThirdPoint);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    Path path = PathBuilder()
                    .moveTo(valueAtLoopIndex(inputLoopFirstPoint, loopIndex))
                    .lineTo(valueAtLoopIndex(inputLoopSecondPoint, loopIndex))
                    .lineTo(valueAtLoopIndex(inputLoopThirdPoint, loopIndex))
                    .close()
                    .build(DIdentifierCreate());

    outputLoop.emplace_back(std::move(path));
  }

  ctx.writeLoop(Ports::Shape, std::move(outputLoop));
}

Patch ShapeTriangle::prototypePatch() const {
  FloatVec2 defaultFirstPoint = FloatVec2{0.0, 0.0};
  FloatVec2 defaultSecondPoint = FloatVec2{0.0, -100.0};
  FloatVec2 defaultThirdPoint = FloatVec2{100.0, 0.0};

  Path defaultShape = PathBuilder()
                          .moveTo(defaultFirstPoint)
                          .lineTo(defaultSecondPoint)
                          .lineTo(defaultThirdPoint)
                          .close()
                          .build();

  return Patch{
      .builtin = Builtin::SHAPE_TRIANGLE,
      .name = "Triangle",
      .inputs =
          {
              Port{
                  .name = "First Point",
                  .tag = Ports::FirstPoint,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultFirstPoint,
              },
              Port{
                  .name = "Second Point",
                  .tag = Ports::SecondPoint,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultSecondPoint,
              },
              Port{
                  .name = "Third Point",
                  .tag = Ports::ThirdPoint,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = defaultThirdPoint,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Shape",
                  .tag = Ports::Shape,
                  .typeInfo = {Type::PATH},
                  .defaultValue = defaultShape,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryShapes,
                  },
          },
  };
};

void ShapeUnion::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const size_t inputCount = ctx.inputCount();

  // Build a PathBuilder for each loop by going through each input port and
  // appending the value at that loop index to the corresponding PathBuilder.
  std::vector<PathBuilder> pathBuilders;
  pathBuilders.resize(inputLoopCount);

  for (size_t idx = 0; idx < inputCount; ++idx) {
    const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      pathBuilders.at(loopIndex).append(valueAtLoopIndex(inputLoop, loopIndex));
    }
  }

  // Transform all the PathBuilders into the final Path in the output loop.
  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  std::transform(
      pathBuilders.begin(),
      pathBuilders.end(),
      std::back_inserter(outputLoop),
      [](PathBuilder& pathBuilder) {
        return pathBuilder.build(DIdentifierCreate());
      });

  ctx.writeLoop(Ports::Union, std::move(outputLoop));
}

Patch ShapeUnion::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SHAPE_UNION,
      .name = "Union",
      .prototype = "builtin.shape.union",
      .inputs =
          {
              Port{
                  .typeInfo = {Type::PATH},
                  .defaultValue = Path::empty(),
              },
              Port{
                  .typeInfo = {Type::PATH},
                  .defaultValue = Path::empty(),
              },
          },
      .outputs =
          {
              Port{
                  .name = "Shape",
                  .tag = Ports::Union,
                  .typeInfo = {Type::PATH},
                  .defaultValue = Path::empty(),
              },
          },
      .editorData = PatchEditorData{
          .libraryInfo =
              {
                  .category = kEditorDataLibraryInfoCategoryShapes,
              },
          .variableInputCount = {2, kVariablePortCountMaxDefault},
      }};
}
} // namespace diamond::engine
