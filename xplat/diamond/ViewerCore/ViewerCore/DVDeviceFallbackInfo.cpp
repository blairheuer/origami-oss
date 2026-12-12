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

#include "DVDeviceFallbackInfo.h"

#include <vector>

namespace {
struct _DVDeviceFallbackLUTItem {
  std::string deviceKey;
  DVDeviceFallbackInfo info = {};
};
} // namespace

std::optional<DVDeviceFallbackInfo> DVDeviceFallbackInfoForDeviceKey(
    const std::string deviceKey) {
  using diamond::engine::DevicePlatform;
  using diamond::engine::DeviceType;

  const static std::vector<_DVDeviceFallbackLUTItem> lut = {
      {"AppleThunderbolt",
       (DVDeviceFallbackInfo){
           {2560, 1440}, 2, DevicePlatform::macOS, DeviceType::computer}},
      {"AppleWatch-38mm",
       (DVDeviceFallbackInfo){
           {136, 170}, 2, DevicePlatform::watchOS, DeviceType::watch}},
      {"AppleWatch-42mm",
       (DVDeviceFallbackInfo){
           {156, 195}, 2, DevicePlatform::watchOS, DeviceType::watch}},
      {"DellUltraSharpHD",
       (DVDeviceFallbackInfo){
           {2560, 1440}, 2, DevicePlatform::Windows, DeviceType::computer}},
      {"DellXPS15",
       (DVDeviceFallbackInfo){
           {1920, 1080}, 2, DevicePlatform::Windows, DeviceType::computer}},
      {"GalaxyNote5",
       (DVDeviceFallbackInfo){
           {360, 640}, 2, DevicePlatform::Android, DeviceType::phone}},
      {"GalaxySDuos",
       (DVDeviceFallbackInfo){
           {480, 800}, 1, DevicePlatform::Android, DeviceType::phone}},
      {"GalaxyY",
       (DVDeviceFallbackInfo){
           {320, 427}, 0.75, DevicePlatform::Android, DeviceType::phone}},
      {"GooglePixel",
       (DVDeviceFallbackInfo){
           {411, 731}, 2.625, DevicePlatform::Android, DeviceType::phone}},
      {"GooglePixelXL",
       (DVDeviceFallbackInfo){{411.4859, 822.85718},
                              3.5,
                              DevicePlatform::Android,
                              DeviceType::phone}},
      {"MacBookPro-15",
       (DVDeviceFallbackInfo){
           {1440, 900}, 2, DevicePlatform::macOS, DeviceType::computer}},
      {"MotoE",
       (DVDeviceFallbackInfo){
           {360, 640}, 1.5, DevicePlatform::Android, DeviceType::phone}},
      {"MotoG",
       (DVDeviceFallbackInfo){
           {360, 640}, 2, DevicePlatform::Android, DeviceType::phone}},
      {"Nexus5-3x",
       (DVDeviceFallbackInfo){
           {360, 640}, 3, DevicePlatform::Android, DeviceType::phone}},
      {"Nexus5x",
       (DVDeviceFallbackInfo){
           {411, 731}, 2.57, DevicePlatform::Android, DeviceType::phone}},
      {"Nexus9",
       (DVDeviceFallbackInfo){
           {1024, 768}, 2, DevicePlatform::Android, DeviceType::phone}},
      {"SamsungGalaxyS8",
       (DVDeviceFallbackInfo){
           {360, 740}, 4, DevicePlatform::Android, DeviceType::phone}},
      {"SonyTV",
       (DVDeviceFallbackInfo){
           {1280, 720}, 1, DevicePlatform::iOS, DeviceType::tv}},
      {"SonySmartWatch",
       (DVDeviceFallbackInfo){
           {213, 213}, 1.5, DevicePlatform::AndroidWear, DeviceType::watch}},
      {"MacWindow",
       (DVDeviceFallbackInfo){
           {1440, 900}, 2, DevicePlatform::macOS, DeviceType::window}},
      {"iPad",
       (DVDeviceFallbackInfo){
           {1024, 768}, 2, DevicePlatform::iOS, DeviceType::tablet}},
      {"iPadPro",
       (DVDeviceFallbackInfo){
           {1366, 1024}, 2, DevicePlatform::iOS, DeviceType::tablet}},
      {"iPhone6",
       (DVDeviceFallbackInfo){
           {375, 667}, 2, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone6Plus",
       (DVDeviceFallbackInfo){
           {414, 736}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone5",
       (DVDeviceFallbackInfo){
           {320, 568}, 2, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhoneX",
       (DVDeviceFallbackInfo){
           {375, 812}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhoneXS",
       (DVDeviceFallbackInfo){
           {375, 812}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhoneXS Max",
       (DVDeviceFallbackInfo){
           {414, 896}, 2, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhoneXR",
       (DVDeviceFallbackInfo){
           {414, 896}, 2, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone12Pro",
       (DVDeviceFallbackInfo){
           {390, 844}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone13",
       (DVDeviceFallbackInfo){
           {390, 844}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone13Pro",
       (DVDeviceFallbackInfo){
           {390, 844}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone13ProMax",
       (DVDeviceFallbackInfo){
           {428, 926}, 3, DevicePlatform::iOS, DeviceType::phone}},
      {"iPhone13Mini",
       (DVDeviceFallbackInfo){
           {375, 812}, 2.88, DevicePlatform::iOS, DeviceType::phone}},
  };

  // We historically have not stored the device key when it is the default, so
  // assume the default when none found.
  const std::string findKey =
      deviceKey.empty() ? "iPhone6" : std::move(deviceKey);

  // Look up case insensitively as some keys are incorrectly cased.
  for (const auto& item : lut) {
    if (std::equal(
            findKey.begin(),
            findKey.end(),
            item.deviceKey.begin(),
            item.deviceKey.end(),
            [](char a, char b) { return tolower(a) == tolower(b); })) {
      return item.info;
    }
  }

  // Didn't find anything, so just return.
  return std::nullopt;
}
