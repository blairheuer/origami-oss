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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const NSUInteger kDEPatchPickerCollectionViewItemWidth = 200;
static const NSUInteger kDEPatchPickerCollectionViewItemHeight = 26;
static const NSUInteger kDEPatchPickerCollectionViewItemHeightWithSubtitle = 36;
static const NSUInteger kDEPatchPickerCollectionViewItemInCategorylessSectionMarginTop = 5;
static NSString *const DEPatchPickerCollectionViewItemIdentifier = @"DEPatchPickerCollectionViewItemIdentifier";

@protocol DEPatchPickerCollectionViewItemDelegate <NSObject>

- (void)onDoubleClick:(NSIndexPath *)indexPath;

@end

@interface DEPatchPickerCollectionViewItem : NSCollectionViewItem

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

@property (nonatomic, readwrite, weak) id<DEPatchPickerCollectionViewItemDelegate> delegate;
@property (nullable, nonatomic, readwrite, copy) NSString *titleText;
@property (nullable, nonatomic, readwrite, copy) NSString *subtitleText;
@property (nonatomic, readwrite, assign) BOOL isLoadingIndicator;
@property (nonatomic, readonly, strong) NSImage *iconImage;
@property (nonatomic, readonly, strong) NSImage *iconImageSelected;
@property (nonatomic, readonly, strong) NSImage *iconImageLocal;
@property (nullable, nonatomic, readwrite, copy) NSString *shortcutKey;
@property (nonatomic, readwrite, assign) BOOL isLocalComponent;

- (void)reset;
- (void)setIconImage:(NSImage *)iconImage size:(CGSize)size;
- (void)setIconImageSelected:(NSImage *)iconImageSelected size:(CGSize)size;
- (void)setIconImageLocal:(NSImage *)iconImageLocal size:(CGSize)size;

// In order to fake paddings we sometimes add extra margins to our internal views
- (void)padForCategorylessSection;
- (void)padForCategory;
- (void)padForFooter;
- (void)padForFooter:(NSUInteger)pad;

@end

NS_ASSUME_NONNULL_END
