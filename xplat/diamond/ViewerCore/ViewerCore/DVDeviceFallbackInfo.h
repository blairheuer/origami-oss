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

// TODO: Remove all this file when the min version we can open is >
// RemoveLegacyGlobalVariables (119) Which is about the time where we started to
// store in the composition the screenSize and platform so the fallback would
// not be needed anymore.
#pragma once

#include <optional>

#include <diamond/foundation/device_info_generated.h>
#include <diamond/foundation/types.h>

// Store fallback information for devices when we do not have it available.
struct DVDeviceFallbackInfo {
  diamond::engine::Size screenSize;
  diamond::engine::Float screenScale;
  diamond::engine::DevicePlatform devicePlatform;
  diamond::engine::DeviceType deviceType;
};

/**
 * Provides fallback information for the device based on the key, when
 * information is not explictly provided.
 * @param deviceKey The key of the device to lookup the fallback information
 * based on. If empty, we will fallback to using "iPhone6" as it was the default
 * and wasn't always stored with the composition.
 * @return Optional struct containing fallback information for the device.
 */
std::optional<DVDeviceFallbackInfo> DVDeviceFallbackInfoForDeviceKey(
    const std::string deviceKey);
