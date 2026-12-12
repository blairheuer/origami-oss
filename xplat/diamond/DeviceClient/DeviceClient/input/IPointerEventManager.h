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

#include <diamond/foundation/IRenderInteractionInfoGetter.h>
#include <diamond/foundation/touch.h>

namespace diamond::client::input {
class IPointerEventManager {
 public:
  // Dequeue the touch input buffer queue, and returns the touches that was
  // dequeued
  virtual ~IPointerEventManager() = default;
  virtual std::optional<std::vector<engine::Touch>> dequeueNextTouches() = 0;
  virtual void onRenderStateChange(
      std::shared_ptr<engine::IRenderInteractionInfoGetter> renderInfoGetter);

 protected:
  std::shared_ptr<engine::IRenderInteractionInfoGetter> renderStateInspector_;
  diamond::engine::Touch touchForHitLayers_(
      const std::vector<diamond::engine::PatchIndexPath>& hitLayerPaths,
      const diamond::engine::ID touchID,
      const diamond::engine::FloatVec2& touchPosition,
      const diamond::engine::Float force,
      const diamond::engine::MouseButton mouseButton =
          diamond::engine::MouseButton::Left) const;
};
} // namespace diamond::client::input
