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

#include "device_orientation.h"

namespace diamond::engine {
#pragma mark - Device Orientation

bool deviceOrientationIsLandscape(DeviceOrientation deviceOrientation) {
  return deviceOrientation == DeviceOrientation::DeviceLandscapeLeft ||
      deviceOrientation == DeviceOrientation::DeviceLandscapeRight;
}

DeviceOrientationMask deviceOrientationMask(
    DeviceOrientation deviceOrientation) {
  switch (deviceOrientation) {
    case DeviceOrientation::DevicePortrait:
      return DeviceOrientationMask::DevicePortraitMask;
    case DeviceOrientation::DeviceLandscapeLeft:
      return DeviceOrientationMask::DeviceLandscapeLeftMask;
    case DeviceOrientation::DeviceLandscapeRight:
      return DeviceOrientationMask::DeviceLandscapeRightMask;
    case DeviceOrientation::DevicePortraitUpsideDown:
      return DeviceOrientationMask::DevicePortraitUpsideDownMask;
    default:
      return (DeviceOrientationMask)0;
  }
}

#pragma mark - Interface Orientation

std::vector<std::string> interfaceOrientationNames() {
  // NOTE: Make sure that this lines up with the order defined in
  // InterfaceOrientation.
  return {
      "Portrait", // InterfaceOrientation::InterfacePortrait
      "Landscape Right", // InterfaceOrientation::InterfaceLandscapeRight
      "Landscape Left", // InterfaceOrientation::InterfaceLandscapeLeft
      "Upside Down", // InterfaceOrientation::InterfaceUpsideDown
  };
}

InterfaceOrientationMask interfaceOrientationMask(
    InterfaceOrientation interfaceOrientation) {
  switch (interfaceOrientation) {
    case InterfaceOrientation::InterfacePortrait:
      return InterfaceOrientationMask::InterfacePortraitMask;
    case InterfaceOrientation::InterfaceLandscapeLeft:
      return InterfaceOrientationMask::InterfaceLandscapeLeftMask;
    case InterfaceOrientation::InterfaceLandscapeRight:
      return InterfaceOrientationMask::InterfaceLandscapeRightMask;
    case InterfaceOrientation::InterfacePortraitUpsideDown:
      return InterfaceOrientationMask::InterfacePortraitUpsideDownMask;
    default:
      return (InterfaceOrientationMask)0;
  }
}

// NOTE: Landscape masks are opposite in device/interface, so our masks are also
// opposite, so just casting gives us what we need. If this is no longer the
// case, then this would need to have additional logic.
InterfaceOrientationMask interfaceOrientationMask(
    DeviceOrientationMask deviceOrientationMask) {
  return (InterfaceOrientationMask)deviceOrientationMask;
}

bool interfaceOrientationIsLandscape(
    InterfaceOrientation interfaceOrientation) {
  return interfaceOrientation == InterfaceOrientation::InterfaceLandscapeLeft ||
      interfaceOrientation == InterfaceOrientation::InterfaceLandscapeRight;
}

#pragma mark - Misc

DeviceOrientation deviceOrientationForInterfaceOrientation(
    InterfaceOrientation interfaceOrientation) {
  switch (interfaceOrientation) {
    case InterfaceOrientation::InterfacePortrait:
      return DeviceOrientation::DevicePortrait;
    case InterfaceOrientation::InterfaceLandscapeLeft:
      return DeviceOrientation::DeviceLandscapeRight; // opposite
    case InterfaceOrientation::InterfaceLandscapeRight:
      return DeviceOrientation::DeviceLandscapeLeft; // opposite
    case InterfaceOrientation::InterfacePortraitUpsideDown:
      return DeviceOrientation::DevicePortraitUpsideDown;
    default:
      return DeviceOrientationInvalid;
  }
}

InterfaceOrientation interfaceOrientationForDeviceOrientation(
    DeviceOrientation deviceOrientation) {
  switch (deviceOrientation) {
    case DeviceOrientation::DevicePortrait:
      return InterfaceOrientation::InterfacePortrait;
    case DeviceOrientation::DeviceLandscapeLeft:
      return InterfaceOrientation::InterfaceLandscapeRight; // opposite
    case DeviceOrientation::DeviceLandscapeRight:
      return InterfaceOrientation::InterfaceLandscapeLeft; // opposite
    case DeviceOrientation::DevicePortraitUpsideDown:
      return InterfaceOrientation::InterfacePortraitUpsideDown;
    default:
      return InterfaceOrientationInvalid;
  }
}

InterfaceOrientation desiredInterfaceOrientation(
    DeviceOrientation deviceOrientation,
    InterfaceOrientationMask interfaceOrientationMask,
    InterfaceOrientation currentInterfaceOrientation) {
  if (deviceOrientation == DeviceOrientation::DevicePortrait &&
      to_underlying(
          interfaceOrientationMask &
          InterfaceOrientationMask::InterfacePortraitMask)) {
    return InterfaceOrientation::InterfacePortrait;
  } else if (
      deviceOrientation == DeviceOrientation::DevicePortraitUpsideDown &&
      to_underlying(
          interfaceOrientationMask &
          InterfaceOrientationMask::InterfacePortraitUpsideDownMask)) {
    return InterfaceOrientation::InterfacePortraitUpsideDown;
  } else if (
      deviceOrientation == DeviceOrientation::DeviceLandscapeLeft &&
      to_underlying(
          interfaceOrientationMask &
          InterfaceOrientationMask::InterfaceLandscapeRightMask)) {
    // note that the interface orientation is opposite the device orientation
    return InterfaceOrientation::InterfaceLandscapeRight;
  } else if (
      deviceOrientation == DeviceOrientation::DeviceLandscapeRight &&
      to_underlying(
          interfaceOrientationMask &
          InterfaceOrientationMask::InterfaceLandscapeLeftMask)) {
    // note that the interface orientation is opposite the device orientation
    return InterfaceOrientation::InterfaceLandscapeLeft;
  } else {
    return (
        currentInterfaceOrientation ==
                diamond::engine::InterfaceOrientationInvalid
            ? interfaceOrientationForDeviceOrientation(deviceOrientation)
            : currentInterfaceOrientation);
  }
}

double rotationInRadians(
    DeviceOrientation deviceOrientation,
    InterfaceOrientation interfaceOrientation) {
  double rotationDegrees = 0;
  switch (deviceOrientation) {
    case DeviceOrientation::DevicePortrait:
      rotationDegrees += 0;
      break;
    case DeviceOrientation::DeviceLandscapeLeft:
      rotationDegrees += 270;
      break;
    case DeviceOrientation::DevicePortraitUpsideDown:
      rotationDegrees += 180;
      break;
    case DeviceOrientation::DeviceLandscapeRight:
      rotationDegrees += 90;
      break;
  }

  switch (interfaceOrientation) {
    case InterfaceOrientation::InterfacePortrait:
      rotationDegrees -= 0;
      break;
    case InterfaceOrientation::InterfaceLandscapeLeft:
      rotationDegrees -= 90;
      break;
    case InterfaceOrientation::InterfacePortraitUpsideDown:
      rotationDegrees -= 180;
      break;
    case InterfaceOrientation::InterfaceLandscapeRight:
      rotationDegrees -= 270;
      break;
  }

  return (M_PI * rotationDegrees) / 180;
}
} // namespace diamond::engine
