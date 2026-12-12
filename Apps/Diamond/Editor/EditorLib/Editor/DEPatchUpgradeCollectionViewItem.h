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
#import <EditorLib/DEPatchUpgradeItem.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const DEPatchUpgradeCollectionViewItemIdentifier = @"DEPatchUpgradeCollectionViewItemIdentifier";

@protocol DEPatchUpgradeCollectionViewItemDelegate;

@interface DEPatchUpgradeCollectionViewItem : NSCollectionViewItem

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readwrite, weak) id<DEPatchUpgradeCollectionViewItemDelegate> delegate;
@property (nonatomic, readwrite, strong) DEPatchUpgradeItem *item;
@property (nonatomic, readwrite, copy) NSString *titleText;
@property (nonatomic, readonly, strong) NSImage *iconImage;
@property (nonatomic, readonly, strong) NSImage *iconImageSelected;
@property (nonatomic, readonly, strong) NSImage *iconImageLocal;
@property (nonatomic, readwrite, assign) BOOL isLocalComponent;

- (void)setIconImage:(NSImage *)iconImage size:(CGSize)size;
- (void)setIconImageSelected:(NSImage *)iconImageSelected size:(CGSize)size;
- (void)setIconImageLocal:(NSImage *)iconImageLocal size:(CGSize)size;
- (void)setCheckboxChecked:(BOOL)isChecked;

@end

@protocol DEPatchUpgradeCollectionViewItemDelegate <NSObject>

- (void)checkboxChanged:(BOOL)selected forItem:(DEPatchUpgradeItem *)item;

@end

NS_ASSUME_NONNULL_END
