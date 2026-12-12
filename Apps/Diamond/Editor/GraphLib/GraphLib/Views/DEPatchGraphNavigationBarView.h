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

#ifndef DE_DEPatchGraphNavigationBarView_h
#define DE_DEPatchGraphNavigationBarView_h

#import <DEView/DEView.h>
#import <EditorLib/DEDropdownMenu.h>
#import <EditorLib/DESearchField.h>
#import <Model/DEPatchGraphSearchFilterCategory.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchGraphSearchQuery;

/// Delegate for actions within the navigation bar.
@protocol DEPatchGraphNavigationBarDelegate <NSObject>

- (void)navBarSearchShouldBegin;
- (void)navBarSearchShouldEnd;
- (void)navBarSearchShowPreviousResult;
- (void)navBarSearchShowNextResult;
- (void)navBarShouldBeginPatchInsertion;
- (DEDropdownMenu)navBarSearchGetLayerMenu;

- (void)navBarDidChangeLoopIndex:(NSUInteger)loopIndex;
- (void)navBarDidChangeFilterCategories:(NSArray<NSNumber *> *)filterCategories;
- (void)navBarDidChangeQuery:(nullable NSString *)query;
- (void)navBarDidChangeQuery:(nullable NSString *)query filterCategories:(NSArray<NSNumber *> *)filterCategories;

@end

/// The navigation bar at the top of the patch graph.
@interface DEPatchGraphNavigationBarView : DEView

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEPatchGraphNavigationBarDelegate> delegate;

- (void)setContainerName:(NSString *)componentName isInstance:(BOOL)isInstance;
- (void)setContainerLoopIndex:(NSUInteger)loopIndex loopCount:(NSUInteger)loopCount;
- (void)clearContainerContext;
- (void)setSearchResultIndex:(NSUInteger)index andCount:(NSUInteger)count;
- (void)updateSelectedLayerName:(NSString *)selectedLayerName shouldFocus:(BOOL)shouldFocus;
- (void)setIsSearching:(BOOL)isSearching hasFocus:(BOOL)hasFocus;
- (BOOL)isSearchBarEmpty;
- (void)preselectLayerFilterWithLayerName:(NSString *)layerName;
- (void)restorePatchGraphSearchQuery:(DEPatchGraphSearchQuery *)searchQuery;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DEPatchGraphNavigationBarView_h
