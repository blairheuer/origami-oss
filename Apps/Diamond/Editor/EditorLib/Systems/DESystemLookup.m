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

#import "DESystemLookup.h"

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

@implementation DESystemLookup {
  NSDictionary<NSString *, DESystemInfoModel *> *_infoMap;
}

+ (instancetype)lookupWithSystemInfoModelsByPrototype:(NSDictionary<NSString *, DESystemInfoModel *> *)systemInfoMap
{
  DESystemLookup *lookup = [[self alloc] init];
  if (!lookup) {
    return nil;
  }

  lookup->_infoMap = [systemInfoMap copy];

  return lookup;
}

- (NSImage *)systemIconForPrototype:(NSString *)prototype scale:(CGFloat)scale useLargePreview:(BOOL)largePreview
{
  DESystemInfoModel *model = _infoMap[prototype];
  if (!model) {
    return nil;
  }

  if (largePreview) {
    return [model largeIconImageForScale:scale];
  }
  return [model smallIconImageForScale:scale];
}

- (NSString *)componentCategoryForPrototype:(NSString *)prototype
{
  DESystemInfoModel *model = _infoMap[prototype];
  if (!model) {
    return nil;
  }
  return model.name;
}

- (DESystemInfoModel *)systemInfoForComponentPrototype:(NSString *)prototype
{
  DESystemInfoModel *model = _infoMap[prototype];
  return model;
}

- (DESystemInfoModel *)systemInfoForSystemID:(NSString *)systemID
{
  return [_infoMap.allValues
    de_firstObjectPassingTest:^BOOL(DESystemInfoModel *_Nonnull model, NSUInteger idx, BOOL *_Nonnull stop) {
      return [model.systemID isEqualToString:systemID];
    }];
}

- (NSDictionary<NSString *, NSDictionary<NSString *, NSImage *> *> *)systemsWithIconImagesByScale
{
  return
    [_infoMap mapObjects:^id _Nullable(NSString *_Nonnull key, DESystemInfoModel *_Nonnull obj, BOOL *_Nonnull stop) {
      if (obj.iconImagesByScale.count >
          0) { // Exclude empty dictionaries, so their presence / absence doesn't affect equality checks
        return obj.iconImagesByScale;
      }
      return nil;
    }];
}

- (NSSet<NSString *> *)keysOfDifferentSystemIconsThan:(nullable DESystemLookup *)otherSystemLookup
{
  // Most systems have no icons, so this will let us filter out the ones that don't and compare only the ones that do
  NSDictionary *systemsWithIcons = [self systemsWithIconImagesByScale] ?: @{};
  NSDictionary *otherSystemsWithIcons = [otherSystemLookup systemsWithIconImagesByScale] ?: @{};

  __block NSMutableSet *difference = [NSMutableSet set];
  [otherSystemsWithIcons
    enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, id _Nonnull obj, BOOL *_Nonnull stop) {
      id obj2 = systemsWithIcons[key];
      if (![obj isEqual:obj2]) {
        [difference addObject:key];
      }
    }];

  [systemsWithIcons enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, id _Nonnull obj, BOOL *_Nonnull stop) {
    id obj2 = otherSystemsWithIcons[key];
    if (!obj2) {
      [difference addObject:key];
    }
  }];

  return [difference copy];
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

@end
