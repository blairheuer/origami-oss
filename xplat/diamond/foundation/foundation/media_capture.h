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

#include <string>
#include <vector>

#include <diamond/foundation/media_capture_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
static const ID cameraVideoStreamFrontCameraID = 1000000000000000001;
static const ID cameraVideoStreamRearCameraID = 1000000000000000007;
static const ID cameraVideoStreamRemoteID = 1000000000000000002;
static const ID cameraVideoStreamDisabledID = 1000000000000000003;
static const ID cameraVideoStreamUnavailableFrontID = 1000000000000000004;
static const ID cameraVideoStreamUnavailableRearID = 1000000000000000005;
static const ID cameraVideoStreamUnavailableDirectionID = 1000000000000000006;

static const ID cameraVideoStreamRuntimeErrorID = 1000000000000000008;
static const ID cameraVideoStreamInUseByOtherClientID = 1000000000000000009;
static const ID cameraVideoStreamUnavailableMultipleAppsID =
    1000000000000000010;
static const ID worldTrackingCameraStreamID = 1000000000000000011;
static const ID worldTrackingCameraStreamDisabledID = 1000000000000000012;
static const ID worldTrackingCameraStreamUnavailableID = 1000000000000000013;

// Whether the identifier is a stream identifier.
bool identifierIsVideoStreamState(ID identifier);

// Looking for CameraType enum? Please refer to media_capture.fbs

std::vector<std::string> cameraTypeNames();

std::vector<std::string> cameraQualityNames();
} // namespace diamond::engine
