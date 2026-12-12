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

#import "DRWorldTrackingManager.h"

@implementation DRWorldTrackingManager

// World tracking is not part of the open-source build, so no-op for all methods.

@synthesize viewportSize = _viewportSize;

- (void)setCppWorldTrackingDelegate:
  (std::weak_ptr<diamond::client::worldtracking::IWorldTrackingManagerDelegate>)delegate
{
}

- (void)processRequests:(const std::vector<diamond::engine::WorldTrackingRequest> &)requests
{
}

- (std::vector<diamond::engine::WorldTrackingResponse>)getResponses
{
  return {};
}

- (std::shared_ptr<diamond::media::VideoBuffImage>)videoBuffImage
{
  return nullptr;
}

- (void)reset
{
}

@end
