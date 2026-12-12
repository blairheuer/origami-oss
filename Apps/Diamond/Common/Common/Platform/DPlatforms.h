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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

// Mobile
static NSString *const DRDeviceTypeMobile = @"Mobile";
static NSString *const DRPlatformAndroid = @"Android";
static NSString *const DRPlatformiOS = @"iOS";

// Watches
static NSString *const DRDeviceTypeWatch = @"Watch";
static NSString *const DRPlatformWatchOS = @"watchOS";
static NSString *const DRPlatformAndroidWear = @"AndroidWear";

// TVs
static NSString *const DRDeviceTypeTV = @"TV";
static NSString *const DRPlatformTVOS = @"tvOS";
static NSString *const DRPlatformAndroidTV = @"AndroidTV";

// Desktops
static NSString *const DRDeviceTypeDesktop = @"Desktop";
static NSString *const DRPlatformOSX = @"OSX";
static NSString *const DRPlatformWindowsDesktop = @"Windows";
static NSString *const DRPlatformChromebook = @"Chrome";

// ALL
D_EXTERN NSArray<NSString *> *DAllPlatforms(void);
static NSString *const DRPlatformAny = @"All";

D_EXTERN NSString *_Nullable DDeviceTypeForPlatform(NSString *);

D_EXTERN NSString *DNativePlatform(void);

static NSString *const DRSystemPlatformNative = @"System";
static NSString *const DRSystemMaterial = @"Material";
static NSString *const DRSystemFDS = @"FDS";

NS_ASSUME_NONNULL_END
