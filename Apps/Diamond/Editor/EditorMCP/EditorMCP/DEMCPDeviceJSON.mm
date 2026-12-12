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

#import "DEMCPDeviceJSON.h"

#import <DEDevice/DEDeviceInfo.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary<NSString *, id> *DEMCPDeviceJSON(DEDeviceInfo *device, NSString *_Nullable color)
{
  NSMutableDictionary<NSString *, id> *const json = [NSMutableDictionary dictionary];
  json[@"name"] = device.displayName ?: device.key ?: @"";
  json[@"key"] = device.key ?: @"";
  json[@"type"] = device.type;
  json[@"platform"] = device.platform;
  json[@"size"] = @{@"W" : @(device.screenSize.width), @"H" : @(device.screenSize.height)};
  json[@"scale"] = @(device.screenScale);
  NSArray<NSString *> *const colors = device.colors ?: @[];
  if (colors.count > 1) {
    NSArray<NSString *> *const sorted = [colors sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    json[@"colors"] = sorted;
    // As the device picker checks it: the stored color when the device has it, else Default, else the first.
    NSString *const stored = color;
    json[@"color"] = stored && [colors containsObject:stored]
      ? stored
      : ([colors containsObject:kDeviceDefaultColor] ? kDeviceDefaultColor : sorted.firstObject);
  }
  return json;
}

NS_ASSUME_NONNULL_END
