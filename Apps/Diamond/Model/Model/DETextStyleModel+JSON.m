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

#import <Model/DEColorUsageStyle.h>
#import <Model/DETextStyleConfigModel+JSON.h>
#import <Model/DETextStyleModel+JSON.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DETextStyleConfigModel+JSON.h"

@implementation DETextStyleModel (JSON)
static NSString *const DETypeStyleIdentifierKey = @"identifier";
static NSString *const DETypeStyleNameKey = @"name";
static NSString *const DETypeStyleSupportedColorsKey = @"supportedColors";
static NSString *const DETypeStylePlatformStylesKey = @"platformStyles";
static NSString *const DEColorUsageStyleIdentifierKey = @"identifier";
static NSString *const DEColorUsageStyleNameKey = @"name";

+ (DETextStyleModel *)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
{
  NSString *title = json[DETypeStyleNameKey];
  NSString *identifier = json[DETypeStyleIdentifierKey];
  NSDictionary<NSString *, id> *platformStylesDict = json[DETypeStylePlatformStylesKey];
  NSDictionary<NSString *, DETextStyleConfigModel *> *platformStyles =
    [platformStylesDict mapObjects:^(NSString *key, NSDictionary<NSString *, id> *value, BOOL *stop) {
      return [DETextStyleConfigModel fromDictionaryRepresentation:value
                                                   withIdentifier:identifier
                                                        withTitle:title
                                                     withPlatform:key];
    }];

  return [[DETextStyleModel alloc] initWithIdentifier:identifier
                                                title:title
                                      supportedColors:json[DETypeStyleSupportedColorsKey] ?: @[]
                                       platformStyles:platformStyles];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  return @{
    DETypeStyleIdentifierKey : self.identifier ?: @"",
    DETypeStyleNameKey : self.title ?: @"",
    DETypeStyleSupportedColorsKey : self.supportedColors ?: @[],
    DETypeStylePlatformStylesKey :
      [self.platformStyles mapObjects:^(NSString *key, DETextStyleConfigModel *style, BOOL *stop) {
        return style.dictionaryRepresentation;
      }],
  };
}

@end
