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
#include <DeviceClient/audio/IHapticPlayer.h>
#include <Renderer/DRHapticPlayer.h>

namespace diamond::client::audio::apple {
class HapticPlayerImpl final : public IHapticPlayer {
public:
  explicit HapticPlayerImpl();
  void setHapticType(const diamond::engine::HapticType type) override;
  void setCustomPattern(diamond::engine::Unstructured customPattern) override;
  void playWithFrameNumber(diamond::engine::FrameNumber frameNumber) override;
  diamond::engine::FrameNumber lastPlayFrameNumber() const override;

private:
  DRHapticPlayer *_player;
};
}
