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

#import "DEColorKitModel+JSON.h"

#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEColorUsageStyle.h>
#import <Utils/NSDictionary+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const DEColorKitVersionKey = @"version";
static NSString *const DEColorKitColorsKey = @"colors";
static NSString *const DEColorKitColorUsagesKey = @"colorUsages";

static NSString *const DEColorUsageIdentifierKey = @"identifier";
static NSString *const DEColorUsageNameKey = @"name";
static NSString *const DEColorUsageColorKey = @"color";

@implementation DEColorKitModel (JSON)

+ (instancetype)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
{
  NSInteger version = [json[DEColorKitVersionKey] integerValue];

  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *colorsRep = json[DEColorKitColorsKey];
  NSDictionary<NSString *, DEColorStyleModel *> *colors =
    [colorsRep mapObjects:^(NSString *key, NSDictionary<NSString *, id> *value, BOOL *stop) {
      return [DEColorStyleModel fromJSONDictionaryRepresentation:value withIdentifier:key];
    }];

  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *colorUsagesRep = json[DEColorKitColorUsagesKey];
  NSDictionary<NSString *, DEColorUsageStyle *> *usages =
    [colorUsagesRep mapObjects:^(NSString *key, NSDictionary<NSString *, id> *value, BOOL *stop) {
      return [[DEColorUsageStyle alloc] initWithIdentifier:key
                                                      name:value[DEColorUsageNameKey]
                                           colorIdentifier:value[DEColorUsageColorKey]];
    }];

  return [[DEColorKitModel alloc] initWithVersion:version
                                           colors:colors
                                      colorUsages:usages
                                          palette:nil]; // Parse this when we support full color kit integration
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  return @{
    DEColorKitVersionKey : @(self.version),
    DEColorKitColorsKey : [self.colors mapObjects:^(NSString *key, DEColorStyleModel *model, BOOL *stop) {
      return model.dictionaryRepresentation;
    }],
    DEColorKitColorUsagesKey : self.colorUsagesToDictionaryRepresentation,
  };
}

- (NSDictionary<NSString *, id> *)colorUsagesToDictionaryRepresentation
{
  NSMutableDictionary<NSString *, id> *dict = [@{} mutableCopy];
  for (NSString *identifier in self.colorUsages) {
    DEColorUsageStyle *style = self.colorUsages[identifier];
    dict[identifier] = @{DEColorUsageColorKey : style.colorIdentifier, DEColorUsageNameKey : style.name};
  }
  return dict;
}

@end

NS_ASSUME_NONNULL_END
