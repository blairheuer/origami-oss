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

namespace diamond {
// Socket Port number used for mirroring on the device
const uint32_t FBAHRemotePortNumber = 2324;

// Check device status(shake hands messages) before starting mirroring
const uint32_t FBAHFrameTypeInfoRequestMessage = 1;

// Start sending WireRendererResponse/WireRendererRequest in bytes
const uint32_t FBAHFrameTypeSendMirroringBytes = 2952;

// Instructs the device to become a viewer
const uint32_t FBAHFrameTypeBecomeViewer = 10003;

// Instructs the device to stop bieng a viewer
const uint32_t FBAHFrameTypeResignViewer = 10004;

// Instructs the device to receive composition data
const uint32_t FBAHFrameTypeReceiveCompositionData = 10005;

// The device should send this message when it has finished saving a
// received composition and all of the required resources
const uint32_t FBAHFrameTypeReceivedCompositionResponse = 10006;

// Instructs the device to receive a resource for a composition being sent,
// only applicable to iOS
const uint32_t FBAHFrameTypeReceiveCompositionResource = 10007;

// Instructs the device to receive composition information
const uint32_t FBAHFrameTypePrototypeInformationDidChange = 10008;

// Deprecated!
const uint32_t FBAHFrameTypeSendPreferences = 10010;

// Notify Origami studio that viewer app has been foregrounded again
// Used for restarting mirroring if needed
const uint32_t FBAHFrameTypeViewerAppForegrounded = 10011;

// Notify Viewer to stop the current running prototype and get ready to receive
// the new prototype sent as an .origami file
const uint32_t FBAHFrameTypeReadyToReceiveCompositionData = 10012;

// Sends an embedded font file (chunked) for a prototype being mirrored, so the
// Viewer can register it with CoreText. Live mirroring streams render state
// rather than the bundle, so embedded fonts must be pushed explicitly.
const uint32_t FBAHFrameTypeReceiveFont = 10013;

extern const std::string FBAHDeviceInfoAPIVersionKey;
extern const std::string FBAHDeviceInfoModelNameKey;
extern const std::string FBAHDeviceInfoModelKey;
extern const std::string FBAHDeviceInfoScreenSizeKey;
extern const std::string FBAHDeviceInfoScreenScaleKey;
extern const std::string FBAHDeviceInfoTypeKey;
extern const std::string FBAHDeviceInfoSystemVersionKey;
extern const std::string FBAHDeviceInfoNameKey;

} // namespace diamond
