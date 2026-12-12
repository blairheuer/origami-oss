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

#import "DEEditablePreference.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreference+Mutations.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DEPreferenceCategory.h"

NS_ASSUME_NONNULL_BEGIN
@implementation DEEditablePreference

+ (instancetype)newWithPreference:(DEPreference *)preference
{
  // Set the about to the description and add warning about restart required, if needed.
  NSString *about = preference.desc;
  if (preference.restartRequired) {
    NSString *restartRequired = @"Restart Required";
    about = about.length ? [about stringByAppendingFormat:@" (%@)", restartRequired] : restartRequired;
  }

  // Determine the rest of the settings based on options and type.
  DEPreferenceDisplayStyle displayStyle = DEPreferenceDisplayStyleNone;
  DETitleOptionsBlock titleOptionsBlock = NULL;
  NSArray<NSNumber *> *options = nil;
  if (preference.options) {
    // If there are options set in the preference, then display as a radio style.
    displayStyle = DEPreferenceDisplayStyleRadio;

    options = [preference.options map:^id(DEPreferenceOption *option) {
      return option.value;
    }];

    titleOptionsBlock = ^NSString *(id optionValue) {
      // Find the item that matches this option value and return the name.
      __block NSString *title = @"Unknown";
      [preference.options
        enumerateObjectsUsingBlock:^(DEPreferenceOption *_Nonnull option, NSUInteger idx, BOOL *_Nonnull stop) {
          if (option.value == optionValue) {
            title = option.name;
            *stop = YES;
          }
        }];
      return title;
    };
  } else {
    // If no options, then choose style based on preference type.
    switch (preference.type) {
      case DEPreferenceTypeBool:
        displayStyle = DEPreferenceDisplayStyleCheckbox;
        break;
      case DEPreferenceTypeColor:
        displayStyle = DEPreferenceDisplayStyleColorWell;
        break;
      case DEPreferenceTypeString:
      case DEPreferenceTypeInteger:
      case DEPreferenceTypeUnsignedInteger:
      case DEPreferenceTypeFloat:
      case DEPreferenceTypeNumber:
      case DEPreferenceTypeOther:
      default:
        DEReportMustFix(@"Unable to create a preference of this type with newWithPreference:.");
        return nil;
    }
  }

  return [self newWithName:preference.name
                     about:about
                     value:preference.currentValue
              displayStyle:displayStyle
                   options:options
         titleOptionsBlock:titleOptionsBlock
        setPreferenceBlock:preference.valueSetterBlock];
}

+ (instancetype)newWithName:(NSString *)name
                      about:(nullable NSString *)about
                      value:(id)value
               displayStyle:(DEPreferenceDisplayStyle)displayStyle
                    options:(nullable NSArray<NSNumber *> *)options
          titleOptionsBlock:(nullable DETitleOptionsBlock)titleOptionsBlock
         setPreferenceBlock:(DESetPreferenceValueBlock)setPreferenceBlock
{
  DEEditablePreference *preference = [[self alloc] init];
  if (!preference) {
    return nil;
  }

  preference->_name = [name copy];
  preference->_about = [about copy];
  preference->_value = value;
  preference->_displayStyle = displayStyle;
  preference->_setPreferenceBlock = [setPreferenceBlock copy];
  preference->_options = [options copy];
  preference->_titleOptionsBlock = [titleOptionsBlock copy];

  if (displayStyle == DEPreferenceDisplayStyleRadio) {
    DEReportMustFixIfNil(titleOptionsBlock, @"Needs to provide a block to determine the title of each radio option");
    DEReportMustFixIfNot(options.count > 1, @"A radio button preference style needs to have at least two options");
  }

  return preference;
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

+ (NSDictionary<NSString *, DEPreferenceCategory *> *)editablePreferenceCategoriesByIdentifier
{
  using DEMutableSectionArray = NSMutableArray<DEEditablePreference *>;
  using DEMutableCategoryDictionary = NSMutableDictionary<NSString *, DEMutableSectionArray *>;

  NSMutableDictionary<NSString *, DEMutableCategoryDictionary *> *categorySectionPreferenceMap =
    [NSMutableDictionary new];

  [DEPreferences.allPreferenceObjects
    enumerateObjectsUsingBlock:^(DEPreference *_Nonnull preference, NSUInteger idx, BOOL *_Nonnull stop) {
      NSString *category = preference.windowCategory;
      NSString *section = preference.windowSection;

      // Skip if this preference does not specify category and section.
      if (category.length == 0 || section.length == 0) {
        return;
      }

    // On non-debug builds, skip if preference only shows up in debug.
#if !DEBUG
      if (preference.windowDebugOnly) {
        return;
      }
#endif

    // On external builds, skip if preference only shows up on internal builds.
      if (preference.windowInternalOnly) {
        return;
      }

      DEEditablePreference *const editablePreference = [DEEditablePreference newWithPreference:preference];
      if (!editablePreference) {
        return;
      }

      DEMutableCategoryDictionary *categoryDictionary = categorySectionPreferenceMap[category];
      if (categoryDictionary == nil) {
        categoryDictionary = [NSMutableDictionary new];
        categorySectionPreferenceMap[category] = categoryDictionary;
      }

      DEMutableSectionArray *sectionArray = categoryDictionary[section];
      if (sectionArray == nil) {
        sectionArray = [NSMutableArray new];
        categoryDictionary[section] = sectionArray;
      }

      [sectionArray addObject:editablePreference];
    }];

  return [categorySectionPreferenceMap mapObjects:^id(NSString *key, DEMutableCategoryDictionary *obj, BOOL *stop) {
    return [DEPreferenceCategory newWithPreferencesBySection:obj];
  }];
}

@end
NS_ASSUME_NONNULL_END
