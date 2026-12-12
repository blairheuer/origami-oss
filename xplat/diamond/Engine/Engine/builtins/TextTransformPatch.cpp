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

#include "TextTransformPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/unicode/text_utils.h>

namespace diamond::engine {
void TextTransformPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopText = ctx.readLoop(Ports::Text);
  const Loop& inputLoopTransform = ctx.readLoop(Ports::Transform);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const std::string text = valueAtLoopIndex(inputLoopText, loopIndex);
    const enum Transform transform = static_cast<enum Transform>(
        static_cast<Integer>(valueAtLoopIndex(inputLoopTransform, loopIndex)));

    switch (transform) {
      case Transform::Lowercase:
        outputLoop.emplace_back(unicode::lowercase(text));
        break;
      case Transform::Capitalize:
        outputLoop.emplace_back(unicode::capitalize(text));
        break;
      case Transform::Uppercase:
      default:
        outputLoop.emplace_back(unicode::uppercase(text));
        break;
    }
  }

  ctx.writeLoop(Ports::Result, std::move(outputLoop));
}
} // namespace diamond::engine
