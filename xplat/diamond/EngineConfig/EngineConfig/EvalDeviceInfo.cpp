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

#include "EvalDeviceInfo.h"

namespace diamond::engine {
static inline FloatVec2 _readScreenSize(const Unstructured::Map& deviceInfo) {
  if (const auto screenSizeIt = deviceInfo.find("screenSize");
      screenSizeIt != deviceInfo.end()) {
    return screenSizeIt->second;
  }
  return FloatVec2Zero;
}

static inline Float _readScreenScale(const Unstructured::Map& deviceInfo) {
  if (const auto screenScaleIt = deviceInfo.find("screenScale");
      screenScaleIt != deviceInfo.end()) {
    return screenScaleIt->second.asFloat();
  }
  return 1.;
}

static inline Float _readDeviceCornerRadius(
    const Unstructured::Map& deviceInfo) {
  if (const auto deviceCornerRadiusIt = deviceInfo.find("deviceCornerRadius");
      deviceCornerRadiusIt != deviceInfo.end()) {
    return deviceCornerRadiusIt->second.asFloat();
  }
  return 0;
}

static inline FloatVec2 _readDefaultInterfaceOrientationScreenSize(
    const Unstructured::Map& deviceInfo) {
  if (const auto defaultInterfaceOrientationScreenSizeIt =
          deviceInfo.find("defaultInterfaceOrientationScreenSize");
      defaultInterfaceOrientationScreenSizeIt != deviceInfo.end()) {
    return defaultInterfaceOrientationScreenSizeIt->second;
  }
  return FloatVec2Zero;
}

static inline FloatVec4 _readSafeAreaInsets(
    const Unstructured::Map& deviceInfo) {
  if (const auto safeAreaIt = deviceInfo.find("safeArea");
      safeAreaIt != deviceInfo.end()) {
    return safeAreaIt->second;
  }
  return FloatVec4Zero;
}

static inline DeviceOrientationMask _readSupportedDeviceOrientations(
    const Unstructured::Map& deviceInfo) {
  DeviceOrientationMask supportedDeviceOrientations = (DeviceOrientationMask)0;
  if (const auto supportsPortraitIt =
          deviceInfo.find("supportsDeviceOrientationPortrait");
      supportsPortraitIt != deviceInfo.end() &&
      supportsPortraitIt->second.asBool()) {
    supportedDeviceOrientations =
        (DeviceOrientationMask)(supportedDeviceOrientations |
                                DeviceOrientationMask::DevicePortraitMask);
  }
  if (const auto supportsLandscapeRightIt =
          deviceInfo.find("supportsDeviceOrientationLandscapeRight");
      supportsLandscapeRightIt != deviceInfo.end() &&
      supportsLandscapeRightIt->second.asBool()) {
    supportedDeviceOrientations =
        (DeviceOrientationMask)(supportedDeviceOrientations |
                                DeviceOrientationMask::
                                    DeviceLandscapeRightMask);
  }
  if (const auto supportsPortraitUpsideDownIt =
          deviceInfo.find("supportsDeviceOrientationPortraitUpsideDown");
      supportsPortraitUpsideDownIt != deviceInfo.end() &&
      supportsPortraitUpsideDownIt->second.asBool()) {
    supportedDeviceOrientations =
        (DeviceOrientationMask)(supportedDeviceOrientations |
                                DeviceOrientationMask::
                                    DevicePortraitUpsideDownMask);
  }
  if (const auto supportsLandscapeLeftIt =
          deviceInfo.find("supportsDeviceOrientationLandscapeLeft");
      supportsLandscapeLeftIt != deviceInfo.end() &&
      supportsLandscapeLeftIt->second.asBool()) {
    supportedDeviceOrientations =
        (DeviceOrientationMask)(supportedDeviceOrientations |
                                DeviceOrientationMask::DeviceLandscapeLeftMask);
  }
  return supportedDeviceOrientations;
}

static inline DeviceOrientation _readDefaultDeviceOrientation(
    const Unstructured::Map& deviceInfo) {
  DeviceOrientation defaultDeviceOrientation =
      DeviceOrientation::DevicePortrait;
  if (const auto defaultDeviceOrientationIt =
          deviceInfo.find("defaultDeviceOrientation");
      defaultDeviceOrientationIt != deviceInfo.end()) {
    std::string defaultDeviceOrientationString =
        defaultDeviceOrientationIt->second.asString();
    if (defaultDeviceOrientationString == "LandscapeRight") {
      defaultDeviceOrientation = DeviceOrientation::DeviceLandscapeRight;
    } else if (defaultDeviceOrientationString == "PortraitUpsideDown") {
      defaultDeviceOrientation = DeviceOrientation::DevicePortraitUpsideDown;
    } else if (defaultDeviceOrientationString == "LandscapeLeft") {
      defaultDeviceOrientation = DeviceOrientation::DeviceLandscapeLeft;
    }
  }
  return defaultDeviceOrientation;
}

static inline bool _readIsResizableWindow(const Unstructured::Map& deviceInfo) {
  if (auto isResizableWindowIt = deviceInfo.find("viewerWindowNative");
      isResizableWindowIt != deviceInfo.end()) {
    return isResizableWindowIt->second.asBool();
  }
  return false;
}

static inline bool _readMouseInput(const Unstructured::Map& deviceInfo) {
  if (auto mouseInputIt = deviceInfo.find("mouseInput");
      mouseInputIt != deviceInfo.end()) {
    return mouseInputIt->second.asBool();
  }
  return false;
}

static inline std::string _readStringWithKey(
    const Unstructured::Map& deviceInfo,
    const std::string& key) {
  if (auto displayNameIt = deviceInfo.find(key);
      displayNameIt != deviceInfo.end()) {
    return displayNameIt->second.asString();
  }
  return "";
}

EvalDeviceInfo::EvalDeviceInfo(const Unstructured::Map& deviceInfo)
    : screenSize_(_readScreenSize(deviceInfo)),
      screenScale_(_readScreenScale(deviceInfo)),
      deviceCornerRadius_(_readDeviceCornerRadius(deviceInfo)),
      displayName_(_readStringWithKey(deviceInfo, "displayName")),
      deviceIdentifier_(_readStringWithKey(deviceInfo, "deviceIdentifier")),
      isResizableWindow_(_readIsResizableWindow(deviceInfo)),
      mouseInput_(_readMouseInput(deviceInfo)),
      defaultDeviceOrientation_(_readDefaultDeviceOrientation(deviceInfo)),
      supportedDeviceOrientationMask_(
          _readSupportedDeviceOrientations(deviceInfo)),
      defaultInterfaceOrientationScreenSize_(
          _readDefaultInterfaceOrientationScreenSize(deviceInfo)),
      safeArea_(_readSafeAreaInsets(deviceInfo)) {}

Float EvalDeviceInfo::screenScale(void) const {
  return screenScale_;
}

Float EvalDeviceInfo::deviceCornerRadius(void) const {
  return deviceCornerRadius_;
}

FloatVec2 EvalDeviceInfo::screenSize(void) const {
  return screenSize_;
}

FloatVec2 EvalDeviceInfo::defaultInterfaceOrientationScreenSize(void) const {
  return defaultInterfaceOrientationScreenSize_;
}

DeviceOrientationMask EvalDeviceInfo::supportedDeviceOrientationMask(
    void) const {
  return supportedDeviceOrientationMask_;
}

DeviceOrientation EvalDeviceInfo::defaultDeviceOrientation(void) const {
  return defaultDeviceOrientation_;
}

bool EvalDeviceInfo::isResizableWindow(void) const {
  return isResizableWindow_;
}

bool EvalDeviceInfo::mouseInput(void) const {
  return mouseInput_;
}

const std::string& EvalDeviceInfo::displayName(void) const {
  return displayName_;
}

const std::string& EvalDeviceInfo::deviceIdentifier(void) const {
  return deviceIdentifier_;
}

FloatVec4 EvalDeviceInfo::safeArea(void) const {
  return safeArea_;
}
} // namespace diamond::engine
