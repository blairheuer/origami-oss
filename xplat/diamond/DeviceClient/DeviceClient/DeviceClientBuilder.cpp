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

#include "DeviceClientBuilder.h"

namespace diamond::client {
using namespace diamond::client::audio;

void DeviceClientBuilder::setLocationManager(
    std::shared_ptr<ILocationManager> locationManager) {
  locationManager_ = locationManager;
}

void DeviceClientBuilder::setSoundManager(
    std::shared_ptr<ISoundManager> soundManager) {
  soundManager_ = std::move(soundManager);
}

void DeviceClientBuilder::setEnableMediaPlaybackAndCapture(const bool enabled) {
  enableMediaPlaybackAndCapture_ = enabled;
}

void DeviceClientBuilder::setMotionManager(
    std::shared_ptr<motion::IMotionManager> motionManager) {
  motionManager_ = std::move(motionManager);
}

void DeviceClientBuilder::setHeadphoneMotionManager(
    std::shared_ptr<motion::IHeadphoneMotionManager> headphoneMotionManager) {
  headphoneMotionManager_ = std::move(headphoneMotionManager);
}

void DeviceClientBuilder::setWorldTrackingManager(
    std::shared_ptr<worldtracking::IWorldTrackingManager>
        worldTrackingManager) {
  worldTrackingManager_ = std::move(worldTrackingManager);
}

void DeviceClientBuilder::setTextInputManager(
    std::shared_ptr<text::ITextInputManager> textInputManager) {
  textInputManager_ = std::move(textInputManager);
}

void DeviceClientBuilder::setPhotoLibraryManager(
    std::shared_ptr<photolibrary::IPhotoLibraryManager> photoLibraryManager) {
  photoLibraryManager_ = std::move(photoLibraryManager);
}

void DeviceClientBuilder::setPointerEventManager(
    std::shared_ptr<input::IPointerEventManager> pointerEventManager) {
  pointerEventManager_ = std::move(pointerEventManager);
}

void DeviceClientBuilder::setKeyEventManager(
    std::shared_ptr<input::IKeyEventManager> keyEventManager) {
  keyEventManager_ = std::move(keyEventManager);
}

void DeviceClientBuilder::setDataChannelManager(
    std::shared_ptr<dataChannel::DataChannelManager> dataChannelManager) {
  dataChannelManager_ = std::move(dataChannelManager);
}

void DeviceClientBuilder::setBluetoothManager(
    std::shared_ptr<bluetooth::IBTManager> btManager) {
  btManager_ = std::move(btManager);
}

void DeviceClientBuilder::setTTSManager(
    std::shared_ptr<tts::ITTSManager> ttsManager) {
  ttsManager_ = std::move(ttsManager);
}

std::shared_ptr<DeviceClient> DeviceClientBuilder::build() {
  auto deviceClient = std::make_shared<DeviceClient>(
      enableMediaPlaybackAndCapture_,
      locationManager_,
      soundManager_,
      motionManager_,
      headphoneMotionManager_,
      worldTrackingManager_,
      textInputManager_,
      photoLibraryManager_,
      pointerEventManager_,
      keyEventManager_,
      dataChannelManager_,
      btManager_,
      ttsManager_);
  if (dataChannelManager_) {
    dataChannelManager_->setFBGraphAccessTokenProvider(deviceClient);
  }
  return deviceClient;
}
} // namespace diamond::client
