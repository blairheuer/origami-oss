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

#include "MotionManagerImpl.h"

namespace diamond::client::motion::apple {
MotionManagerImpl::MotionManagerImpl()
{
  motionManager_ = [DRMotionManager new];
}

bool MotionManagerImpl::shouldCapture() const
{
  return motionManager_.shouldCapture;
}

void MotionManagerImpl::setShouldCapture(const bool shouldCapture)
{
  motionManager_.shouldCapture = shouldCapture;
}

std::optional<diamond::engine::RendererMotionInfo> MotionManagerImpl::motionInfo() const
{
  return [motionManager_ motionInfo];
}
} // namespace diamond::client::motion::apple
