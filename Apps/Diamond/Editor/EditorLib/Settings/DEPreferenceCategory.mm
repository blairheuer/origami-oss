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

#import "DEPreferenceCategory.h"

NSString *const DEPreferenceCategoryGeneral = @"general";
NSString *const DEPreferenceCategoryCanvas = @"canvas";
NSString *const DEPreferenceCategoryGraph = @"graph";
NSString *const DEPreferenceCategoryViewer = @"viewer";
NSString *const DEPreferenceCategorySystems = @"systems";
NSString *const DEPreferenceCategoryExperiments = @"experiments";

@implementation DEPreferenceCategory {
  NSDictionary *_preferences;
  NSArray *_orderedSections;
}

+ (instancetype)newWithPreferencesBySection:(NSDictionary<NSString *, NSArray<DEEditablePreference *> *> *)preferences
{
  DEPreferenceCategory *category = [[self alloc] init];
  if (!category) {
    return nil;
  }

  category->_preferences = preferences;
  category->_orderedSections =
    [preferences.allKeys sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
  return category;
}

- (NSArray<NSString *> *)orderedSections
{
  return _orderedSections;
}

- (NSArray<DEEditablePreference *> *)preferencesForSection:(NSString *)section
{
  return _preferences[section];
}

- (BOOL)hasSections
{
  return _orderedSections.count > 0;
}

@end
