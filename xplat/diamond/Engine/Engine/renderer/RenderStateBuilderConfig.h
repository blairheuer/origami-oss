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

#include <diamond/foundation/types.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
struct RenderStateBuilderConfig final {
  FloatVec2 containerSize = {0., 0.};
  bool containerHasLayout = false;
  Float screenScale = 1.;
  bool shouldRenderDisabledArtboards = false;
  // Layers laid out even when disabled, for measuring them (see
  // Engine::layOutOnce). Null or empty for none.
  const folly::F14FastSet<PatchID>* forceEnabledLayerIDs = nullptr;
  bool isPrimaryEvaluator = false;
  // When true, layers that are fully occluded by opaque layers in front
  // will be marked for culling. This should be enabled for Viewer rendering
  // (isPrimaryEvaluator=true) and disabled for Canvas rendering where layers
  // need to remain selectable.
  bool enableOcclusionCulling = false;
};
} // namespace diamond::engine
