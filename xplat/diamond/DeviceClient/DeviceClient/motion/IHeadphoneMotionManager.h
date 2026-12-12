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

#include <diamond/foundation/renderer_motion.h>

namespace diamond::client::motion {
class IHeadphoneMotionManager
    : public std::enable_shared_from_this<IHeadphoneMotionManager> {
 public:
  virtual bool shouldCapture() const = 0;
  virtual void setShouldCapture(const bool shouldCapture) = 0;
  virtual bool headphonesConnected() const = 0;
  virtual void setHeadphonesConnected(const bool headphonesConnected) = 0;
  virtual diamond::engine::RendererMotionInfo motionInfo() const = 0;
  virtual ~IHeadphoneMotionManager() = default;
};
} // namespace diamond::client::motion
