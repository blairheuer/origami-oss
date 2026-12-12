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

#import "DELightweightDeviceInfo.h"

#import <CoreGraphics/CoreGraphics.h>

#import <DEDevice/DEDeviceInfo.h>

NS_ASSUME_NONNULL_BEGIN

namespace diamond::engine {
static DevicePlatform devicePlatformFromPlatform(NSString *platform)
{
  if ([platform isEqualToString:@"AndroidWear"]) {
    return DevicePlatform::AndroidWear;
  } else if ([platform isEqualToString:@"Android"]) {
    return DevicePlatform::Android;
  } else if ([platform isEqualToString:@"OSX"]) {
    return DevicePlatform::macOS;
  } else if ([platform isEqualToString:@"watchOS"]) {
    return DevicePlatform::watchOS;
  } else if ([platform isEqualToString:@"Windows"]) {
    return DevicePlatform::Windows;
  }
  return DevicePlatform::iOS;
}

static DeviceType deviceTypeFromType(NSString *type, CGSize screenSize)
{
  if ([type isEqualToString:@"computer"]) {
    return DeviceType::computer;
  } else if ([type isEqualToString:@"tablet"]) {
    return DeviceType::tablet;
  } else if ([type isEqualToString:@"tv"]) {
    return DeviceType::tv;
  } else if ([type isEqualToString:@"watch"]) {
    return DeviceType::watch;
  } else if ([type isEqualToString:@"window"]) {
    return DeviceType::window;
  }
  // If we do not know the type, then default based on screen size.
  if (screenSize.height >= screenSize.width) {
    return DeviceType::phone;
  } else {
    return DeviceType::tablet;
  }
}

#pragma mark - Public

dispatch_data_t dataFromDeviceInfo(DEDeviceInfo *deviceInfo)
{
  dflatbuffers::FlatBufferBuilder fbb;
  const auto size = FloatVec2F(deviceInfo.screenSize.width, deviceInfo.screenSize.height);
  const auto offset = CreateDeviceInfo(fbb,
                                       deviceTypeFromType(deviceInfo.type, deviceInfo.screenSize),
                                       devicePlatformFromPlatform(deviceInfo.platform),
                                       &size,
                                       deviceInfo.screenScale);
  FinishDeviceInfoBuffer(fbb, offset);
  return dispatch_data_create(fbb.GetBufferPointer(), fbb.GetSize(), nil, nil);
}
} // namespace diamond::engine

NS_ASSUME_NONNULL_END
