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

#import "DPlatforms.h"

NS_ASSUME_NONNULL_BEGIN

NSArray<NSString *> *DAllPlatforms(void)
{
  return @[
    DRPlatformAndroid,
    DRPlatformiOS,
    DRPlatformOSX,
    DRPlatformWatchOS,
  ];
}

NSString *_Nullable DDeviceTypeForPlatform(NSString *platform)
{
  if ([platform isEqualToString:DRPlatformAndroid] || [platform isEqualToString:DRPlatformiOS]) {
    return DRDeviceTypeMobile;
  } else if ([platform isEqualToString:DRPlatformWatchOS] || [platform isEqualToString:DRPlatformAndroidWear]) {
    return DRDeviceTypeWatch;
  } else if ([platform isEqualToString:DRPlatformTVOS] || [platform isEqualToString:DRPlatformAndroidTV]) {
    return DRDeviceTypeTV;
  } else if ([platform isEqualToString:DRPlatformOSX] || [platform isEqualToString:DRPlatformWindowsDesktop] ||
             [platform isEqualToString:DRPlatformChromebook]) {
    return DRDeviceTypeDesktop;
  }
  return nil;
}

NSString *DNativePlatform(void)
{
#if TARGET_OS_OSX
  return DRPlatformOSX;
#else
  return DRPlatformiOS;
#endif
};

NS_ASSUME_NONNULL_END
