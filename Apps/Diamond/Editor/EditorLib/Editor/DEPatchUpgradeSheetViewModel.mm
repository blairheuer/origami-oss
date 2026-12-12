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

#import "DEPatchUpgradeSheetViewModel.h"

#import <EditorLib/DEPatchLibraryInfo.h>
#import <Model/DEColorKitModel.h>
#import <Model/DETypeKitModel.h>

@implementation DEPatchUpgradeSheetViewModel {
  NSArray<NSString *> *_sectionNames;
  NSMutableArray<NSMutableArray<DEPatchUpgradeItem *> *> *_sectionIndexToData;
}

- (void)loadPrototypes:(NSArray<DEPatchLibraryMain *> *)prototypesToUpgrade
             andStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)stylesToUpgrade
{
  // sort the items into their sections and categories
  NSMutableArray<NSString *> *sections = [NSMutableArray new];
  NSMutableDictionary<NSString *, NSMutableDictionary<NSString *, NSMutableArray<DEPatchUpgradeItem *> *> *>
    *sectionsToCategoriesToData = [NSMutableDictionary new];

  // temporary dictionaries to store color and text style models for each DEStyledSystemInfo
  NSMutableDictionary<DEStyledSystemInfo *, NSMutableOrderedSet<DEPatchUpgradeItem *> *>
    *styledSystemInfoToColorStyleModels = [NSMutableDictionary new];
  NSMutableDictionary<DEStyledSystemInfo *, NSMutableOrderedSet<DEPatchUpgradeItem *> *>
    *styledSystemInfoToTextStyleModels = [NSMutableDictionary new];

  void (^addData)(NSString *, NSString *, DEPatchUpgradeItem *) =
    ^void(NSString *section, NSString *category, DEPatchUpgradeItem *data) {
      if (![sections containsObject:section]) {
        [sections addObject:section];
        [sectionsToCategoriesToData setValue:[NSMutableDictionary new] forKey:section];
      }
      if (!sectionsToCategoriesToData[section][category]) {
        [sectionsToCategoriesToData[section] setValue:[NSMutableArray new] forKey:category];
      }
      [sectionsToCategoriesToData[section][category] addObject:data];
    };

  for (DEPatchLibraryMain *prototype in prototypesToUpgrade) {
    NSString *section = prototype.libraryInfo.pickerSource;
    if (section == nil) {
      section = @"Other";
    }
    NSString *category = prototype.libraryInfo.category;
    if (category == nil) {
      category = @"Other";
    }
    addData(section, category, [DEPatchUpgradeItem patchLibraryMainWithPatchLibraryMain:prototype]);
  }

  NSString *stylesCategory = @"Styles";
  for (NSString *system in stylesToUpgrade) {
    NSString *section = system;
    if (section == nil) {
      section = @"Other";
    }
    DEStyledSystemInfo *styledSystemInfo = stylesToUpgrade[system];
    addData(section,
            stylesCategory,
            [DEPatchUpgradeItem styledSystemInfoWithStyledSystemInfo:styledSystemInfo system:section]);

    // store and sort the color styles in the style
    styledSystemInfoToColorStyleModels[styledSystemInfo] = [NSMutableOrderedSet new];
    for (NSString *key in styledSystemInfo.colorKitModel.colors) {
      DEPatchUpgradeItem *colorItem =
        [DEPatchUpgradeItem colorStyleModelWithColorStyleModel:styledSystemInfo.colorKitModel.colors[key]];
      [styledSystemInfoToColorStyleModels[styledSystemInfo] addObject:colorItem];
    }
    NSSortDescriptor *colorStyleSortDescriptor =
      [NSSortDescriptor sortDescriptorWithKey:nil
                                    ascending:YES
                                   comparator:^(DEPatchUpgradeItem *item1, DEPatchUpgradeItem *item2) {
                                     __block NSString *name1;
                                     __block NSString *name2;
                                     [item1
                                       matchCategory:^(NSString *categoryName) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       styledSystemInfo:^(DEStyledSystemInfo *style, NSString *systemName) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
                                         name1 = colorStyleModel.title;
                                       }
                                       textStyleModel:^(DETextStyleModel *textStyleModel) {
                                         // no-op, only sorting DEColorStyleModel
                                       }];
                                     [item2
                                       matchCategory:^(NSString *categoryName) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       styledSystemInfo:^(DEStyledSystemInfo *style, NSString *systemName) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
                                         name2 = colorStyleModel.title;
                                       }
                                       textStyleModel:^(DETextStyleModel *textStyleModel) {
                                         // no-op, only sorting DEColorStyleModel
                                       }];
                                     return [name1 compare:name2 options:NSNumericSearch | NSCaseInsensitiveSearch];
                                   }];
    [styledSystemInfoToColorStyleModels[styledSystemInfo]
      sortUsingDescriptors:[NSArray arrayWithObject:colorStyleSortDescriptor]];

    // store and sort the text styles in the style
    styledSystemInfoToTextStyleModels[styledSystemInfo] = [NSMutableOrderedSet new];
    for (NSString *key in styledSystemInfo.typeKitModel.textStyles) {
      DEPatchUpgradeItem *textStyleItem =
        [DEPatchUpgradeItem textStyleModelWithTextStyleModel:styledSystemInfo.typeKitModel.textStyles[key]];
      [styledSystemInfoToTextStyleModels[styledSystemInfo] addObject:textStyleItem];
    }
    NSSortDescriptor *textStyleSortDescriptor =
      [NSSortDescriptor sortDescriptorWithKey:nil
                                    ascending:YES
                                   comparator:^(DEPatchUpgradeItem *item1, DEPatchUpgradeItem *item2) {
                                     __block NSString *name1;
                                     __block NSString *name2;
                                     [item1
                                       matchCategory:^(NSString *categoryName) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       styledSystemInfo:^(DEStyledSystemInfo *style, NSString *systemName) {
                                         // no-op, only sorting DEColorStyleModel
                                       }
                                       colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
                                         name1 = colorStyleModel.title;
                                       }
                                       textStyleModel:^(DETextStyleModel *textStyleModel) {
                                         name1 = textStyleModel.title;
                                       }];
                                     [item2
                                       matchCategory:^(NSString *categoryName) {
                                         // no-op, only sorting DETextStyleModel
                                       }
                                       patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
                                         // no-op, only sorting DETextStyleModel
                                       }
                                       styledSystemInfo:^(DEStyledSystemInfo *style, NSString *systemName) {
                                         // no-op, only sorting DETextStyleModel
                                       }
                                       colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
                                         // no-op, only sorting DETextStyleModel
                                       }
                                       textStyleModel:^(DETextStyleModel *textStyleModel) {
                                         name2 = textStyleModel.title;
                                       }];
                                     return [name1 compare:name2 options:NSNumericSearch | NSCaseInsensitiveSearch];
                                   }];
    [styledSystemInfoToTextStyleModels[styledSystemInfo]
      sortUsingDescriptors:[NSArray arrayWithObject:textStyleSortDescriptor]];
  }

  // sort the sections and insert Origami first
  [sections sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
  if ([sections containsObject:@"Origami"]) {
    [sections removeObject:@"Origami"];
    [sections insertObject:@"Origami" atIndex:0];
  }

  _sectionNames = [NSArray arrayWithArray:sections];
  _sectionIndexToData = [NSMutableArray new];

  for (int i = 0; i < _sectionNames.count; i++) {
    NSString *section = _sectionNames[i];
    NSMutableArray *sectionItems = [NSMutableArray new];
    for (NSString *category in sectionsToCategoriesToData[section]) {
      DEPatchUpgradeItem *categoryItem = [DEPatchUpgradeItem categoryWithCategory:category];
      [sectionItems addObject:categoryItem];

      // sort the data items alphabetically and add to model
      NSSortDescriptor *upgradeItemSortDescriptor =
        [NSSortDescriptor sortDescriptorWithKey:nil
                                      ascending:YES
                                     comparator:^(DEPatchUpgradeItem *item1, DEPatchUpgradeItem *item2) {
                                       __block NSString *name1;
                                       __block NSString *name2;

                                       [item1
                                         matchCategory:^(NSString *categoryName) {
                                           // no-op, only sorting DEPatchLibraryMain and DEStyledSystemInfo
                                         }
                                         patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
                                           name1 = patchLibraryMain.libraryInfo.name;
                                         }
                                         styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
                                           name1 = @"Colors & Text Styles";
                                         }
                                         colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
                                           // no-op, only sorting DEPatchLibraryMain and DEStyledSystemInfo
                                         }
                                         textStyleModel:^(DETextStyleModel *textStyleModel) {
                                           // no-op, only sorting DEPatchLibraryMain and DEStyledSystemInfo
                                         }];

                                       [item2
                                         matchCategory:^(NSString *categoryName) {
                                           // no-op, only sorting DEPatchLibraryMain and DEStyledSystemInfo
                                         }
                                         patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
                                           name2 = patchLibraryMain.libraryInfo.name;
                                         }
                                         styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
                                           name2 = @"Colors & Text Styles";
                                         }
                                         colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
                                           // no-op, only sorting DEPatchLibraryMain and DEStyledSystemInfo
                                         }
                                         textStyleModel:^(DETextStyleModel *textStyleModel) {
                                           // no-op, only sorting DEPatchLibraryMain and DEStyledSystemInfo
                                         }];

                                       return [name1 compare:name2 options:NSNumericSearch | NSCaseInsensitiveSearch];
                                     }];
      [sectionsToCategoriesToData[section][category]
        sortUsingDescriptors:[NSArray arrayWithObject:upgradeItemSortDescriptor]];

      for (DEPatchUpgradeItem *patchUpgradeItem in sectionsToCategoriesToData[section][category]) {
        [patchUpgradeItem
          matchCategory:^(NSString *categoryName) {
            [sectionItems addObject:patchUpgradeItem];
          }
          patchLibraryMain:^(DEPatchLibraryMain *patchLibraryMain) {
            [sectionItems addObject:patchUpgradeItem];
          }
          styledSystemInfo:^(DEStyledSystemInfo *styledSystemInfo, NSString *system) {
            [sectionItems addObject:patchUpgradeItem];
            [sectionItems addObjectsFromArray:styledSystemInfoToColorStyleModels[styledSystemInfo].array];
            [sectionItems addObjectsFromArray:styledSystemInfoToTextStyleModels[styledSystemInfo].array];
          }
          colorStyleModel:^(DEColorStyleModel *colorStyleModel) {
            // no-op, these don't exist in sectionsToCategoriesToData
          }
          textStyleModel:^(DETextStyleModel *textStyleModel) {
            // no-op, these don't exist in sectionsToCategoriesToData
          }];
      }
    }
    [_sectionIndexToData addObject:sectionItems];
  }
}

- (NSInteger)numberOfSections
{
  return _sectionNames.count;
}

- (NSInteger)numberOfItemsInSection:(NSInteger)section
{
  return _sectionIndexToData[section].count;
}

- (DEPatchUpgradeItem *)itemForIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath == nil) {
    return nil;
  }

  return _sectionIndexToData[indexPath.section][indexPath.item];
}

- (NSString *)sectionForIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath == nil) {
    return nil;
  }

  return _sectionNames[indexPath.section];
}

- (void)selectFirstItem
{
  if (_sectionNames.count <= 0) {
    return;
  }

  _selectedItem = [self itemForIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]];
}

@end
