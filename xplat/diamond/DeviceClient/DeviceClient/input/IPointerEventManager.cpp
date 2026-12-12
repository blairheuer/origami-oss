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

#include "IPointerEventManager.h"

namespace diamond::client::input {
using namespace diamond::engine;
void IPointerEventManager::onRenderStateChange(
    std::shared_ptr<engine::IRenderInteractionInfoGetter>
        renderStateInspector) {
  renderStateInspector_ = std::move(renderStateInspector);
}

diamond::engine::Touch IPointerEventManager::touchForHitLayers_(
    const std::vector<diamond::engine::PatchIndexPath>& hitLayerPaths,
    const diamond::engine::ID touchID,
    const diamond::engine::FloatVec2& touchPosition,
    const diamond::engine::Float force,
    const diamond::engine::MouseButton mouseButton) const {
  static constexpr Point relativeTo = {0.5, 0.5};

  // Getting the converted touch position from engine coordinate system
  auto engineTouchPosition = renderStateInspector_->convertPointFromLayerPath(
      touchPosition, diamond::engine::emptyPatchIndexPath(), relativeTo);

  const auto& layerPatchIndexPath = (!hitLayerPaths.empty())
      ? hitLayerPaths.front()
      : diamond::engine::emptyPatchIndexPath();

  // Converting the touch position to the hit layer position in the engine
  // coordinate system
  auto engineLayerHitPosition =
      renderStateInspector_->convertPointFromLayerPath(
          touchPosition, layerPatchIndexPath, relativeTo);

  // The first layer is the one we hit, and the remaining layers are
  // ancestors. Here we process the ancestor touches only
  diamond::map<ID, Touch> ancestorTouches;
  if (hitLayerPaths.size() > 1) {
    // Has ancestors
    for (size_t idx = 1; idx < hitLayerPaths.size(); ++idx) {
      const auto& ancestorLayerPath = hitLayerPaths.at(idx);

      const auto ancestorLocation =
          renderStateInspector_->convertPointFromLayerPath(
              touchPosition, ancestorLayerPath, relativeTo);

      ancestorTouches[ancestorLayerPath.legacyPatchID()] = (Touch){
          .identifier = touchID,
          .location = engineTouchPosition,
          .force = force,
          .layerLocation = ancestorLocation,
          .ancestorTouches = {},
          .mouseButton = mouseButton,
          .layerPath = ancestorLayerPath,
      };
    }
  }

  return (Touch){.identifier = touchID,
                 .location = engineTouchPosition,
                 .force = force,
                 .layerLocation = engineLayerHitPosition,
                 .ancestorTouches = std::move(ancestorTouches),
                 .mouseButton = mouseButton,
                 .layerPath = layerPatchIndexPath};
}
} // namespace diamond::client::input
