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

#import "DEPatchPickerItemModel+Factories.h"

#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchPickerItemModelIdentifier.h>
#import <EditorLib/DEPatchPickerItemStaticData.h>
#import <PatchPickerCore/DEPatchPickerAsyncSectionItem.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>

#import "DEPatchPickerAsyncSectionUtils.h"

NSString *const kDEPatchPickerSuggestedSectionName = @"Suggested";

@implementation DEPatchPickerItemModel (Factories)

+ (DEPatchPickerItemModel *)fromLibraryMain:(DEPatchLibraryMain *)main systemLookup:(DESystemLookup *)systemLookup
{
  DEPatchLibraryInfo *const libraryInfo = main.libraryInfo;
  DEPatchPickerItemModelIdentifier *const identifier =
    [[DEPatchPickerItemModelIdentifier alloc] initWithSource:libraryInfo.pickerSource
                                                    category:libraryInfo.pickerCategory
                                                        name:libraryInfo.name
                                                   prototype:libraryInfo.prototype
                                                    subtitle:nil];
  return [[DEPatchPickerItemModel alloc] initWithMain:main
                                                 info:libraryInfo
                                         systemLookup:systemLookup
                                           identifier:identifier
                                      patchSuggestion:nil
                                           staticData:nil];
}

+ (DEPatchPickerItemModel *)fromPatchSuggestion:(DEPatchSuggestionModel *)suggestion
{
  DEPatchPickerItemModelIdentifier *const identifier =
    [[DEPatchPickerItemModelIdentifier alloc] initWithSource:@"suggestion"
                                                    category:@"suggestion"
                                                        name:suggestion.suggestionTitle
                                                   prototype:suggestion.suggestedPatch.libraryInfo.prototype
                                                    subtitle:suggestion.suggestionSubtitle ?: @""];
  return [[DEPatchPickerItemModel alloc] initWithMain:suggestion.suggestedPatch
                                                 info:nil
                                         systemLookup:nil
                                           identifier:identifier
                                      patchSuggestion:suggestion
                                           staticData:nil];
}

+ (DEPatchPickerItemModel *)fromAsyncItem:(id<DEPatchPickerAsyncSectionItem>)item
{
  DEPatchPickerItemModelIdentifier *const identifier = DEMakeAsyncSectionIdentifier(item.title, item.subtitle);
  return [[DEPatchPickerItemModel alloc]
       initWithMain:item.main
               info:item.main.libraryInfo
       systemLookup:nil
         identifier:identifier
    patchSuggestion:nil
         staticData:[[DEPatchPickerItemStaticData alloc] initWithTitle:item.title subtitle:item.subtitle]];
}

+ (DEPatchPickerItemModel *)transientItemForInsertingPrototype:(NSString *)prototype
                                                   libraryMain:(DEPatchLibraryMain *)main
{
  return [[DEPatchPickerItemModel alloc] initWithMain:main
                                                 info:nil
                                         systemLookup:nil
                                           identifier:DEMakeAsyncSectionIdentifier(prototype, @"")
                                      patchSuggestion:nil
                                           staticData:nil];
}

+ (DEPatchPickerItemModel *)loadingIndicatorForSectionIdentifier:(NSString *)sectionIdentifier
{
  return [[DEPatchPickerItemModel alloc] initWithMain:nil
                                                 info:nil
                                         systemLookup:nil
                                           identifier:DEMakeAsyncSectionLoadingIdentifier(sectionIdentifier)
                                      patchSuggestion:nil
                                           staticData:nil];
}

@end
