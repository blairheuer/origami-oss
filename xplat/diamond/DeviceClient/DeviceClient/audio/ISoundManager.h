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

#include <DeviceClient/IMediaProvider.h>
#include <DeviceClient/audio/IHapticPlayer.h>
#include <DeviceClient/audio/ISoundManagerDelegate.h>
#include <diamond/foundation/wire_renderer_generated.h>

namespace diamond::client::audio {
class ISoundManager {
 public:
  virtual ~ISoundManager() {};
  const folly::
      F14FastMap<engine::PatchIndexPath, std::shared_ptr<ISoundPlayer>>&
      patchIndexToSoundPlayerMap();
  void processResponse(
      diamond::engine::WireGetSoundsResponse response,
      diamond::engine::FrameNumber nextFrame,
      bool isRunning,
      bool needsReset);
  void setMediaProvider(
      std::shared_ptr<diamond::client::IMediaProvider> mediaProvider);
  void setDelegate(std::weak_ptr<ISoundManagerDelegate> delegate);
  void audioStreamInfoReceived(
      const engine::PatchIndexPath& patchIndexPath,
      engine::AudioStreamingInfo& audioStreamingInfo);

 private:
  std::weak_ptr<ISoundManagerDelegate> delegate_;
  std::shared_ptr<diamond::client::IMediaProvider> mediaProvider_;
  ISoundPlayer* getOrCreateSoundPlayerForSettings(
      engine::SoundSettings settings);
  void processSoundSettings(
      const std::vector<diamond::engine::SoundSettings>& soundSettings,
      diamond::engine::FrameNumber nextFrame,
      bool isRunning,
      bool needsReset);
  void processHaptics(const diamond::engine::ReadyAndPlayingHaptics& haptics);

 protected:
  folly::F14FastMap<engine::PatchIndexPath, std::shared_ptr<ISoundPlayer>>
      patchIndexToSoundPlayerMap_;
  folly::F14FastMap<engine::PatchIndexPath, std::shared_ptr<IHapticPlayer>>
      patchIndexToHapticPlayerMap_;
  virtual std::shared_ptr<ISoundPlayer> createSoundPlayer(
      const std::optional<std::string>& soundUrl,
      const engine::SoundSettings& settings) = 0;
  virtual std::shared_ptr<IHapticPlayer> createHapticPlayer() = 0;
};
} // namespace diamond::client::audio
