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

#include "RendererPatchInfo.h"

#include <folly/MapUtil.h>

namespace diamond::engine {
void RendererPatchInfo::setNeedsPhotoLibrary(void) {
  needsPhotoLibrary_ = true;
}

bool RendererPatchInfo::needsPhotoLibrary(void) const {
  return needsPhotoLibrary_;
}

static void mergeImageDetectorRequest(
    ImageDetectorRequest& newRequest,
    const ImageDetectorRequest& request) {
  // If there's already an image detector request for the same layer
  // merge the two of them, that way we can apply detect faces and qr codes for
  // example on the same layer.
  newRequest.detectorType |= request.detectorType;

  // If there's a "disagreement" on the quality. Default to the highest quality.
  if (newRequest.quality != request.quality) {
    newRequest.quality = ImageDetectorQuality::HIGH;
  }
}

void RendererPatchInfo::setImageDetectorRequest(
    const ImageDetectorRequest& request) {
  auto it = imageDetectorRequests_.find(request.layerPath);
  if (it != imageDetectorRequests_.end()) {
    mergeImageDetectorRequest(it->second, request);
  } else {
    imageDetectorRequests_[request.layerPath] = request;
  }
}

const ImageDetectorRequests& RendererPatchInfo::imageDetectorRequests(
    void) const {
  return imageDetectorRequests_;
}

void RendererPatchInfo::setAudioMeteringRequest(const PatchIndexPath& origin) {
  audioMeteringRequests_.emplace(origin);
}

const folly::F14FastSet<PatchIndexPath>&
RendererPatchInfo::audioMeteringRequests() const {
  return audioMeteringRequests_;
}

void RendererPatchInfo::addDataChannelRequest(DataChannelRequest request) {
  const auto event = request.context.event;

  auto connectionIt = dataChannelRequests_.find(request.context.connectionID);
  if (connectionIt == dataChannelRequests_.end()) {
    // Nothing exists for the connection, so just create the map and vector for
    // it.
    auto connectionID = request.context.connectionID;
    dataChannelRequests_[std::move(connectionID)] = {
        {event, {std::move(request)}}};
    return;
  }

  auto& eventToRequestsMap = connectionIt->second;
  auto eventIt = eventToRequestsMap.find(event);
  if (eventIt == eventToRequestsMap.end()) {
    // Map exists for connection, but not for event, so add vector for it.
    eventToRequestsMap[event] = {std::move(request)};
    return;
  }

  // Map exists for connection and vector for event, so just add it.
  auto& requests = eventIt->second;
  requests.emplace_back(std::move(request));
}

const diamond::engine::DataChannelRequestMap&
RendererPatchInfo::dataChannelRequests(void) const {
  return dataChannelRequests_;
}

void RendererPatchInfo::setNeedsGPS(void) {
  needsGPS_ = true;
}

bool RendererPatchInfo::needsGPS(void) const {
  return needsGPS_;
}

void RendererPatchInfo::setScanBTPeripherals(const bool scan) {
  scanBTPeripherals_ = scan;
}

bool RendererPatchInfo::scanBTPeripherals(void) const {
  return scanBTPeripherals_;
}

void RendererPatchInfo::setNeedsDeviceMotionData(void) {
  needsDeviceMotionData_ = true;
}

bool RendererPatchInfo::needsDeviceMotionData(void) const {
  return needsDeviceMotionData_;
}

void RendererPatchInfo::setNeedsHeadphoneMotionData(void) {
  needsHeadphoneMotionData_ = true;
}

bool RendererPatchInfo::needsHeadphoneMotionData(void) const {
  return needsHeadphoneMotionData_;
}

void RendererPatchInfo::setMouseCursorInfo(MouseCursorInfo mouseCursorInfo) {
  mouseCursorInfo_ = mouseCursorInfo;
}

const MouseCursorInfo& RendererPatchInfo::mouseCursorInfo(void) const {
  return mouseCursorInfo_;
}

void RendererPatchInfo::addMediaCaptureSettings(
    CaptureSettings captureSettings) {
  mediaCaptures_.settings.emplace_back(std::move(captureSettings));
}

const MediaCaptures& RendererPatchInfo::mediaCaptures(void) const {
  return mediaCaptures_;
}

void RendererPatchInfo::addPlayingSoundSettings(SoundSettings soundSettings) {
  playingSounds_.settings.emplace_back(std::move(soundSettings));
}

const PlayingSounds& RendererPatchInfo::playingSounds(void) const {
  return playingSounds_;
}

void RendererPatchInfo::addHapticFeedbackSettings(
    HapticSettings hapticSettings) {
  haptics_.emplace_back(std::move(hapticSettings));
}

const ReadyAndPlayingHaptics& RendererPatchInfo::playingHaptics(void) const {
  return haptics_;
}

void RendererPatchInfo::setRendererBrowserInfo(
    RendererBrowserInfo rendererBrowserInfo) {
  rendererBrowserInfo_ = std::move(rendererBrowserInfo);
}

const RendererBrowserInfo& RendererPatchInfo::rendererBrowserInfo(void) const {
  return rendererBrowserInfo_;
}

void RendererPatchInfo::setInterfaceOrientationInfo(
    InterfaceOrientation defaultInterfaceOrientation,
    InterfaceOrientationMask supportedInterfaceOrientations) {
  // Only update if not already updated by someone else
  if (defaultInterfaceOrientation_ == InterfaceOrientationInvalid) {
    defaultInterfaceOrientation_ = defaultInterfaceOrientation;
    supportedInterfaceOrientations_ = supportedInterfaceOrientations;
  }
}

InterfaceOrientationMask RendererPatchInfo::supportedInterfaceOrientations(
    void) const {
  return supportedInterfaceOrientations_;
}

InterfaceOrientation RendererPatchInfo::defaultInterfaceOrientation(
    void) const {
  return defaultInterfaceOrientation_;
}

void RendererPatchInfo::setOpenURL(std::string url) {
  urlToOpen_ = std::move(url);
}

const std::string& RendererPatchInfo::openURL(void) const {
  return urlToOpen_;
}

void RendererPatchInfo::addSpeechSynthesisRequest(
    SpeechSynthesisRequest request) {
  speechSynthesisRequests_.emplace_back(std::move(request));
}

const std::vector<SpeechSynthesisRequest>&
RendererPatchInfo::speechSynthesisRequests(void) const {
  return speechSynthesisRequests_;
}

void RendererPatchInfo::addWorldTrackingRequest(WorldTrackingRequest request) {
  worldTrackingRequests_.emplace_back(std::move(request));
}

const std::vector<WorldTrackingRequest>&
RendererPatchInfo::worldTrackingRequests(void) const {
  return worldTrackingRequests_;
}
} // namespace diamond::engine
