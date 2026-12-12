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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DETextStyleConfigModel+JSON.h>
#import <diamond/text/DTTextBuilder.h>

static NSString *const DETextStyleConFBTetraFontName = @"font";
static NSString *const DETextStyleConFBTetraFontSize = @"size";
static NSString *const DETextStyleConfigLineSpacing = @"lineSpacing";
static NSString *const DETextStyleConFBTetraFontWeight = @"weight";
static NSString *const DETextStyleConfigCharacterSpacing = @"characterSpacing";
static NSString *const DETextStyleConfigSupportedColors = @"supportedColors";

@implementation DETextStyleConfigModel (JSON)
+ (DETextStyleConfigModel *)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
                                          withIdentifier:(NSString *)identifier
                                               withTitle:(NSString *)title
                                            withPlatform:(NSString *)platform
{
  // Default to auto character spacing if not specified
  CGFloat characterSpacing = kDTTextAutoCharacterSpacingSentinelValue;
  if (json[DETextStyleConfigCharacterSpacing] != nil) {
    characterSpacing = [json[DETextStyleConfigCharacterSpacing] floatValue];
  }

  return [[DETextStyleConfigModel alloc] initWithIdentifier:identifier
                                                   platform:platform
                                                      title:title
                                                   fontName:json[DETextStyleConFBTetraFontName]
                                                     weight:json[DETextStyleConFBTetraFontWeight]
                                                   fontSize:[json[DETextStyleConFBTetraFontSize] floatValue]
                                                lineSpacing:[json[DETextStyleConfigLineSpacing] floatValue]
                                           characterSpacing:characterSpacing
                                    overrideSupportedColors:json[DETextStyleConfigSupportedColors] ?: @[]];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  NSMutableDictionary<NSString *, id> *dictionary = [@{} mutableCopy];
  dictionary[DETextStyleConFBTetraFontName] = self.fontName ?: @"";
  dictionary[DETextStyleConFBTetraFontWeight] = self.weight ?: @"";
  dictionary[DETextStyleConFBTetraFontSize] = @(self.fontSize);
  dictionary[DETextStyleConfigLineSpacing] = @(self.lineSpacing);
  dictionary[DETextStyleConfigCharacterSpacing] = @(self.characterSpacing);
  if (self.overrideSupportedColors.count > 0) {
    dictionary[DETextStyleConfigSupportedColors] = self.overrideSupportedColors;
  }

  return dictionary;
}

@end
