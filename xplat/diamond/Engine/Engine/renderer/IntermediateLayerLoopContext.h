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

#pragma once

#include <diamond/foundation/LoopDefs.h>

namespace diamond::engine::renderer {
/// Helper class to track pairs of index/count.
struct IntermediateLayerLoopContext final {
  LoopIndex index = 0;
  LoopCount count = 1;

  IntermediateLayerLoopContext(const LoopIndex index, const LoopCount count);
  IntermediateLayerLoopContext(
      const LoopIndex iteration,
      const LoopCount iterations,
      const IntermediateLayerLoopContext& parentLoopContext);
  ~IntermediateLayerLoopContext() = default;

  bool operator==(const IntermediateLayerLoopContext& other) const;
};

/// Returns the default loop context.
const IntermediateLayerLoopContext& defaultIntermediateLayerLoopContext(void);
} // namespace diamond::engine::renderer
