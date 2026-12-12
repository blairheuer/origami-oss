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
/**
 Interface that classes can conform to to provide a RenderState's root layer
 path and a RenderLayer from a PatchIndexPath in different ways. Currently used
 by IPatchEvaluationContext and RenderState.
 */
struct IRenderLayerInfoGetter {
 public:
  [[nodiscard]] virtual const PatchIndexPath& getRootLayerPath(void) const = 0;
  [[nodiscard]] virtual const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const = 0;
  virtual ~IRenderLayerInfoGetter() = default;
};
} // namespace diamond::engine
