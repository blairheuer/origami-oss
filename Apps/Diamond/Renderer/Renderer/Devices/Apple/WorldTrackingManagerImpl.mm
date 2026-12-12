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

#include "WorldTrackingManagerImpl.h"

#import <Renderer/DRWorldTrackingManager.h>

namespace diamond::client::worldtracking::apple {
WorldTrackingManagerImpl::WorldTrackingManagerImpl()
{
  worldTrackingManager_ = [[DRWorldTrackingManager alloc] init];
}

WorldTrackingManagerImpl::~WorldTrackingManagerImpl()
{
  worldTrackingManager_ = nil;
}

void WorldTrackingManagerImpl::reset()
{
  [worldTrackingManager_ reset];
}

void WorldTrackingManagerImpl::processRequests(const std::vector<diamond::engine::WorldTrackingRequest> &requests)
{
  [worldTrackingManager_ processRequests:requests];
}

std::vector<diamond::engine::WorldTrackingResponse> WorldTrackingManagerImpl::getResponses() const
{
  return [worldTrackingManager_ getResponses];
}

std::shared_ptr<diamond::media::VideoBuffImage> WorldTrackingManagerImpl::videoBuffImage()
{
  return [worldTrackingManager_ videoBuffImage];
}

void WorldTrackingManagerImpl::setViewportSize(float width, float height)
{
  worldTrackingManager_.viewportSize = CGSizeMake(width, height);
}

void WorldTrackingManagerImpl::setWorldTrackingDelegate(std::weak_ptr<IWorldTrackingManagerDelegate> delegate)
{
  IWorldTrackingManager::setWorldTrackingDelegate(std::move(delegate));
  [worldTrackingManager_ setCppWorldTrackingDelegate:worldTrackingDelegate_];
}
} // namespace diamond::client::worldtracking::apple
