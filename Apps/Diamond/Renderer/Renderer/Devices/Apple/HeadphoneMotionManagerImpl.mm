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

#include "HeadphoneMotionManagerImpl.h"

namespace diamond::client::motion::apple {
HeadphoneMotionManagerImpl::HeadphoneMotionManagerImpl()
{
  headphoneMotionManager_ = [DRHeadphoneMotionManager new];
}

bool HeadphoneMotionManagerImpl::shouldCapture() const
{
  return headphoneMotionManager_.shouldCapture;
}

void HeadphoneMotionManagerImpl::setShouldCapture(const bool shouldCapture)
{
  headphoneMotionManager_.shouldCapture = shouldCapture;
}

bool HeadphoneMotionManagerImpl::headphonesConnected() const
{
  return headphoneMotionManager_.headphonesConnected;
}

void HeadphoneMotionManagerImpl::setHeadphonesConnected(const bool headphonesConnected)
{
  headphoneMotionManager_.headphonesConnected = headphonesConnected;
}

diamond::engine::RendererMotionInfo HeadphoneMotionManagerImpl::motionInfo() const
{
  return [headphoneMotionManager_ motionInfo];
}
} // namespace diamond::client::motion::apple
