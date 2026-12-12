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

#include <DeviceClient/motion/IHeadphoneMotionManager.h>
#include <Renderer/DRHeadphoneMotionManager.h>

namespace diamond::client::motion::apple {
class HeadphoneMotionManagerImpl final : public IHeadphoneMotionManager {
public:
  explicit HeadphoneMotionManagerImpl();
  bool shouldCapture() const override;
  void setShouldCapture(const bool shouldCapture) override;
  bool headphonesConnected() const override;
  void setHeadphonesConnected(const bool headphonesConnected) override;
  diamond::engine::RendererMotionInfo motionInfo() const override;

private:
  DRHeadphoneMotionManager *headphoneMotionManager_;
};
} // namespace diamond::client::motion::apple
