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

namespace diamond::client::audio {
class ISoundManagerDelegate {
 public:
  virtual void soundManagerWillBeginProcessing() = 0;
  virtual bool soundManagerSoundPlayerNeedAudioMetering(
      ISoundPlayer* player) = 0;
  virtual void soundManagerDidUpdateSoundPlayer(ISoundPlayer* player) = 0;
  virtual bool soundManagerIsEnabled() = 0;
  virtual void soundManagerDidEndProcessing() = 0;
  virtual void audioStreamInfoReceived(
      const diamond::engine::PatchIndexPath& patchIndexPath,
      engine::AudioStreamingInfo& audioStreamInfo) = 0;
};
} // namespace diamond::client::audio
