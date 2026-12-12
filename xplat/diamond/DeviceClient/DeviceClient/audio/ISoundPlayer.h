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

#include <diamond/foundation/audio_metering_info.h>
#include <diamond/foundation/render_sound_generated.h>

namespace diamond::client::audio {
class ISoundPlayer {
 public:
  explicit ISoundPlayer(diamond::engine::PatchIndexPath patchIndexPath);
  const diamond::engine::PatchIndexPath& getPatchPathIndex() const;
  virtual ~ISoundPlayer() = default;
  virtual diamond::engine::ID getResourceId() const = 0;
  virtual double getCurrentTime() const = 0;
  virtual double getDuration() const = 0;
  virtual diamond::engine::FrameNumber getFrameNumber() const = 0;
  virtual std::optional<diamond::engine::AudioMeteringInfo>
  audioMeteringInfo() = 0;
  virtual void updateSoundSettings(
      const engine::SoundSettings& soundSettings,
      const diamond::engine::FrameNumber frame,
      const bool needsAudioMetering,
      const bool enabled,
      const bool resets) = 0;
  virtual void updatePowerLevelInfo(
      float avgPowerLevel,
      float peakPowerLevel) = 0;
  virtual void updateAudioFftInfo(const std::vector<float>& fftData) = 0;

 protected:
  diamond::engine::PatchIndexPath patchIndexPath_;
};
} // namespace diamond::client::audio
