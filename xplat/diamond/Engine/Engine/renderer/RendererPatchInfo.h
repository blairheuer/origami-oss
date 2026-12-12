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

#include <unordered_set>
#include <vector>

#include <diamond/foundation/DataChannelMap.h>
#include <diamond/foundation/DataChannel_generated.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/image_detector_request_generated.h>
#include <diamond/foundation/mouse_cursor_generated.h>
#include <diamond/foundation/render_browser_generated.h>
#include <diamond/foundation/render_sound_generated.h>
#include <diamond/foundation/renderer_capture.h>
#include <diamond/foundation/renderer_haptic.h>
#include <diamond/foundation/speech_synthesis_info_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/world_tracking_info_generated.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
using ImageDetectorRequests =
    folly::F14FastMap<PatchIndexPath, ImageDetectorRequest>;

class RendererPatchInfo final {
 public:
  RendererPatchInfo() = default;

  /// Sets that we need the photo library.
  void setNeedsPhotoLibrary(void);

  /// Whether the photo library is needed.
  bool needsPhotoLibrary(void) const;

  /// Sets whether we need some type of image detection (faces, for example) for
  /// a particular layer.
  void setImageDetectorRequest(const ImageDetectorRequest& request);

  /// Returns all the request for image detection.
  const ImageDetectorRequests& imageDetectorRequests(void) const;

  /// Adds a new request for DataChannels.
  void addDataChannelRequest(DataChannelRequest request);

  /// Returns all the requests for DataChannels.
  const diamond::engine::DataChannelRequestMap& dataChannelRequests(void) const;

  /// Sets all the patches that have requested audio metering.
  void setAudioMeteringRequest(const PatchIndexPath& origin);

  /// Sets all the patches that have requested audio streaming.
  void setAudioStreamingRequest(const PatchIndexPath& origin);

  /// Sets whether we need GPS.
  void setNeedsGPS(void);

  /// Whether GPS is needed.
  bool needsGPS(void) const;

  /// Sets whether Bluetooth scan for peripherals should be running or not.
  void setScanBTPeripherals(const bool scan);

  /// Whether it should scan for Bluetooth Peripherals.
  bool scanBTPeripherals(void) const;

  /// Sets that we need device motion data.
  void setNeedsDeviceMotionData(void);

  /// Returns whether we need device motion data.
  bool needsDeviceMotionData(void) const;

  /// Sets that we need headphone motion data.
  void setNeedsHeadphoneMotionData(void);

  /// Returns whether we need headphone motion data.
  bool needsHeadphoneMotionData(void) const;

  /// Sets the current mouse cursor. Overwrites previous info.
  void setMouseCursorInfo(MouseCursorInfo mouseCursorInfo);

  /// Returns the mouse cursor info.
  const MouseCursorInfo& mouseCursorInfo(void) const;

  /// Add settings for a media capture.
  void addMediaCaptureSettings(CaptureSettings captureSettings);

  /// Returns all the media capture settings.
  const MediaCaptures& mediaCaptures(void) const;

  /// Add settings for a playing sound.
  void addPlayingSoundSettings(SoundSettings soundSettings);

  /// Returns all the playing sound settings.
  const PlayingSounds& playingSounds(void) const;

  /// Add settings for a haptic feedback.
  void addHapticFeedbackSettings(HapticSettings hapticSettings);

  /// Returns all the haptic feedback settings.
  const ReadyAndPlayingHaptics& playingHaptics(void) const;

  /// Returns all patches that need Audio metering.
  const folly::F14FastSet<PatchIndexPath>& audioMeteringRequests(void) const;

  /// Sets the current renderer browser info. Overwrites previous info.
  void setRendererBrowserInfo(RendererBrowserInfo rendererBrowserInfo);

  /// Returns the renderer browser info.
  const RendererBrowserInfo& rendererBrowserInfo(void) const;

  /// Sets the default and supported interface orientation. Only the first
  /// per-frame is used.
  void setInterfaceOrientationInfo(
      InterfaceOrientation defaultInterfaceOrientation,
      InterfaceOrientationMask supportedInterfaceOrientations);

  /// Returns the supported interface orientation mask.
  InterfaceOrientationMask supportedInterfaceOrientations(void) const;

  /// Returns the current interface orientation.
  InterfaceOrientation defaultInterfaceOrientation(void) const;

  void setOpenURL(std::string url);
  const std::string& openURL(void) const;

  /// Adds a speech synthesis request for text-to-speech.
  void addSpeechSynthesisRequest(SpeechSynthesisRequest request);

  /// Returns all speech synthesis requests.
  const std::vector<SpeechSynthesisRequest>& speechSynthesisRequests(
      void) const;

  /// Adds a world tracking request for AR world tracking.
  void addWorldTrackingRequest(WorldTrackingRequest request);

  /// Returns all world tracking requests.
  const std::vector<WorldTrackingRequest>& worldTrackingRequests(void) const;

 private:
  PlayingSounds playingSounds_;
  ReadyAndPlayingHaptics haptics_;
  RendererBrowserInfo rendererBrowserInfo_;
  MediaCaptures mediaCaptures_;
  bool needsPhotoLibrary_{false};
  bool needsGPS_{false};
  bool needsDeviceMotionData_{false};
  bool needsHeadphoneMotionData_{false};
  MouseCursorInfo mouseCursorInfo_ = {};
  InterfaceOrientationMask supportedInterfaceOrientations_{
      InterfaceOrientationMask::InterfacePortraitMask};
  InterfaceOrientation defaultInterfaceOrientation_{
      InterfaceOrientationInvalid};
  ImageDetectorRequests imageDetectorRequests_;
  folly::F14FastSet<PatchIndexPath> audioMeteringRequests_;
  String urlToOpen_;
  diamond::engine::DataChannelRequestMap dataChannelRequests_;
  bool scanBTPeripherals_{false};
  std::vector<SpeechSynthesisRequest> speechSynthesisRequests_;
  std::vector<WorldTrackingRequest> worldTrackingRequests_;
};
} // namespace diamond::engine
