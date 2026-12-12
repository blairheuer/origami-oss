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

#include "CurvePatch.h"

#include <algorithm>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/easing_functions.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void CurvePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopProgress = ctx.readLoop(Ports::Progress);
  const Loop& inputLoopCurve = ctx.readLoop(Ports::Curve);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float progress = valueAtLoopIndex(inputLoopProgress, loopIndex);
    const Integer rawCurveValue =
        static_cast<Integer>(valueAtLoopIndex(inputLoopCurve, loopIndex));
    const Integer clampedCurveValue = std::clamp(
        rawCurveValue,
        static_cast<Integer>(EasingFunction::Linear),
        static_cast<Integer>(EasingFunction::SinusoidalInOut));
    const enum EasingFunction curve =
        static_cast<enum EasingFunction>(clampedCurveValue);

    outputLoop.emplace_back(ease(curve, (Float)0., (Float)1., progress));
  }

  ctx.writeLoop(Ports::Output, std::move(outputLoop));
}

Patch CurvePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CURVE,
      .name = "Curve",
      .prototype = "builtin.curve",
      .inputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::Progress,
                  .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Curve",
                  .tag = Ports::Curve,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = EasingFunction::Linear,
                  .editorData =
                      PortEditorData{
                          .enumOptions = easingFunctionNames(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::Output,
                  .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryAnimation,
                  },
          },
  };
};
} // namespace diamond::engine
