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

#include <vector>

#import <Foundation/Foundation.h>

#include <DeviceClient/worldtracking/IWorldTrackingManagerDelegate.h>
#include <diamond/MediaCore/DRPixelBuffer.h>
#include <diamond/foundation/world_tracking_info_generated.h>

namespace diamond::media {
class VideoBuffImage;
}

NS_ASSUME_NONNULL_BEGIN

/// Manages world tracking for AR functionality in Origami.
/// This class manages an ARSession internally and handles processing of world
/// tracking requests from the Engine, projecting 3D world points to 2D screen
/// coordinates.
@interface DRWorldTrackingManager : NSObject

/// The current viewport size for projection calculations.
@property (nonatomic, assign) CGSize viewportSize;

/// Processes world tracking requests from the engine.
/// Projects 3D world positions to 2D screen coordinates using ARKit.
/// @param requests Vector of world tracking requests to process
- (void)processRequests:(const std::vector<diamond::engine::WorldTrackingRequest> &)requests;

/// Returns the current world tracking responses for all active requests.
/// @return Vector of responses containing projected 2D screen points
- (std::vector<diamond::engine::WorldTrackingResponse>)getResponses;

/// Returns a VideoBuffImage for the current AR frame.
/// @return shared_ptr to VideoBuffImage, or nullptr if no frame is available
- (std::shared_ptr<diamond::media::VideoBuffImage>)videoBuffImage;

/// Sets the C++ delegate for receiving captured image callbacks.
- (void)setCppWorldTrackingDelegate:
  (std::weak_ptr<diamond::client::worldtracking::IWorldTrackingManagerDelegate>)delegate;

/// Called when the prototype is restarted.
- (void)reset;

@end

NS_ASSUME_NONNULL_END
