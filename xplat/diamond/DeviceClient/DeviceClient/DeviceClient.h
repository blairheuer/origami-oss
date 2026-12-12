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
#include <DeviceClient/audio/ISoundManagerDelegate.h>
#include <DeviceClient/gps/ILocationManager.h>
#include <DeviceClient/input/IKeyEventManager.h>
#include <DeviceClient/input/IPointerEventManager.h>
#include <DeviceClient/motion/IHeadphoneMotionManager.h>
#include <DeviceClient/motion/IMotionManager.h>
#include <DeviceClient/text/ITextInputManager.h>
#include <DeviceClient/tts/ITTSManager.h>
#include <DeviceClient/worldtracking/IWorldTrackingManager.h>
#include <diamond/DataChannelManager/DataChannelManager.h>
#include <diamond/foundation/IFBGraphAccessTokenProvider.h>
#include <diamond/foundation/audio_streaming_info.h>

#include <diamond/MediaCore/ITimedAssetTracker.h>
#include <diamond/foundation/timed_asset_info.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>

// Forward declarations for managers that DeviceClient only holds by
// std::shared_ptr and exposes via out-of-line accessors. Their full interface
// headers (ISoundManager, IVideoManager, MediaManager,
// IPhotoLibraryManager) transitively drag in Skia and generated flatbuffers
// headers, so keeping them out of this header lets consumers include
// DeviceClient without compiling those heavy dependencies.
namespace diamond::bluetooth {
class IBTManager;
}

namespace diamond::client::audio {
class ISoundManager;
}

namespace diamond::client::photolibrary {
class IPhotoLibraryManager;
}

namespace diamond::client {
class DeviceClient final : public audio::ISoundManagerDelegate,
                           public diamond::media::ITimedAssetTracker,
                           public diamond::client::IFBGraphAccessTokenProvider,
                           public std::enable_shared_from_this<DeviceClient> {
 public:
  explicit DeviceClient(
      const bool enableMediaPlaybackAndCapture,
      std::shared_ptr<ILocationManager> locationManager,
      std::shared_ptr<audio::ISoundManager> soundManager,
      std::shared_ptr<motion::IMotionManager> motionManager,
      std::shared_ptr<motion::IHeadphoneMotionManager> headphoneMotionManager,
      std::shared_ptr<worldtracking::IWorldTrackingManager>
          worldTrackingManager,
      std::shared_ptr<text::ITextInputManager> textInputManager,
      std::shared_ptr<photolibrary::IPhotoLibraryManager> photoLibrary,
      std::shared_ptr<input::IPointerEventManager> pointerEventManager,
      std::shared_ptr<input::IKeyEventManager> keyEventManager,
      std::shared_ptr<dataChannel::DataChannelManager> dataChannelManager,
      std::shared_ptr<bluetooth::IBTManager> btManager,
      std::shared_ptr<tts::ITTSManager> ttsManager);
  ~DeviceClient() = default;

  const std::shared_ptr<ILocationManager>& locationManager(void) const;
  const std::shared_ptr<audio::ISoundManager>& soundManager(void) const;
  const std::shared_ptr<motion::IMotionManager>& motionManager(void) const;
  const std::shared_ptr<motion::IHeadphoneMotionManager>&
  headphoneMotionManager(void) const;
  const std::shared_ptr<worldtracking::IWorldTrackingManager>&
  worldTrackingManager(void) const;
  const std::shared_ptr<text::ITextInputManager>& textInputManager(void) const;
  const std::shared_ptr<photolibrary::IPhotoLibraryManager>&
  photoLibraryManager(void) const;
  const std::shared_ptr<input::IPointerEventManager>& pointerEventManager(
      void) const;
  const std::shared_ptr<input::IKeyEventManager>& keyEventManager(void) const;
  const std::shared_ptr<dataChannel::DataChannelManager>& dataChannelManager(
      void) const;
  const std::shared_ptr<bluetooth::IBTManager>& bluetoothManager(void) const;
  const std::shared_ptr<tts::ITTSManager>& ttsManager(void) const;

  /// Should be called after initially creating a DeviceClient.
  void setup(void);

  /// Call whenever the prototype restarts to reset any state.
  void restart(void);

  const diamond::engine::TimedAssetInfoMap& timedAssetInfos();
  const diamond::engine::AudioMeteringInfoMap& audioMeteringInfos();
  const diamond::engine::AudioStreamingInfoMap& audioStreamingInfos();
  void setMediaProvider(std::shared_ptr<IMediaProvider> mediaProvider);

  // Update functions
  void updateAudioMeterRequests(
      folly::F14FastSet<diamond::engine::PatchIndexPath> audioMeteringRequests);
  void setEnableMediaPlaybackAndCapture(const bool enable);

  // DeviceClient frame processing functions
  void didStartProcessingFrame(void);
  void didEndProcessingFrame(void);

  // ISoundManagerDelegate
  void soundManagerWillBeginProcessing() override;
  void soundManagerDidUpdateSoundPlayer(audio::ISoundPlayer* player) override;
  bool soundManagerSoundPlayerNeedAudioMetering(
      audio::ISoundPlayer* player) override;
  void soundManagerDidEndProcessing() override;
  bool soundManagerIsEnabled() override;
  void audioStreamInfoReceived(
      const diamond::engine::PatchIndexPath& patchIndexPath,
      engine::AudioStreamingInfo& audioStreamInfo) override;
  // ITimedAssetTracker
  void lottieTimerDidUpdate(
      diamond::engine::PatchIndexPath layerPath,
      diamond::engine::Float currentTime) override;

  void setFBGraphAccessToken(std::string fbGraphAccessToken);
  // IFBGraphAccessTokenProvider
  const std::string& fbGraphAccessToken(void) const override;

 private:
  diamond::engine::TimedAssetInfoMap timedAssetInfos_;
  diamond::engine::TimedAssetInfoMap nextTimedAssetInfos_;

  folly::F14FastSet<diamond::engine::PatchIndexPath> audioMeteringRequests_;
  diamond::engine::AudioMeteringInfoMap audioMeteringInfos_;
  diamond::engine::AudioMeteringInfoMap nextAudioMeteringInfos_;
  diamond::engine::AudioStreamingInfoMap audioStreamingInfos_;
  diamond::engine::AudioStreamingInfoMap nextAudioStreamingInfos_;
  bool enableMediaPlaybackAndCapture_;
  const std::shared_ptr<ILocationManager> locationManager_;
  const std::shared_ptr<audio::ISoundManager> soundManager_;
  const std::shared_ptr<motion::IMotionManager> motionManager_;
  const std::shared_ptr<motion::IHeadphoneMotionManager>
      headphoneMotionManager_;
  const std::shared_ptr<worldtracking::IWorldTrackingManager>
      worldTrackingManager_;
  const std::shared_ptr<text::ITextInputManager> textInputManager_;
  const std::shared_ptr<photolibrary::IPhotoLibraryManager>
      photoLibraryManager_;
  const std::shared_ptr<input::IPointerEventManager> pointerEventManager_;
  const std::shared_ptr<input::IKeyEventManager> keyEventManager_;
  const std::shared_ptr<dataChannel::DataChannelManager> dataChannelManager_;
  const std::shared_ptr<bluetooth::IBTManager> btManager_;
  const std::shared_ptr<tts::ITTSManager> ttsManager_;
  std::mutex audioStreamMutex_;

  std::string fbGraphAccessToken_;
};
} // namespace diamond::client
