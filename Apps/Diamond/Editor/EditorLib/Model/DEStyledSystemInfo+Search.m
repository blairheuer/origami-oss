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

#import "DEStyledSystemInfo+Search.h"

#import <Model/DEColorKitModel.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEColorUsageStyle.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEColorUsageStyleAndModel.h"
#import "DETypeKitModel+Search.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEStyledSystemInfo (Search)
- (NSArray<DEColorUsageStyleAndModel *> *)colorsForTextStyle:(NSString *)textStyleIdentifier
                                                 forPlatform:(NSString *)platform
{
  DEStyledSystemInfo *system = self;
  DETypeKitModel *typeKitModel = system.typeKitModel;

  NSArray<NSString *> *supportedColors = [typeKitModel supportedColorStylesForTextStyle:textStyleIdentifier
                                                                            forPlatform:platform];
  return [supportedColors map:^(NSString *colorId) {
    return [self colorFromColorUsageIdentifier:colorId];
  }];
}

- (DEColorUsageStyleAndModel *)colorFromColorUsageIdentifier:(NSString *)identifier
{
  DEStyledSystemInfo *system = self;
  DEColorKitModel *colorKitModel = system.colorKitModel;
  DEColorUsageStyle *usageStyle = colorKitModel.colorUsages[identifier];
  DEColorStyleModel *color = colorKitModel.colors[usageStyle.colorIdentifier];
  return [[DEColorUsageStyleAndModel alloc] initWithUsageStyle:usageStyle styleModel:color];
}

@end

NS_ASSUME_NONNULL_END
