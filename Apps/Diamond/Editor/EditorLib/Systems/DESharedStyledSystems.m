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

#import "DESharedStyledSystems.h"

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <Model/DEColorKitModel.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEColorUsageStyle.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DETypeKitModel+Search.h"

@interface DESharedStyledSystems ()
@property (nonatomic, copy) NSDictionary<NSString *, DEStyledSystemInfo *> *styledSystemMap;
@end

@implementation DESharedStyledSystems

- (BOOL)registerSystem:(DESystemInfoModel *)systemInfo
{
  if (systemInfo.textStyles.textStyles.count == 0) {
    // No text styles
    return NO;
  }

  if (systemInfo.colors.colors.count == 0 || systemInfo.colors.colorUsages.count == 0) {
    // No color styles
    return NO;
  }

  NSMutableDictionary<NSString *, DEStyledSystemInfo *> *systems = [(_styledSystemMap ?: @{}) mutableCopy];

  DEStyledSystemInfo *currentSystemInfo = systems[systemInfo.systemID];
  DETypeKitModel *currentTextStyle = currentSystemInfo.typeKitModel;
  DEColorKitModel *currentColorStyle = currentSystemInfo.colorKitModel;

  BOOL needToUpdate = NO;
  if (!currentTextStyle || currentTextStyle.version < systemInfo.textStyles.version) {
    currentTextStyle = systemInfo.textStyles;
    needToUpdate = YES;
  }

  if (!currentColorStyle || currentColorStyle.version < systemInfo.colors.version) {
    currentColorStyle = systemInfo.colors;
    needToUpdate = YES;
  }

  if (!needToUpdate) {
    return NO;
  }

  systems[systemInfo.systemID] = [[DEStyledSystemInfo alloc] initWithIdentifier:systemInfo.systemID
                                                                           name:systemInfo.name
                                                                  colorKitModel:currentColorStyle
                                                                   typeKitModel:currentTextStyle];
  _styledSystemMap = [systems copy];
  return YES;
}

- (NSDictionary<NSString *, DEStyledSystemInfo *> *)textStyledSystemsForPlatform:(NSString *)platform
{
  return [_styledSystemMap
    mapObjects:^DEStyledSystemInfo *(__unused NSString *key, DEStyledSystemInfo *system, __unused BOOL *stop) {
      DETypeKitModel *typeKitModel = system.typeKitModel;
      return [typeKitModel.supportedPlatforms containsObject:platform] ? system : nil;
    }];
}

- (DEStyledSystemInfo *)styledSystemWithIdentifier:(NSString *)identifier
{
  return _styledSystemMap[identifier];
}

@end
