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

#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>

namespace diamond::engine {
/// Processes the device info and stores processed information about it.
class EvalDeviceInfo final {
 public:
  EvalDeviceInfo() = default;
  explicit EvalDeviceInfo(const Unstructured::Map& deviceInfo);

  /// The current screen scale.
  Float screenScale(void) const;

  /// The screen corner radius.
  Float deviceCornerRadius(void) const;

  /// The current screen size.
  FloatVec2 screenSize(void) const;

  /// The screen size for the default interface orientation.
  FloatVec2 defaultInterfaceOrientationScreenSize(void) const;

  /// The supported device orientation mask.
  DeviceOrientationMask supportedDeviceOrientationMask(void) const;

  /// The default device orientation.
  DeviceOrientation defaultDeviceOrientation(void) const;

  /// Whether this device is a resizable window.
  bool isResizableWindow(void) const;

  /// Whether this device supports a mouse.
  bool mouseInput(void) const;

  /// The display name for this device.
  const std::string& displayName(void) const;

  /// The device identifier name for this device model.
  const std::string& deviceIdentifier(void) const;

  /// The Safe area insets.
  FloatVec4 safeArea(void) const;

 private:
  const FloatVec2 screenSize_ = FloatVec2Zero;
  const Float screenScale_ = 1.;
  const Float deviceCornerRadius_ = 0;
  const std::string displayName_;
  const std::string deviceIdentifier_;
  const bool isResizableWindow_ = false;
  const bool mouseInput_ = false;
  const DeviceOrientation defaultDeviceOrientation_ =
      DeviceOrientation::DevicePortrait;
  const DeviceOrientationMask supportedDeviceOrientationMask_ =
      DeviceOrientationMask::ANY;
  const FloatVec2 defaultInterfaceOrientationScreenSize_ = FloatVec2Zero;
  const FloatVec4 safeArea_ = FloatVec4Zero;
};
} // namespace diamond::engine
