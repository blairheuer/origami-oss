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

#import "DEViewerController+DEAnalytics.h"

#import <Devices/FBAHDevice.h>
#import <EditorAnalytics/DEFalcoAnalyticsTypes.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/LiveSocket/FBAHConstant.h>

@implementation DEViewerController (DEAnalytics)
using namespace diamond;

- (NSDictionary *)analyticsUserInfoForRemoteViewer:(FBAHDevice *)device
{
  NSMutableDictionary *info = [NSMutableDictionary dictionary];
  info[@"connected_device_model"] = [self analyticsModelFromDevice:device];
  info[@"connected_device_size"] = [self analyticsSizeFromDevice:device];
  info[@"connected_device_density"] = [self analyticsDensityFromDevice:device];
  return [info copy];
}

- (NSString *)analyticsModelFromDevice:(FBAHDevice *)device
{
  return device.deviceInfo.model ?: @"Unknown Model";
}

- (NSDictionary<NSString *, NSNumber *> *)analyticsSizeFromDevice:(FBAHDevice *)device
{
  return DEAnalyticsSizeFromArray(device.deviceInfo.screenSize);
}

- (NSNumber *)analyticsDensityFromDevice:(FBAHDevice *)device
{
  return device.deviceInfo.screenScale ?: @1;
}

@end
