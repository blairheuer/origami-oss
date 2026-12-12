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

#include "ISoundManager.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/utils/xlog.h>
#include <folly/MapUtil.h>

#define LOG_TAG "ISoundManager"
#define ENABLE_DLOG 1

namespace diamond::client::audio {
void ISoundManager::setMediaProvider(
    std::shared_ptr<diamond::client::IMediaProvider> mediaProvider) {
  mediaProvider_ = std::move(mediaProvider);
}

void ISoundManager::setDelegate(std::weak_ptr<ISoundManagerDelegate> delegate) {
  delegate_ = std::move(delegate);
}

const folly::
    F14FastMap<diamond::engine::PatchIndexPath, std::shared_ptr<ISoundPlayer>>&
    ISoundManager::patchIndexToSoundPlayerMap(void) {
  return patchIndexToSoundPlayerMap_;
}

void ISoundManager::processResponse(
    diamond::engine::WireGetSoundsResponse response,
    diamond::engine::FrameNumber nextFrame,
    bool isRunning,
    bool needsReset) {
  if (needsReset) {
    patchIndexToHapticPlayerMap_.clear();
  }

  auto const aDelegate = delegate_.lock();
  bool isEnabled = true;
  if (aDelegate) {
    aDelegate->soundManagerWillBeginProcessing();
    isEnabled = aDelegate->soundManagerIsEnabled();
  }

  if (isEnabled) {
    this->processSoundSettings(
        response.sounds.settings, nextFrame, isRunning, needsReset);
    this->processHaptics(response.haptics);
  } else {
    patchIndexToSoundPlayerMap_.clear();
    patchIndexToHapticPlayerMap_.clear();
  }

  if (aDelegate) {
    aDelegate->soundManagerDidEndProcessing();
  }
}

void ISoundManager::processHaptics(
    const diamond::engine::ReadyAndPlayingHaptics& haptics) {
  for (const auto& haptic : haptics) {
    // We need the key to be unique for each loop of each haptic player, so we
    // use DEPatchIndexPathModel derived from the setting's unique path.
    auto player = patchIndexToHapticPlayerMap_[haptic.playerPath];
    if (!player) {
      player = this->createHapticPlayer();
      if (!player) {
        DEReportMustFix("Haptic player failed to  create or find it");
        continue;
      }
      patchIndexToHapticPlayerMap_[haptic.playerPath] = player;
    }

    player->setHapticType(haptic.type);
    player->setCustomPattern(haptic.customPattern);

    if (haptic.lastPlayFrameNumber > player->lastPlayFrameNumber()) {
      // Update with the frame number from the haptic info instead of the
      // current frame since that is what we will compare against and they could
      // be off.
      player->playWithFrameNumber(haptic.lastPlayFrameNumber);
    }
  }
}

void ISoundManager::processSoundSettings(
    const std::vector<diamond::engine::SoundSettings>& soundSettings,
    diamond::engine::FrameNumber nextFrame,
    bool isRunning,
    bool needsReset) {
  auto const aDelegate = delegate_.lock();
  // Update/create players for all currently running sounds.
  for (const auto& settings : soundSettings) {
    auto player = this->getOrCreateSoundPlayerForSettings(settings);
    if (player) {
      bool needsAudioMetering = false;
      if (aDelegate) {
        needsAudioMetering =
            aDelegate->soundManagerSoundPlayerNeedAudioMetering(player);
      }

      player->updateSoundSettings(
          settings, nextFrame, needsAudioMetering, isRunning, needsReset);

      if (aDelegate) {
        aDelegate->soundManagerDidUpdateSoundPlayer(player);
      }
    } else if (mediaProvider_) {
      mediaProvider_->requestNeedsResource(settings.sound);
    }
  }

  // Remove any players that were not updated this frame.
  if (!patchIndexToSoundPlayerMap_.empty()) {
    for (auto it = patchIndexToSoundPlayerMap_.begin();
         it != patchIndexToSoundPlayerMap_.end();) {
      auto player = it->second.get();
      if (player->getFrameNumber() != nextFrame) {
        it = patchIndexToSoundPlayerMap_.erase(it);
      } else {
        it++;
      }
    }
  }
}

ISoundPlayer* ISoundManager::getOrCreateSoundPlayerForSettings(
    engine::SoundSettings settings) {
  static std::shared_ptr<ISoundPlayer> nullInstance = nullptr;
  if (mediaProvider_ == nullptr) {
    return nullptr;
  }

  std::optional<std::string> url;
  if (settings.type == engine::SoundPlaybackType::SOUND_RESOURCE) {
    url = mediaProvider_->getUrlForResource(settings.sound);

    if (!url.has_value() || url.value().empty()) {
      return nullptr;
    }
  } else if (settings.type != engine::SoundPlaybackType::RAW_DATA) {
    DLOGWTF("Unsupported sound playback type %d", settings.type)
    return nullptr;
  }

  auto player = folly::get_ref_default(
      patchIndexToSoundPlayerMap_, settings.playerPath, nullInstance);
  if (player && player->getResourceId() != settings.sound) {
    patchIndexToSoundPlayerMap_.erase(settings.playerPath);
    player = nullInstance;
  }

  // If no player, then create one.
  if (!player) {
    player = this->createSoundPlayer(url, settings);
    patchIndexToSoundPlayerMap_[settings.playerPath] = player;
  }

  return player.get();
}

void ISoundManager::audioStreamInfoReceived(
    const engine::PatchIndexPath& patchIndexPath,
    engine::AudioStreamingInfo& audioStreamingInfo) {
  auto const aDelegate = delegate_.lock();
  if (aDelegate) {
    aDelegate->audioStreamInfoReceived(patchIndexPath, audioStreamingInfo);
  }
}
} // namespace diamond::client::audio
