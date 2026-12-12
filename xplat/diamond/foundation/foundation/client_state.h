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

#include <map>
#include <vector>

#include <diamond/foundation/Bluetooth_generated.h>
#include <diamond/foundation/DataChannelMap.h>
#include <diamond/foundation/DataChannel_generated.h>
#include <diamond/foundation/PhotoLibrary.h>
#include <diamond/foundation/audio_metering_info.h>
#include <diamond/foundation/audio_streaming_info.h>
#include <diamond/foundation/client_buttons.h>
#include <diamond/foundation/detected_feature.h>
#include <diamond/foundation/device_info_generated.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/game_controller.h>
#include <diamond/foundation/location_info.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/media_capture.h>
#include <diamond/foundation/open_url_response.h>
#include <diamond/foundation/renderer_motion.h>
#include <diamond/foundation/renderer_text_input.h>
#include <diamond/foundation/speech_synthesis_info_generated.h>
#include <diamond/foundation/timed_asset_info.h>
#include <diamond/foundation/touch.h>
#include <diamond/foundation/world_tracking_info_generated.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
struct PatchIndexPath;

struct ClientState final {
  bool isPrimary =
      false; // This is only false when the Editor has a remote Viewer attached.
             // In that case, the Editor's input isPrimary=false, but the iOS
             // Viewer's input isPrimary=true.
  ClientButtons clientButtons = {};
  std::vector<std::string> keysDown = {};
  std::vector<Touch> touches = {};
  std::vector<Touch> trackpadTouches = {};
  std::optional<Touch> mousePosition = std::nullopt;
  std::vector<Touch> mouseHovers = {};
  FloatVec2 mouseScrollingDelta = {0, 0};
  std::optional<RendererMotionInfo> motion = std::nullopt;
  std::optional<RendererMotionInfo> headphoneMotion = std::nullopt;
  std::optional<GameController> gameController = std::nullopt;
  DeviceOrientation deviceOrientation = DeviceOrientationInvalid;
  InterfaceOrientation interfaceOrientation = InterfaceOrientationInvalid;
  LocationInfo locationInfo = {};
  std::optional<RendererTextInput> textInput = std::nullopt;
  AudioMeteringInfoMap audioMeteringInfos = {};
  AudioStreamingInfoMap audioStreamingInfos = {};
  TimedAssetInfoMap timedAssetInfos = {};
  MapViewOutputMap mapViewOutputs = {};
  PhotoLibrary photoLibrary = {.authorized = false};
  DetectedFeatureMap detectedFeatures = {};
  DeviceAppearance appearance = DeviceAppearance::Undefined;
  OpenURLResponse openURLResponse = {};
  DataChannelResponseMap dataChannelResponses = {};
  BluetoothInfo bluetoothInfo = {};
  std::vector<SpeechSynthesisResponse> speechSynthesisResponses = {};
  std::vector<WorldTrackingResponse> worldTrackingResponses = {};

  /// Combines information from the other ClientState with this ClientState.
  void addOtherClientState(const ClientState& otherClientState);

  /// Returns the detected features for the given layer in the ClientState.
  std::optional<DetectedFeature> detectedFeaturesForLayerPath(
      const PatchIndexPath& layerPath) const;

  /// Returns a new ClientState with only the state that should be persisted on
  /// a restart.
  std::unique_ptr<const ClientState> newKeepingPersistentData(void) const;
};
} // namespace diamond::engine
