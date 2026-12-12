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

#include <DeviceClient/DeviceClient.h>

namespace diamond::client {
class DeviceClientBuilder {
 public:
  void setEnableMediaPlaybackAndCapture(const bool enabled);
  void setLocationManager(std::shared_ptr<ILocationManager> locationManager);
  void setSoundManager(std::shared_ptr<audio::ISoundManager> soundManager);
  void setMotionManager(std::shared_ptr<motion::IMotionManager> motionManager);
  void setHeadphoneMotionManager(
      std::shared_ptr<motion::IHeadphoneMotionManager> headphoneMotionManager);
  void setWorldTrackingManager(
      std::shared_ptr<worldtracking::IWorldTrackingManager>
          worldTrackingManager);
  void setTextInputManager(
      std::shared_ptr<text::ITextInputManager> textInputManager);
  void setPhotoLibraryManager(
      std::shared_ptr<photolibrary::IPhotoLibraryManager> photoLibraryManager);
  void setPointerEventManager(
      std::shared_ptr<input::IPointerEventManager> pointerManager);
  void setKeyEventManager(
      std::shared_ptr<input::IKeyEventManager> keyEventManager);
  void setDataChannelManager(
      std::shared_ptr<dataChannel::DataChannelManager> dataChannelManager);
  void setBluetoothManager(std::shared_ptr<bluetooth::IBTManager>);
  void setTTSManager(std::shared_ptr<tts::ITTSManager> ttsManager);

  std::shared_ptr<DeviceClient> build();

 private:
  bool enableMediaPlaybackAndCapture_;
  std::shared_ptr<ILocationManager> locationManager_;
  std::shared_ptr<audio::ISoundManager> soundManager_;
  std::shared_ptr<motion::IMotionManager> motionManager_;
  std::shared_ptr<motion::IHeadphoneMotionManager> headphoneMotionManager_;
  std::shared_ptr<worldtracking::IWorldTrackingManager> worldTrackingManager_;
  std::shared_ptr<text::ITextInputManager> textInputManager_;
  std::shared_ptr<photolibrary::IPhotoLibraryManager> photoLibraryManager_;
  std::shared_ptr<input::IPointerEventManager> pointerEventManager_;
  std::shared_ptr<input::IKeyEventManager> keyEventManager_;
  std::shared_ptr<dataChannel::DataChannelManager> dataChannelManager_;
  std::shared_ptr<bluetooth::IBTManager> btManager_;
  std::shared_ptr<tts::ITTSManager> ttsManager_;
};
} // namespace diamond::client
