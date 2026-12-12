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

#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleModel+JSON.h>
#import <Model/DETypeKitModel+JSON.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETypeKitModel (JSON)
static NSString *const DETypeKitVersionKey = @"version";
static NSString *const DETypeKitTextStyleCategories = @"textStyleCategories";
static NSString *const DETextStyleCategoryTextStyles = @"textStyles";
static NSString *const DETextStyleCategoryName = @"name";

- (instancetype)initWithVersion:(NSUInteger)version
            textStyleCategories:(NSArray<DETextStyleCategory *> *)textStyleCategories
{
  NSMutableDictionary<NSString *, DETextStyleModel *> *textStyles = [NSMutableDictionary dictionary];
  NSMutableSet<NSString *> *platforms = [NSMutableSet new];

  for (DETextStyleCategory *category in textStyleCategories) {
    for (DETextStyleModel *model in category.textStyles) {
      textStyles[model.identifier] = model;
      [platforms addObjectsFromArray:model.platformStyles.allKeys];
    }
  }

  return [self initWithVersion:version
           textStyleCategories:textStyleCategories
                    textStyles:textStyles
            supportedPlatforms:platforms];
}

+ (DETypeKitModel *)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
{
  NSUInteger version = [json[DETypeKitVersionKey] integerValue];
  NSArray<NSDictionary<NSString *, id> *> *categoriesJSON = json[DETypeKitTextStyleCategories];

  NSArray<DETextStyleCategory *> *textCategories =
    [categoriesJSON mapObjects:^(NSDictionary<NSString *, id> *value, NSUInteger idx, BOOL *stop) {
      NSArray<NSDictionary<NSString *, id> *> *textStylesJSON = value[DETextStyleCategoryTextStyles];
      NSArray<DETextStyleModel *> *categoryTextStyles =
        [textStylesJSON mapObjects:^(NSDictionary<NSString *, id> *styleValue, NSUInteger styleIdx, BOOL *styleStop) {
          DETextStyleModel *model = [DETextStyleModel fromDictionaryRepresentation:styleValue];
          if (model.identifier) {
          } else {
            model = nil;
          }
          return model;
        }];
      return [[DETextStyleCategory alloc] initWithName:value[DETextStyleCategoryName] textStyles:categoryTextStyles];
    }];

  return [[DETypeKitModel alloc] initWithVersion:version textStyleCategories:textCategories];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  return @{
    DETypeKitVersionKey : @(self.version),
    DETypeKitTextStyleCategories : [self dictionaryRepresentationOfCategories],
  };
}

- (NSArray<NSDictionary<NSString *, id> *> *)dictionaryRepresentationOfCategories
{
  return [self.textStyleCategories mapObjects:^(DETextStyleCategory *category, NSUInteger idx, BOOL *stop) {
    return @ {
      DETextStyleCategoryName : category.name ?: @"",
      DETextStyleCategoryTextStyles : [self.class textStylesToArrayDictionary:category.textStyles]
    };
  }];
}

+ (NSArray<NSDictionary<NSString *, id> *> *)textStylesToArrayDictionary:(NSArray<DETextStyleModel *> *)textStyles
{
  return [textStyles mapObjects:^(DETextStyleModel *model, NSUInteger idx, BOOL *stop) {
    return model.dictionaryRepresentation;
  }];
}

@end

NS_ASSUME_NONNULL_END
