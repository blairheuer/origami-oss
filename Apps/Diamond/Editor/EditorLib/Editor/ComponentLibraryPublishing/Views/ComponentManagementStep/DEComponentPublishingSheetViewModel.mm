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

#import "DEComponentPublishingSheetViewModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel.h>

typedef NS_ENUM(NSUInteger, DEComponentPublishingSheetViewSectionType) {
  DEComponentPublishingSheetViewSectionTypeHeader,
  DEComponentPublishingSheetViewSectionTypeCategory,
};

#pragma mark - DEComponentPublishingSheetViewSectionModel

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEComponentPublishingSheetViewSectionModel : NSObject

@property (nonatomic, readonly) DEComponentPublishingSheetViewSectionType type;
@property (nonatomic, readonly, copy) NSString *name;
@property (nullable, nonatomic, readonly, copy) NSArray<DEComponent *> *components;

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithType:(DEComponentPublishingSheetViewSectionType)type
                        name:(NSString *)name
                  components:(nullable NSArray<DEComponent *> *)components NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END

@implementation DEComponentPublishingSheetViewSectionModel

- (instancetype)initWithType:(DEComponentPublishingSheetViewSectionType)type
                        name:(NSString *)name
                  components:(nullable NSArray<DEComponent *> *)components
{
  DEReportMustFixIfNil(name, @"name cannot be nil");
  self = [super init];
  if (!self) {
    return nil;
  }

  _type = type;
  _name = name;
  _components = components.copy;

  return self;
}

@end

#pragma mark - DEComponentPublishingSheetViewModel

@implementation DEComponentPublishingSheetViewModel {
  NSMutableArray<DEComponentPublishingSheetViewSectionModel *> *_sections;
}

- (instancetype)initWithComponents:(NSSet<DEComponent *> *)components
{
  self = [super init];
  if (!self) {
    return nil;
  }

  [self loadComponents:components];

  return self;
}

- (void)loadComponents:(NSSet<DEComponent *> *)components
{
  _sections = [NSMutableArray new];

  NSMutableDictionary<NSString *, NSMutableArray<DEComponent *> *> *tempLayersStorage = [NSMutableDictionary new];
  NSMutableDictionary<NSString *, NSMutableArray<DEComponent *> *> *tempPatchesStorage = [NSMutableDictionary new];
  NSMutableArray<NSString *> *layerCategories = [NSMutableArray new];
  NSMutableArray<NSString *> *patchCategories = [NSMutableArray new];

  for (DEComponent *component in components) {
    NSString *category = component.editorData.libraryInfo.category;
    if (category.length == 0) {
      category = NSLocalizedString(@"Other", @"Category name when no category has been assigned to a component");
    }

    if (component.type == DEPatchTypeLayer) { // Layer Components
      if (![layerCategories containsObject:category]) {
        [layerCategories addObject:category];
      }
      if (!tempLayersStorage[category]) {
        tempLayersStorage[category] = [NSMutableArray new];
      }
      [tempLayersStorage[category] addObject:component];
    } else { // Patch Components
      if (![patchCategories containsObject:category]) {
        [patchCategories addObject:category];
      }
      if (!tempPatchesStorage[category]) {
        tempPatchesStorage[category] = [NSMutableArray new];
      }
      [tempPatchesStorage[category] addObject:component];
    }
  }

  // Sort the categories alphabetically
  NSSortDescriptor *categorySortDescriptor = [NSSortDescriptor
    sortDescriptorWithKey:nil
                ascending:YES
               comparator:^(NSString *category1, NSString *category2) {
                 return [category1 compare:category2 options:NSNumericSearch | NSCaseInsensitiveSearch];
               }];
  [layerCategories sortUsingDescriptors:[NSArray arrayWithObject:categorySortDescriptor]];
  [patchCategories sortUsingDescriptors:[NSArray arrayWithObject:categorySortDescriptor]];

  // Sort the components per category alphabetically
  NSSortDescriptor *componentSortDescriptor = [NSSortDescriptor
    sortDescriptorWithKey:nil
                ascending:YES
               comparator:^(DEComponent *component1, DEComponent *component2) {
                 return [component1.name compare:component2.name options:NSNumericSearch | NSCaseInsensitiveSearch];
               }];
  for (NSString *key in tempLayersStorage) {
    [tempLayersStorage[key] sortUsingDescriptors:[NSArray arrayWithObject:componentSortDescriptor]];
  }
  for (NSString *key in tempPatchesStorage) {
    [tempPatchesStorage[key] sortUsingDescriptors:[NSArray arrayWithObject:componentSortDescriptor]];
  }

  // Set up the main data structure after sorting
  if (layerCategories.count > 0) {
    auto *header = [[DEComponentPublishingSheetViewSectionModel alloc]
      initWithType:DEComponentPublishingSheetViewSectionTypeHeader
              name:NSLocalizedString(@"Layer Components", @"Section title for components of Layer type")
        components:nil];
    [_sections addObject:header];
    for (NSString *category in layerCategories) {
      auto *section = [[DEComponentPublishingSheetViewSectionModel alloc]
        initWithType:DEComponentPublishingSheetViewSectionTypeCategory
                name:category
          components:tempLayersStorage[category]];
      [_sections addObject:section];
    }
  }
  if (patchCategories.count > 0) {
    auto *header = [[DEComponentPublishingSheetViewSectionModel alloc]
      initWithType:DEComponentPublishingSheetViewSectionTypeHeader
              name:NSLocalizedString(@"Patch Components", @"Section title for components of Patch type")
        components:nil];
    [_sections addObject:header];
    for (NSString *category in patchCategories) {
      auto *section = [[DEComponentPublishingSheetViewSectionModel alloc]
        initWithType:DEComponentPublishingSheetViewSectionTypeCategory
                name:category
          components:tempPatchesStorage[category]];
      [_sections addObject:section];
    }
  }
}

- (NSInteger)numberOfSections
{
  return _sections.count;
}

- (NSInteger)numberOfItemsInSection:(NSInteger)section
{
  if (section > _sections.count) {
    return 0;
  }

  return _sections[section].type == DEComponentPublishingSheetViewSectionTypeHeader
    ? 0
    : _sections[section].components.count;
}

- (NSString *)sectionForIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath.section > _sections.count) {
    return @"";
  }

  return _sections[indexPath.section].name;
}

- (nullable DEComponent *)itemForIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath.section > _sections.count) {
    return nil;
  }

  if (_sections[indexPath.section].type == DEComponentPublishingSheetViewSectionTypeHeader) {
    return nil;
  }

  if (indexPath.item < _sections[indexPath.section].components.count) {
    return _sections[indexPath.section].components[indexPath.item];
  }

  return nil;
}

- (NSIndexPath *)indexPathForItem:(DEComponent *)component
{
  // Starting at 1 as first section is a header with no components.
  for (int section = 1; section < _sections.count; section++) {
    if (_sections[section].type == DEComponentPublishingSheetViewSectionTypeHeader) {
      continue;
    }
    // Don't go thru all components if this is a section of a different type.
    if (_sections[section].components.firstObject.type != component.type) {
      continue;
    }
    for (int item = 0; item < _sections[section].components.count; item++) {
      if (_sections[section].components[item] == component) {
        return [NSIndexPath indexPathForItem:item inSection:section];
      }
    }
  }

  // Not found
  return nil;
}

- (BOOL)isIndexPathAHeaderSection:(NSIndexPath *)indexPath
{
  if (indexPath.section > _sections.count) {
    // It is actually neither but returning false just because. We are just preventing an out of bounds crash.
    return NO;
  }

  return _sections[indexPath.section].type == DEComponentPublishingSheetViewSectionTypeHeader;
}

@end
