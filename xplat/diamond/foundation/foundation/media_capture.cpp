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

#include "media_capture.h"

namespace diamond::engine {
bool identifierIsVideoStreamState(ID identifier) {
  switch (identifier) {
    case diamond::engine::cameraVideoStreamFrontCameraID:
    case diamond::engine::cameraVideoStreamDisabledID:
    case diamond::engine::cameraVideoStreamRemoteID:
    case diamond::engine::cameraVideoStreamUnavailableFrontID:
    case diamond::engine::cameraVideoStreamUnavailableRearID:
    case diamond::engine::cameraVideoStreamUnavailableDirectionID:
    case diamond::engine::cameraVideoStreamRearCameraID:
    case diamond::engine::cameraVideoStreamRuntimeErrorID:
    case diamond::engine::cameraVideoStreamInUseByOtherClientID:
    case diamond::engine::cameraVideoStreamUnavailableMultipleAppsID:
    case diamond::engine::worldTrackingCameraStreamID:
    case diamond::engine::worldTrackingCameraStreamDisabledID:
    case diamond::engine::worldTrackingCameraStreamUnavailableID:
      return true;
    default:
      return false;
  }
}

std::vector<std::string> cameraTypeNames() {
  // NOTE: Make sure that this lines up with the order defined in CameraType.
  return {
      "Front-Facing", // CameraType::FrontFacing
      "Rear-Facing", // CameraType::RearFacing
  };
}

std::vector<std::string> cameraQualityNames() {
  // NOTE: Make sure that this lines up with the order defined in CameraQuality.
  return {
      "Low", // CameraQuality::Low
      "Medium", // CameraQuality::Medium
      "High", // CameraQuality::Hight
      "Full", // CameraQuality::Full
  };
}
} // namespace diamond::engine
