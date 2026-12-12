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

#include "SpringConverterPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/pop_extras.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
void SpringConverterPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopResponse = ctx.readLoop(Ports::Response);
  const Loop& inputLoopDampingFraction = ctx.readLoop(Ports::DampingFraction);
  const Loop& inputLoopMass = ctx.readLoop(Ports::Mass);

  Loop outputLoopTension;
  outputLoopTension.reserve(inputLoopCount);
  Loop outputLoopFriction;
  outputLoopFriction.reserve(inputLoopCount);
  Loop outputLoopBounciness;
  outputLoopBounciness.reserve(inputLoopCount);
  Loop outputLoopSpeed;
  outputLoopSpeed.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float response =
        max(0.0,
            static_cast<Float>(valueAtLoopIndex(inputLoopResponse, loopIndex)));
    const Float dampingFraction =
        max(0.0,
            static_cast<Float>(
                valueAtLoopIndex(inputLoopDampingFraction, loopIndex)));
    const Float mass = valueAtLoopIndex(inputLoopMass, loopIndex);

    Float friction = 0.0;
    Float tension = 0.0;
    Float bounciness = 0.0;
    Float speed = 0.0;

    convertResponseAndDampingFraction(
        response, dampingFraction, mass, tension, friction, bounciness, speed);

    if (std::isnan(friction) || std::isinf(friction)) {
      friction = 0.0;
    }
    if (std::isnan(tension) || std::isinf(tension)) {
      tension = 0.0;
    }
    if (std::isnan(bounciness) || std::isinf(bounciness)) {
      bounciness = 0.0;
    }
    if (std::isnan(speed) || std::isinf(speed)) {
      speed = 0.0;
    }

    outputLoopTension.emplace_back(tension);
    outputLoopFriction.emplace_back(friction);
    outputLoopBounciness.emplace_back(bounciness);
    outputLoopSpeed.emplace_back(speed);
  }

  ctx.writeLoop(Ports::Tension, std::move(outputLoopTension));
  ctx.writeLoop(Ports::Friction, std::move(outputLoopFriction));
  ctx.writeLoop(Ports::Bounciness, std::move(outputLoopBounciness));
  ctx.writeLoop(Ports::Speed, std::move(outputLoopSpeed));
}

Patch SpringConverterPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SPRING_CONVERTER,
      .name = "Spring Converter",
      .prototype = "builtin.springConverter",
      .inputs =
          {
              Port{
                  .name = "Response",
                  .tag = Ports::Response,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.55,
              },
              Port{
                  .name = "Damping Fraction",
                  .tag = Ports::DampingFraction,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.825,
              },
              Port{
                  .name = "Mass",
                  .tag = Ports::Mass,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 1.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Tension",
                  .tag = Ports::Tension,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Friction",
                  .tag = Ports::Friction,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Bouciness",
                  .tag = Ports::Bounciness,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Speed",
                  .tag = Ports::Speed,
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
