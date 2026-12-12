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

#include "SoundPlayerImpl.h"

#include <Foundation/Foundation.h>

namespace diamond::client::audio::apple {
SoundPlayerImpl::SoundPlayerImpl(const std::optional<std::string> &url,
                                 diamond::engine::ID resourceId,
                                 diamond::engine::PatchIndexPath patchIndexPath)
  : ISoundPlayer(std::move(patchIndexPath))
{
  NSString *urlString = [NSString stringWithCString:url.has_value() ? url.value().c_str() : ""
                                           encoding:NSUTF8StringEncoding];
  NSURL *soundUrl = [NSURL URLWithString:urlString relativeToURL:nil];
  audioPlayer_ = [[DRAudioPlayer alloc] initWithResourceId:resourceId soundURL:soundUrl];
}

diamond::engine::ID SoundPlayerImpl::getResourceId() const
{
  return [audioPlayer_ resourceIdentifier];
}

double SoundPlayerImpl::getCurrentTime() const
{
  return [audioPlayer_ currentTime];
}

double SoundPlayerImpl::getDuration() const
{
  return [audioPlayer_ duration];
}

diamond::engine::FrameNumber SoundPlayerImpl::getFrameNumber() const
{
  return [audioPlayer_ updatedFrameNumber];
}

std::optional<diamond::engine::AudioMeteringInfo> SoundPlayerImpl::audioMeteringInfo()
{
  return [audioPlayer_ audioMeteringInfo];
}

void SoundPlayerImpl::updateSoundSettings(const engine::SoundSettings &soundSettings,
                                          const diamond::engine::FrameNumber frame,
                                          const bool needsAudioMetering,
                                          const bool enabled,
                                          const bool resets)
{
  [audioPlayer_ updateSoundSettings:soundSettings
                            enabled:enabled
                    withFrameNumber:frame
                 needsAudioMetering:needsAudioMetering
                              reset:resets];
}

// These are android only methods, so they are no-ops on Apple.
void SoundPlayerImpl::updatePowerLevelInfo(float avgPowerLevel, float peakPowerLevel) { }

void SoundPlayerImpl::updateAudioFftInfo(const std::vector<float> &fftData) { }
} // namespace diamond::client::audio::apple
