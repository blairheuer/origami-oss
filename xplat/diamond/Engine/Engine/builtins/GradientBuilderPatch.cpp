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

#include "GradientBuilderPatch.h"

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/gradient_color_utils.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/types_generated.h>
#include <diamond/foundation/unstructured.h>

namespace diamond::engine {

static const FloatVec2 kDefaultStartPosition = {0.0, 0.0};
static const FloatVec2 kDefaultEndPosition = {1.0, 1.0};

void GradientBuilderPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto inputCount = ctx.inputCount();

  const Loop& typeLoop = ctx.readLoop(Ports::TYPE);
  const Loop& startLoop = ctx.readLoop(Ports::START);
  const Loop& endLoop = ctx.readLoop(Ports::END);
  const Loop& ratioLoop = ctx.readLoop(Ports::RATIO);

  const Integer type = typeLoop.empty() ? 0 : static_cast<Integer>(typeLoop[0]);
  const FloatVec2 start = startLoop.empty()
      ? kDefaultStartPosition
      : static_cast<FloatVec2>(startLoop[0]);
  const FloatVec2 end = endLoop.empty() ? kDefaultEndPosition
                                        : static_cast<FloatVec2>(endLoop[0]);
  const Float ratioInput =
      ratioLoop.empty() ? 1.0f : static_cast<Float>(ratioLoop[0]);

  // Collect all stops from variable stop inputs
  // First stop input is at index 4 (after Type, Start, End, Ratio)
  std::vector<GradientStop> gradientStops;
  for (size_t idx = 4; idx < inputCount; idx++) {
    const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
    for (const Value& stopValue : inputLoop) {
      if (stopValue.type() == Type::UNSTRUCTURED) {
        const auto uu = stopValue.asUnstructuredRefOrCopy();
        const auto& stopMap = uu.unstructured.asMap();
        gradientStops.push_back(parseGradientStop(stopMap));
      }
    }
  }

  // Determine gradient type
  GradientColorType gradientType =
      type == 0 ? GradientColorType::LINEAR : GradientColorType::RADIAL;

  // Determine start and end positions
  Point startPoint = {start.x, start.y};
  Point endPoint = {end.x, end.y};

  // For linear gradients, ratio is always 1.0; for radial, use the input value
  const Float ratio =
      gradientType == GradientColorType::LINEAR ? 1.0f : ratioInput;

  GradientColor gradientColor(
      gradientStops, gradientType, startPoint, endPoint, ratio);

  Loop outputLoop;
  outputLoop.emplace_back(Value(std::move(gradientColor)));

  ctx.writeLoop(Ports::COLOR, std::move(outputLoop));
}

Patch GradientBuilderPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::GRADIENT_BUILDER,
      .name = "Gradient Builder",
      .prototype = "builtin.gradient.builder",
      .inputs =
          {
              Port{
                  .name = "Type",
                  .tag = Ports::TYPE,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = 0,
                  .editorData =
                      PortEditorData{
                          .enumOptions =
                              {
                                  "Linear",
                                  "Radial",
                              },
                      },
              },
              Port{
                  .name = "Start",
                  .tag = Ports::START,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Anchor},
                  .defaultValue = kDefaultStartPosition,
              },
              Port{
                  .name = "End",
                  .tag = Ports::END,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Anchor},
                  .defaultValue = kDefaultEndPosition,
              },
              Port{
                  .name = "Ratio",
                  .tag = Ports::RATIO,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 1.0,
              },
              Port{
                  .tag = Ports::STOP,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(
                      Unstructured::Map{
                          {"color", Unstructured("#FFFFFF")},
                          {"progress", Unstructured(0.0)},
                      }),
              },
              Port{
                  .tag = Ports::STOP,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(
                      Unstructured::Map{
                          {"color", Unstructured("#000000")},
                          {"progress", Unstructured(1.0)},
                      }),
              },
          },
      .outputs =
          {
              Port{
                  .name = "Color",
                  .tag = Ports::COLOR,
                  .typeInfo = {Type::COLOR},
                  .defaultValue = GradientColor(
                      {
                          GradientStop{0.0, {1.0, 1.0, 1.0, 1.0}},
                          GradientStop{1.0, {0.0, 0.0, 0.0, 1.0}},
                      },
                      GradientColorType::LINEAR,
                      Point{kDefaultStartPosition.x, kDefaultStartPosition.y},
                      Point{kDefaultEndPosition.x, kDefaultEndPosition.y}),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryColor,
                  },
              .variableInputCount = {2, kVariablePortCountMaxDefault},
              .fixedInputCount = 4,
          },
  };
}

} // namespace diamond::engine
