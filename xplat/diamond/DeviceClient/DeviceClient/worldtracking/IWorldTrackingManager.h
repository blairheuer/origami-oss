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

#include <diamond/foundation/world_tracking_info_generated.h>

#include <DeviceClient/worldtracking/IWorldTrackingManagerDelegate.h>

#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace diamond::media {
class DRPixelBuffer;
class VideoBuffImage;
} // namespace diamond::media

namespace diamond::client::worldtracking {

/// Interface for platform-specific World Tracking (AR) implementations.
///
/// This is currently only implemented on iOS with ARKit. We will add support
/// for Android later if needed.
///
/// Implementations should process world tracking requests (3D world positions)
/// from the Engine and provide responses with 2D projected screen points and
/// the current device metadata. It should also provide each camera frame's
/// pixelBuffer for the Renderer to draw.
class IWorldTrackingManager
    : public std::enable_shared_from_this<IWorldTrackingManager> {
 public:
  virtual ~IWorldTrackingManager() = default;

  virtual void processRequests(
      const std::vector<diamond::engine::WorldTrackingRequest>& requests) = 0;

  virtual std::vector<diamond::engine::WorldTrackingResponse> getResponses()
      const = 0;

  virtual std::shared_ptr<diamond::media::VideoBuffImage> videoBuffImage() = 0;

  virtual void setViewportSize(float width, float height) = 0;

  virtual void reset() = 0;

  virtual void setWorldTrackingDelegate(
      std::weak_ptr<IWorldTrackingManagerDelegate> delegate) {
    worldTrackingDelegate_ = std::move(delegate);
  }

 protected:
  std::weak_ptr<IWorldTrackingManagerDelegate> worldTrackingDelegate_;
};

} // namespace diamond::client::worldtracking
