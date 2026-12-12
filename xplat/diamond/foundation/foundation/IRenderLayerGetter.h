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

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/render_layer.h>

namespace diamond::engine {
struct IRenderLayerGetter {
 public:
  [[nodiscard]] virtual const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const = 0;

  // Searches a layer with a legacy PatchID and legacy loop index.
  [[nodiscard]] virtual const RenderLayer& getLayerMustCheckIfValid(
      const PatchID legacyPatchID,
      const LoopIndex loopIndex) const = 0;
  virtual ~IRenderLayerGetter() = default;
};
} // namespace diamond::engine
