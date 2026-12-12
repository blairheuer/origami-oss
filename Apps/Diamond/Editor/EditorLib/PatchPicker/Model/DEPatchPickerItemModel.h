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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchLibraryInfo;
@class DEPatchLibraryMain;
@class DEPatchPickerItemModelIdentifier;
@class DEPatchPickerItemStaticData;
@class DEPatchSuggestionModel;
@class DESystemLookup;

D_FINAL_CLASS
@interface DEPatchPickerItemModel : NSObject <NSCopying>

@property (nullable, nonatomic, readonly, copy) DEPatchLibraryMain *main;
@property (nullable, nonatomic, readonly, copy) DEPatchLibraryInfo *info;
@property (nullable, nonatomic, readonly, copy) DESystemLookup *systemLookup;
@property (nonatomic, readonly, copy) DEPatchPickerItemModelIdentifier *identifier;
@property (nullable, nonatomic, readonly, copy) DEPatchSuggestionModel *patchSuggestion;
@property (nullable, nonatomic, readonly, copy) DEPatchPickerItemStaticData *staticData;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMain:(nullable DEPatchLibraryMain *)main
                        info:(nullable DEPatchLibraryInfo *)info
                systemLookup:(nullable DESystemLookup *)systemLookup
                  identifier:(DEPatchPickerItemModelIdentifier *)identifier
             patchSuggestion:(nullable DEPatchSuggestionModel *)patchSuggestion
                  staticData:(nullable DEPatchPickerItemStaticData *)staticData NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
