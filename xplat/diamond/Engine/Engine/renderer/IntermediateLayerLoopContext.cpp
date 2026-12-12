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

#include "IntermediateLayerLoopContext.h"

#include <algorithm>

namespace diamond::engine::renderer {
IntermediateLayerLoopContext::IntermediateLayerLoopContext(
    const LoopIndex index,
    const LoopCount count)
    : index(index), count(count) {}

IntermediateLayerLoopContext::IntermediateLayerLoopContext(
    const LoopIndex iteration,
    const LoopCount iterations,
    const IntermediateLayerLoopContext& parentLoopContext)
    : // Sublayers are backwards from what you'd think. Therefore, the loops
      // should expand in opposite order too. That allows you to think of loops
      // as expanding downwards in the layer list.
      index(parentLoopContext.index + (iterations - iteration - 1)),
      count(std::max(iterations, parentLoopContext.count)) {}

bool IntermediateLayerLoopContext::operator==(
    const IntermediateLayerLoopContext& other) const {
  return index == other.index && count == other.count;
}

const IntermediateLayerLoopContext& defaultIntermediateLayerLoopContext(void) {
  static const IntermediateLayerLoopContext defaultLoopContext(0, 1);
  return defaultLoopContext;
}
} // namespace diamond::engine::renderer
