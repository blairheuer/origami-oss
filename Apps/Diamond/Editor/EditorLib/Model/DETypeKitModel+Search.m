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

#import "DETypeKitModel+Search.h"

#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETypeKitModel (Search)

- (nullable NSArray<NSString *> *)supportedColorStylesForTextStyle:(NSString *)textStyleIdentifier
                                                       forPlatform:(NSString *)platform
{
  DETypeKitModel *typeKitModel = self;
  DETextStyleModel *textStyle = typeKitModel.textStyles[textStyleIdentifier];

  DETextStyleConfigModel *textConfigModel = textStyle.platformStyles[platform];

  if (!textConfigModel) {
    return nil;
  }

  NSArray<NSString *> *supportedColors = textConfigModel.overrideSupportedColors;
  if (supportedColors.count == 0) {
    // If there's no platform specific colors, then just use default colors for text style
    supportedColors = textStyle.supportedColors;
  }

  return supportedColors;
}

@end

NS_ASSUME_NONNULL_END
