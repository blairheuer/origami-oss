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

#import <TargetConditionals.h>

#if TARGET_OS_OSX

#import <map>

#include <DeviceClient/input/IPointerEventManager.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/touch.h>
#include <diamond/foundation/types.h>

namespace diamond::client::apple {
/// Class that inherits from IPointerEventManager and is responsible for sending the mouse clicks information to the deviceClient. This class is purely an implementation meant for MacOS.
class MouseEventManager : public diamond::client::input::IPointerEventManager {
public:
  ~MouseEventManager() override = default;
  std::optional<std::vector<diamond::engine::Touch>> dequeueNextTouches() override;
  void mouseDown(const diamond::engine::FloatVec2 &position,
                 const diamond::engine::Float force,
                 const diamond::engine::MouseButton mouseButton);
  void mouseDragged(const diamond::engine::FloatVec2 &position,
                    const diamond::engine::Float force,
                    const diamond::engine::MouseButton mouseButton);

  void mouseUp(const diamond::engine::FloatVec2 &position,
               const diamond::engine::Float force,
               const diamond::engine::MouseButton mouseButton);

  /// If the renderer has an offset we also need to account for this on the pointer event manager.
  void setOffset(const diamond::engine::Point &offset);

  /// If the renderer has some scaling applied it has to be accounted by the pointer event manager too.
  void setZoomScale(const diamond::engine::Float zoomScale);

private:
  std::queue<std::vector<diamond::engine::Touch>> touchEventInputBuffer_;
  engine::Float scaleFactor_ {1.0};
  engine::Point offset_ {engine::PointZero};
  folly::F14FastMap<diamond::engine::ID, std::vector<diamond::engine::PatchIndexPath>> currentTouchesHitLayers_;
  void updateMouseDownPosition_(const diamond::engine::FloatVec2 &position,
                                const diamond::engine::Float force,
                                const diamond::engine::MouseButton mouseButton);
  engine::Point translateMousePoint_(const diamond::engine::FloatVec2 &position);
};
} // namespace diamond::client::apple

#endif
