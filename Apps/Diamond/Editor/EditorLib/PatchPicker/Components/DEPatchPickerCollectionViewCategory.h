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

#import <Cocoa/Cocoa.h>
#import <DYDesktop/DYContainerView.h>

NS_ASSUME_NONNULL_BEGIN

static const NSUInteger kDEPatchPickerCollectionViewCategoryWidth = 200;
static const NSUInteger kDEPatchPickerCollectionViewCategoryHeight = 29;
static const NSUInteger kDEPatchPickerCollectionViewCategoryZIndex = 1000;
static NSString *const DEPatchPickerCollectionViewCategoryIdentifier = @"DEPatchPickerCollectionViewCategoryIdentifier";
static NSString *const DEPatchPickerCollectionElementKindCategory = @"DEPatchPickerCollectionElementKindCategory";

@protocol DEPatchPickerCollectionViewCategoryDelegate <NSObject>

- (BOOL)isIndexPathFirstInCategory:(NSIndexPath *)indexPath;

@end

@interface DEPatchPickerCollectionViewCategory : DYContainerView
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readwrite, copy) NSString *categoryText;

@end

NS_ASSUME_NONNULL_END
