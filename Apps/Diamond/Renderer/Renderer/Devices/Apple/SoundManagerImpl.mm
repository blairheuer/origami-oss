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

#include <EngineTypeAdapter/objc_interop.h>
#include <Renderer/HapticPlayerImpl.h>
#include <Renderer/SoundManagerImpl.h>
#include <Renderer/SoundPlayerImpl.h>

namespace diamond::client::audio {
using namespace diamond::client::audio::apple;

std::shared_ptr<ISoundPlayer> SoundManagerImpl::createSoundPlayer(const std::optional<std::string> &soundUrl,
                                                                  const engine::SoundSettings &settings)
{
  return std::make_shared<SoundPlayerImpl>(soundUrl, settings.sound, settings.playerPath);
}

std::shared_ptr<IHapticPlayer> SoundManagerImpl::createHapticPlayer()
{
  return std::make_shared<HapticPlayerImpl>();
}
} // namespace diamond::client::apple
