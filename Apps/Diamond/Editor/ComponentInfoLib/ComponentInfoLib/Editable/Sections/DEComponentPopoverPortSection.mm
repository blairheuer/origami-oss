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

#import "DEComponentPopoverPortSection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <ViewUtils/DEComponentDetailAction.h>

#import "DEComponentPopoverPortCategorySection.h"

NSString *const kDefaultCategory = @"General";

@implementation DEComponentPopoverPortSection {
  NSString *_title;
  NSArray<DEComponentPopoverPortCategorySection *> *_categorySections;
}

- (instancetype)initWithTitle:(NSString *)title
                      isInput:(BOOL)isInput
                        ports:(NSArray<DEPortModel *> *)ports
              defaultPortName:(NSString *)defaultPortName
        surfacePortCategories:(BOOL)surfacePortCategories
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _title = title;
  _isInput = isInput;
  _defaultPortName = defaultPortName;
  _surfacePortCategories = surfacePortCategories;
  _ports = ports;

  NSMutableDictionary<NSString *, NSMutableArray<DEPortModel *> *> *categoryToPorts = [NSMutableDictionary new];

  NSMutableArray<NSString *> *orderedCategories = [NSMutableArray new];

  for (DEPortModel *port in ports) {
    if (port.editorData.globalVariableProxy) {
      // Do not display any ports that are global variable proxies
      continue;
    }
    if (port.editorData.category && _surfacePortCategories) {
      if (![orderedCategories containsObject:port.editorData.category]) {
        [orderedCategories addObject:port.editorData.category];
      }
      [DEComponentPopoverPortSection addPort:port toCategory:port.editorData.category inMap:categoryToPorts];
    } else {
      [DEComponentPopoverPortSection addPort:port toCategory:kDefaultCategory inMap:categoryToPorts];
    }
  }

  NSMutableArray<DEComponentPopoverPortCategorySection *> *categorySections = [NSMutableArray new];

  [categoryToPorts enumerateKeysAndObjectsUsingBlock:^(
                     NSString *_Nonnull key, NSMutableArray<DEPortModel *> *_Nonnull obj, BOOL *_Nonnull stop) {
    DEComponentPopoverPortCategorySection *section =
      [[DEComponentPopoverPortCategorySection alloc] initWithTitle:key
                                                           isInput:self->_isInput
                                                             ports:[obj copy]
                                                   defaultPortName:defaultPortName
                                                 isDefaultCategory:[key isEqualToString:kDefaultCategory]];
    [categorySections addObject:section];
  }];
  [categorySections sortUsingComparator:^NSComparisonResult(DEComponentPopoverPortCategorySection *_Nonnull obj1,
                                                            DEComponentPopoverPortCategorySection *_Nonnull obj2) {
    // Check general above all else
    if ([obj1.sectionTitle isEqualToString:kDefaultCategory]) {
      return NSOrderedAscending;
    } else if ([obj2.sectionTitle isEqualToString:kDefaultCategory]) {
      return NSOrderedDescending;
    } else if ([orderedCategories indexOfObject:obj2.sectionIdentifier] < [orderedCategories
                                                                            indexOfObject:obj1.sectionIdentifier]) {
      return NSOrderedDescending;
    } else {
      return NSOrderedSame;
    }
  }];
  _categorySections = [categorySections copy];

  return self;
}

+ (void)addPort:(DEPortModel *)port
     toCategory:(NSString *)category
          inMap:(NSMutableDictionary<NSString *, NSMutableArray<DEPortModel *> *> *)categoryToPorts
{
  if (NSMutableArray *portsInCategory = [categoryToPorts objectForKey:category]) {
    [portsInCategory addObject:port];
  } else {
    [categoryToPorts setObject:[NSMutableArray arrayWithArray:@[ port ]] forKey:category];
  }
}

- (NSArray<NSString *> *)categories
{
  // Exclude the "general" category
  NSMutableArray<NSString *> *categories = [NSMutableArray new];
  for (DEComponentPopoverPortCategorySection *category in _categorySections) {
    if (!category.isDefaultCategory) {
      [categories addObject:category.sectionTitle];
    }
  }
  return categories;
}

- (NSString *)uniqueNameForCategory
{
  NSString *initial = @"New Category";
  NSString *next = initial;
  NSUInteger dedupeInt = 0;
  NSUInteger idx = 0;
  while (idx < _categorySections.count) {
    DEComponentPopoverPortCategorySection *category = _categorySections[idx];
    if ([category.sectionTitle isEqualToString:next]) {
      next = [NSString stringWithFormat:@"%@ (%lu)", initial, ++dedupeInt];
      // Reset the loop for a new unique title
      idx = 0;
    } else {
      ++idx;
    }
  }
  return next;
}

- (BOOL)defaultCategoryExists
{
  for (DEComponentPopoverPortCategorySection *category in _categorySections) {
    if (category.isDefaultCategory) {
      return YES;
    }
  }
  return NO;
}

- (NSString *)sectionIdentifier
{
  return _title;
}

- (NSString *)sectionTitle
{
  return _title;
}

- (NSString *)defaultItemName
{
  return _defaultPortName;
}

- (NSUInteger)numberOfRowsInSection
{
  return _surfacePortCategories ? _categorySections.count : _categorySections.firstObject.numberOfRowsInSection;
}

- (id)representedObjectForRowAtIndex:(NSUInteger)index
{
  return _surfacePortCategories ? _categorySections[index]
                                : [_categorySections.firstObject representedObjectForRowAtIndex:index];
}

- (NSUInteger)identifierForRowAtIndex:(NSUInteger)index
{
  if (_surfacePortCategories) {
    DEReportMustFix(@"This method should not be called if the rows are also DEComponentDetailSections");
    return DEIdentifierInvalid;
  } else {
    return [_categorySections.firstObject identifierForRowAtIndex:index];
  }
}

- (nonnull NSString *)titleForRowAtIndex:(NSUInteger)index
{
  return _surfacePortCategories ? _categorySections[index].sectionTitle
                                : [_categorySections.firstObject titleForRowAtIndex:index];
}

+ (NSString *)addPortActionIdentifier
{
  return @"add-port";
}

+ (NSString *)deleteActionIdentifier
{
  return @"delete-port";
}

+ (NSString *)showDuplicateDeleteMenuIdentifier
{
  return @"duplicate-delete-menu";
}

- (DEComponentDetailAction *)actionForSection
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.addPortActionIdentifier
                                                  icon:[NSImage imageNamed:@"plus_circle"]
                                       showOnlyOnHover:NO];
}

- (DEComponentDetailAction *)actionForRowAtIndex:(NSUInteger)index
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.deleteActionIdentifier
                                                  icon:[NSImage imageNamed:@"trash"]
                                       showOnlyOnHover:YES];
}

- (DEComponentDetailAction *)altActionForRowAtIndex:(NSUInteger)index
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.showDuplicateDeleteMenuIdentifier
                                                  icon:nil
                                       showOnlyOnHover:YES];
}

@end
