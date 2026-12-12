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

#include "VirtualTouchUtils.h"

#include <diamond/core/map.h>
#include <diamond/foundation/render_layer_utils.h>
#include <diamond/foundation/touch.h>
#include "../evaluator/IPatchEvaluationContext.h"

namespace diamond::engine {
Touch generateVirtualTouch(
    IPatchEvaluationContext& ctx,
    const ID touchID,
    const FloatVec2& position,
    const Float force,
    const MouseButton mouseButton) {
  // NOTE: This logic is mirrored in DRAbstractTouch.

  const auto hitLayerPaths = computeHitLayersAtPoint(
      position,
      HitLayerType::Interactive,
      ctx.rootRenderLayerHierarchy(),
      ctx.getLayerMustCheckIfValid(ctx.getRootLayerPath()),
      ctx);

  // If we do not hit anything, then return an empty hit at the location.
  if (hitLayerPaths.empty()) {
    return (Touch){
        .identifier = touchID,
        .location = position,
        .force = force,
        .layerLocation = position,
        .ancestorTouches = {},
        .mouseButton = mouseButton,
        .layerPath = emptyPatchIndexPath(),
    };
  }

  // The first layer is the one we hit.
  const auto& hitLayerPath = hitLayerPaths.front();

  // The rest, if any, are ancestors.
  diamond::map<ID, Touch> ancestorTouches;
  if (hitLayerPaths.size() > 1) {
    for (size_t idx = 1; idx < hitLayerPaths.size(); ++idx) {
      const auto& ancestorLayerPath = hitLayerPaths.at(idx);

      const auto ancestorLocation =
          convertPointToLayerPath(position, ancestorLayerPath, ctx, false);

      ancestorTouches[ancestorLayerPath.legacyPatchID()] = (Touch){
          .identifier = touchID,
          .location = position,
          .force = force,
          .layerLocation = ancestorLocation,
          .ancestorTouches = {},
          .mouseButton = mouseButton,
          .layerPath = ancestorLayerPath,
      };
    }
  }

  const auto hitLocation =
      convertPointToLayerPath(position, hitLayerPath, ctx, false);

  return (Touch){
      .identifier = touchID,
      .location = position,
      .force = force,
      .layerLocation = hitLocation,
      .ancestorTouches = std::move(ancestorTouches),
      .mouseButton = mouseButton,
      .layerPath = hitLayerPath,
  };
}
} // namespace diamond::engine
