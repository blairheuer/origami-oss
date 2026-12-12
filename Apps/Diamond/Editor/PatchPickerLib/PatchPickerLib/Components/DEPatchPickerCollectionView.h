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
#import <DEView/DEView.h>
#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const NSUInteger kDEPatchPickerContentHeight = 403;

/**
 This collection view is used for the patch picker sidebar. It contains a source headers and category subheaders
 as well as items that represent layers or patches (each item can have text as well as an icon and/or a shortcut
 hotkey).
 */
@interface DEPatchPickerCollectionView : DYContainerView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, readwrite, assign) BOOL showResults;

- (NSCollectionView *)collectionView;
- (void)setDelegate:(id<NSCollectionViewDelegate>)delegate;
- (void)setCategoryDelegate:(id<DEPatchPickerCollectionViewCategoryDelegate>)categoryDelegate;
- (BOOL)sendAction:(SEL)commandSelector from:(NSControl *)control;

- (void)updateEnclosingScrollingView;
- (void)selectItemAtPathAndScrollToTop:(NSIndexPath *)newIndexPath;

@end

NS_ASSUME_NONNULL_END
