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

#import "DEPatchPickerAsyncSectionUtils.h"

#import <EditorLib/DEPatchPickerItemModelIdentifier.h>
#import <PatchPickerCore/DEPatchPickerAsyncSectionController.h>

NSString *const DEPatchPickerAsyncSectionIdentifier = @"com.meta.OrigamiStudio.AsyncSection";
NSString *const DEPatchPickerLoadingIdentifier = @"com.meta.OrigamiStudio.AsyncSection.Loading";

DEPatchPickerItemModelIdentifier *const DEMakeAsyncSectionIdentifier(NSString *title, NSString *subtitle)
{
  return [[DEPatchPickerItemModelIdentifier alloc]
    initWithSource:DEPatchPickerAsyncSectionIdentifier
          category:DEPatchPickerAsyncSectionIdentifier
              name:title
         // We make a random identifier here, this means async sections can have
         // multiple items with the same title/subtitle and/or just don't need to care
         // about unique identifiers for rows. It does have a downside of not being able to diff
         // if the section is re-made, which could have a performance cost. If this is an issue
         // we could allow the section to pass an ID here and it can be responsible for keeping track
         // as it knows all the data (e.g the server could send identifiers that are used, but never shown)
         prototype:NSUUID.UUID.UUIDString
          subtitle:subtitle ?: @""];
}

DEPatchPickerItemModelIdentifier *const DEMakeAsyncSectionLoadingIdentifier(NSString *sectionIdentifier)
{
  return [[DEPatchPickerItemModelIdentifier alloc] initWithSource:DEPatchPickerLoadingIdentifier
                                                         category:@""
                                                             name:sectionIdentifier
                                                        prototype:@""
                                                         subtitle:nil];
}

BOOL DEPatchPickerIsIdentifierLoading(DEPatchPickerItemModelIdentifier *identifier)
{
  return [identifier.source isEqualToString:DEPatchPickerLoadingIdentifier];
}
