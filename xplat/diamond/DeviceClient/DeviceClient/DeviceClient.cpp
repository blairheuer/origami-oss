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

#include "DeviceClient.h"
#include <DeviceClient/audio/ISoundManager.h>
#include <diamond/Bluetooth/IBTManager.h>
#include <diamond/utils/xlog.h>

#define LOG_TAG "DeviceClient"
#define ENABLE_DLOG 0

namespace diamond::client {
using namespace diamond::client::audio;

DeviceClient::DeviceClient(
    const bool enableMediaPlaybackAndCapture,
    std::shared_ptr<ILocationManager> locationManager,
    std::shared_ptr<ISoundManager> soundManager,
    std::shared_ptr<motion::IMotionManager> motionManager,
    std::shared_ptr<motion::IHeadphoneMotionManager> headphoneMotionManager,
    std::shared_ptr<worldtracking::IWorldTrackingManager> worldTrackingManager,
    std::shared_ptr<text::ITextInputManager> textInputManager,
    std::shared_ptr<photolibrary::IPhotoLibraryManager> photoLibraryManager,
    std::shared_ptr<input::IPointerEventManager> pointerEventManager,
    std::shared_ptr<input::IKeyEventManager> keyEventManager,
    std::shared_ptr<dataChannel::DataChannelManager> dataChannelManager,
    std::shared_ptr<bluetooth::IBTManager> btManager,
    std::shared_ptr<tts::ITTSManager> ttsManager)
    : enableMediaPlaybackAndCapture_(enableMediaPlaybackAndCapture),
      locationManager_(std::move(locationManager)),
      soundManager_(std::move(soundManager)),
      motionManager_(std::move(motionManager)),
      headphoneMotionManager_(std::move(headphoneMotionManager)),
      worldTrackingManager_(std::move(worldTrackingManager)),
      textInputManager_(std::move(textInputManager)),
      photoLibraryManager_(std::move(photoLibraryManager)),
      pointerEventManager_(std::move(pointerEventManager)),
      keyEventManager_(std::move(keyEventManager)),
      dataChannelManager_(std::move(dataChannelManager)),
      btManager_(std::move(btManager)),
      ttsManager_(std::move(ttsManager)),
      audioStreamMutex_() {};

void DeviceClient::setup(void) {
  if (soundManager_) {
    soundManager_->setDelegate(weak_from_this());
  }
}

void DeviceClient::restart(void) {
  // Restart any services here that need to restart when prototype restarts.
  if (dataChannelManager_) {
    dataChannelManager_->restart();
  }
}

const std::shared_ptr<ILocationManager>& DeviceClient::locationManager(
    void) const {
  return locationManager_;
}

const std::shared_ptr<audio::ISoundManager>& DeviceClient::soundManager(
    void) const {
  return soundManager_;
}

const std::shared_ptr<text::ITextInputManager>& DeviceClient::textInputManager(
    void) const {
  return textInputManager_;
}

const std::shared_ptr<motion::IMotionManager>& DeviceClient::motionManager(
    void) const {
  return motionManager_;
}

const std::shared_ptr<motion::IHeadphoneMotionManager>&
DeviceClient::headphoneMotionManager(void) const {
  return headphoneMotionManager_;
}

const std::shared_ptr<worldtracking::IWorldTrackingManager>&
DeviceClient::worldTrackingManager(void) const {
  return worldTrackingManager_;
}

const std::shared_ptr<photolibrary::IPhotoLibraryManager>&
DeviceClient::photoLibraryManager(void) const {
  return photoLibraryManager_;
}

const diamond::engine::TimedAssetInfoMap& DeviceClient::timedAssetInfos() {
  return timedAssetInfos_;
}

const std::shared_ptr<input::IPointerEventManager>&
DeviceClient::pointerEventManager(void) const {
  return pointerEventManager_;
}

const std::shared_ptr<input::IKeyEventManager>& DeviceClient::keyEventManager(
    void) const {
  return keyEventManager_;
}

const std::shared_ptr<dataChannel::DataChannelManager>&
DeviceClient::dataChannelManager(void) const {
  return dataChannelManager_;
}

const std::shared_ptr<bluetooth::IBTManager>& DeviceClient::bluetoothManager(
    void) const {
  return btManager_;
}

const std::shared_ptr<tts::ITTSManager>& DeviceClient::ttsManager(void) const {
  return ttsManager_;
}

const diamond::engine::AudioMeteringInfoMap&
DeviceClient::audioMeteringInfos() {
  return audioMeteringInfos_;
}

const diamond::engine::AudioStreamingInfoMap&
DeviceClient::audioStreamingInfos() {
  return audioStreamingInfos_;
}

void DeviceClient::setMediaProvider(
    std::shared_ptr<IMediaProvider> mediaProvider) {
  if (soundManager_) {
    soundManager_->setMediaProvider(mediaProvider);
  }
}

#pragma mark - Update function
void DeviceClient::updateAudioMeterRequests(
    folly::F14FastSet<diamond::engine::PatchIndexPath> audioMeteringRequests) {
  audioMeteringRequests_ = std::move(audioMeteringRequests);
}

void DeviceClient::setEnableMediaPlaybackAndCapture(const bool enable) {
  enableMediaPlaybackAndCapture_ = enable;
}

#pragma mark - Frame processing functions
void DeviceClient::didStartProcessingFrame(void) {
  DLOGD("didStartProcessingFrame");
  // Here we probably want to reset some states, once we have more modules added
  // to C++
}

void DeviceClient::didEndProcessingFrame(void) {
  DLOGD("didEndProcessingFrame");
  swap(timedAssetInfos_, nextTimedAssetInfos_);
  swap(audioMeteringInfos_, nextAudioMeteringInfos_);
  nextTimedAssetInfos_.clear();
  nextAudioMeteringInfos_.clear();
  {
    const std::lock_guard<std::mutex> lock(audioStreamMutex_);
    swap(audioStreamingInfos_, nextAudioStreamingInfos_);
    nextAudioStreamingInfos_.clear();
  }
}

#pragma mark - ISoundManagerDelegate
void DeviceClient::soundManagerWillBeginProcessing() {
  // Do nothing for now
}

bool DeviceClient::soundManagerIsEnabled(void) {
  return enableMediaPlaybackAndCapture_;
}

bool DeviceClient::soundManagerSoundPlayerNeedAudioMetering(
    audio::ISoundPlayer* player) {
  return audioMeteringRequests_.contains(player->getPatchPathIndex());
}

void DeviceClient::soundManagerDidUpdateSoundPlayer(ISoundPlayer* player) {
  // If PatchIndexPath is not empty, send info in new format.
  const auto& patchIndexPath = player->getPatchPathIndex();
  if (!patchIndexPath.empty()) {
    nextTimedAssetInfos_[patchIndexPath] = {
        .duration = player->getDuration(),
        .currentTime = player->getCurrentTime(),
    };
  }
}

void DeviceClient::soundManagerDidEndProcessing() {
  const auto& patchIndexToSoundPlayerMap =
      soundManager_->patchIndexToSoundPlayerMap();
  for (const auto& [path, player] : patchIndexToSoundPlayerMap) {
    auto audioMeteringInfo = player->audioMeteringInfo();
    if (audioMeteringInfo.has_value()) {
      nextAudioMeteringInfos_[path] = audioMeteringInfo.value();
    } else {
      nextAudioMeteringInfos_.erase(path);
    }
  }
}

void DeviceClient::audioStreamInfoReceived(
    const diamond::engine::PatchIndexPath& patchIndexPath,
    engine::AudioStreamingInfo& audioStreamInfo) {
  const std::lock_guard<std::mutex> lock(audioStreamMutex_);
  auto it = nextAudioStreamingInfos_.find(patchIndexPath);
  if (it == nextAudioStreamingInfos_.end() ||
      it->second.format != audioStreamInfo.format) {
    // If we do not already have info for this recorderPath OR we do but the
    // format is different, then just store the info as is.
    nextAudioStreamingInfos_[std::move(patchIndexPath)] =
        std::move(audioStreamInfo);
  } else {
    it->second.rawData.appendWithMove(std::move(audioStreamInfo.rawData));
  }
}

void DeviceClient::lottieTimerDidUpdate(
    diamond::engine::PatchIndexPath layerPath,
    diamond::engine::Float currentTime) {
  nextTimedAssetInfos_[layerPath] = {.currentTime = currentTime};
  DLOGD("lotter timer did update %f", currentTime);
}

void DeviceClient::setFBGraphAccessToken(std::string fbGraphAccessToken) {
  fbGraphAccessToken_ = std::move(fbGraphAccessToken);
}

const std::string& DeviceClient::fbGraphAccessToken(void) const {
  return fbGraphAccessToken_;
}

} // namespace diamond::client
