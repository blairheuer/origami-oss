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

#import <DYDesktop/DYView.h>
#import <EditorLib/DEDropdownMenu.h>
#import <EditorLib/DESearchFieldDelegate.h>
#import <Utils/DDefines.h>

@class DYTextField;

NS_ASSUME_NONNULL_BEGIN

static NSString *const kPatchGraphSearchDefaultLayerLabel = @"Select layer\u2026";

typedef NS_ENUM(NSUInteger, DESearchFieldState) {
  // visible and bordered
  DEActiveSearch,

  // invisible
  DEHiddenSearch,
};

@protocol DESearchFieldDelegate;

@interface DESearchField : DYView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIsLayerSearch:(BOOL)isLayerSearch NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

@property (nonatomic, weak) id<DESearchFieldDelegate> viewDelegate;

@property (nonatomic, strong) DYTextField *searchField;

@property (nonatomic, assign) DESearchFieldState state;

@property (nonatomic, readonly, copy) NSString *stringValue;

@property (nonatomic, copy) NSString *resultHintText;

- (void)setSearchMenu:(NSMenu *)menu;

- (void)hideFocusRing;

- (void)addCategoryString:(NSString *)categoryString
       shouldAddLayerMenu:(BOOL)shouldAddLayerMenu
       preselectLayerName:(nullable NSString *)preselectLayerName;

- (void)removeCategoryStringAtIndex:(NSUInteger)index;

- (void)clearAllCategoryStrings;

- (BOOL)categoryStringFilterIsEmpty;

- (void)updateSelectedLayerName:(NSString *)selectedLayerName shouldFocus:(BOOL)shouldFocus;

- (void)moveFocusToCategoryFilter;

- (void)setupViewForFocusState;

@end

NS_ASSUME_NONNULL_END
