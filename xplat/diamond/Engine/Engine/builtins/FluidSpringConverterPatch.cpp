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

#include "FluidSpringConverterPatch.h"

#include <algorithm>
#include <cmath>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>

namespace diamond::engine {

namespace {

// SwiftUI's Spring(duration:bounce:) -> (response, damping) mapping.
// bounce is expected in [-1, 1]: 0 is critically damped, positive is bouncier
// (toward undamped at 1), negative is overdamped.
void convertDurationAndBounce(
    Float duration,
    Float bounce,
    Float& response,
    Float& damping) {
  response = duration;
  if (bounce >= 0.0) {
    damping = 1.0 - bounce;
  } else {
    // As bounce approaches -1 the spring becomes infinitely overdamped; clamp
    // the denominator so the result stays finite.
    damping = 1.0 / std::max(1.0 + bounce, 1e-4);
  }
}

} // namespace

void FluidSpringConverterPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopDuration = ctx.readLoop(Ports::Duration);
  const Loop& inputLoopBounce = ctx.readLoop(Ports::Bounce);

  Loop outputLoopResponse;
  outputLoopResponse.reserve(inputLoopCount);
  Loop outputLoopDamping;
  outputLoopDamping.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float duration = std::max(
        0.0,
        static_cast<Float>(valueAtLoopIndex(inputLoopDuration, loopIndex)));
    const Float bounce = std::clamp(
        static_cast<Float>(valueAtLoopIndex(inputLoopBounce, loopIndex)),
        -1.0,
        1.0);

    Float response = 0.0;
    Float damping = 0.0;
    convertDurationAndBounce(duration, bounce, response, damping);

    if (std::isnan(response) || std::isinf(response)) {
      response = 0.0;
    }
    if (std::isnan(damping) || std::isinf(damping)) {
      damping = 0.0;
    }

    outputLoopResponse.emplace_back(response);
    outputLoopDamping.emplace_back(damping);
  }

  ctx.writeLoop(Ports::Response, std::move(outputLoopResponse));
  ctx.writeLoop(Ports::Damping, std::move(outputLoopDamping));
}

Patch FluidSpringConverterPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::FLUID_SPRING_CONVERTER,
      .name = "Fluid Spring Converter",
      .prototype = "builtin.fluidSpringConverter",
      .inputs =
          {
              Port{
                  .name = "Duration",
                  .tag = Ports::Duration,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.5,
              },
              Port{
                  .name = "Bounce",
                  .tag = Ports::Bounce,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Response",
                  .tag = Ports::Response,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Damping",
                  .tag = Ports::Damping,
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
