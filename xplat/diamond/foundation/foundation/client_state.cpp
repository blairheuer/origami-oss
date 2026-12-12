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

#include "client_state.h"

#include <diamond/foundation/DataChannelMap.h>
#include <diamond/utils/math.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
void ClientState::addOtherClientState(const ClientState& otherClientState) {
  clientButtons.addOtherClientButtons(otherClientState.clientButtons);

  keysDown.insert(
      keysDown.end(),
      otherClientState.keysDown.begin(),
      otherClientState.keysDown.end());

  touches.insert(
      touches.end(),
      otherClientState.touches.begin(),
      otherClientState.touches.end());

  trackpadTouches.insert(
      trackpadTouches.end(),
      otherClientState.trackpadTouches.begin(),
      otherClientState.trackpadTouches.end());

  mouseHovers.insert(
      mouseHovers.end(),
      otherClientState.mouseHovers.begin(),
      otherClientState.mouseHovers.end());

  // You can only have one hovering mouse at a time.
  if (!mousePosition && otherClientState.mousePosition.has_value()) {
    mousePosition = otherClientState.mousePosition;
  }

  const FloatVec2 zeroVec2 = {0., 0.};
  if (mouseScrollingDelta == zeroVec2 &&
      otherClientState.mouseScrollingDelta != zeroVec2) {
    mouseScrollingDelta = otherClientState.mouseScrollingDelta;
  }

  // Take any changed text edit input. Ideally, most recent.
  if (!textInput && otherClientState.textInput) {
    textInput = otherClientState.textInput;
  }

  // Take location info if it has data.
  if (otherClientState.locationInfo.authorized) {
    locationInfo = otherClientState.locationInfo;
  }

  photoLibrary = otherClientState.photoLibrary;
  // First motion data wins
  motion = motion ?: otherClientState.motion;
  headphoneMotion = headphoneMotion ?: otherClientState.headphoneMotion;

  gameController = gameController ?: otherClientState.gameController;

  timedAssetInfos = timedAssetInfos.empty() ? otherClientState.timedAssetInfos
                                            : timedAssetInfos;
  if (mapViewOutputs.empty() ||
      (otherClientState.isPrimary &&
       !otherClientState.mapViewOutputs.empty())) {
    mapViewOutputs = otherClientState.mapViewOutputs;
  }
  detectedFeatures = detectedFeatures.empty()
      ? otherClientState.detectedFeatures
      : detectedFeatures;
  audioMeteringInfos = audioMeteringInfos.empty()
      ? otherClientState.audioMeteringInfos
      : audioMeteringInfos;
  audioStreamingInfos = audioStreamingInfos.empty()
      ? otherClientState.audioStreamingInfos
      : audioStreamingInfos;

  DataChannelMapMerge(
      dataChannelResponses, otherClientState.dataChannelResponses);

  if (otherClientState.isPrimary) {
    bluetoothInfo = otherClientState.bluetoothInfo;
  }

  // Grab orientation from the primary renderer, grab any if available
  if (deviceOrientation == DeviceOrientationInvalid ||
      otherClientState.isPrimary) {
    deviceOrientation = otherClientState.deviceOrientation;
  }
  if (interfaceOrientation == InterfaceOrientationInvalid ||
      otherClientState.isPrimary) {
    interfaceOrientation = otherClientState.interfaceOrientation;
  }

  // Primary renderer wins to set the appearance if any is available.
  if (appearance == DeviceAppearance::Undefined || otherClientState.isPrimary) {
    appearance = otherClientState.appearance;
  }

  // Used to know which to take, so update to be primary if combined with
  // primary.
  isPrimary = isPrimary || otherClientState.isPrimary;
}

std::optional<DetectedFeature> ClientState::detectedFeaturesForLayerPath(
    const PatchIndexPath& layerPath) const {
  return folly::get_optional<std::optional>(detectedFeatures, layerPath);
}

std::unique_ptr<const ClientState> ClientState::newKeepingPersistentData(
    void) const {
  // NOTE: This should be kept in sync with -[DRUserInputPrivate
  // newKeepingPersistentDataFromPrevious:].
  auto result = std::make_unique<ClientState>();
  // Anything that is safe to keep and may not be refreshed, should be persisted
  // here.
  result->photoLibrary = photoLibrary;
  result->locationInfo = locationInfo;
  result->appearance = appearance;
  result->openURLResponse = openURLResponse;
  return result;
}
} // namespace diamond::engine
