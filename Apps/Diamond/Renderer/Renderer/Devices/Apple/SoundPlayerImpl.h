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

#include <DeviceClient/audio/ISoundPlayer.h>
#include <Renderer/DRAudioPlayer.h>

namespace diamond::client::audio::apple {
class SoundPlayerImpl : public ISoundPlayer {
public:
  SoundPlayerImpl(const std::optional<std::string> &url,
                  diamond::engine::ID resourceId,
                  diamond::engine::PatchIndexPath patchIndexPath);
  ~SoundPlayerImpl() override = default;
  diamond::engine::ID getResourceId() const override;
  double getCurrentTime() const override;
  double getDuration() const override;
  std::optional<diamond::engine::AudioMeteringInfo> audioMeteringInfo() override;
  diamond::engine::FrameNumber getFrameNumber() const override;
  void updateSoundSettings(const engine::SoundSettings &soundSettings,
                           const diamond::engine::FrameNumber frame,
                           const bool needsAudioMetering,
                           const bool enabled,
                           const bool resets) override;

  // These are android specific and not implemented for iOS/MacOS
  void updatePowerLevelInfo(float avgPowerLevel, float peakPowerLevel) override;
  void updateAudioFftInfo(const std::vector<float> &fftData) override;

private:
  DRAudioPlayer *audioPlayer_;
};
} // namespace diamond::client::apple
