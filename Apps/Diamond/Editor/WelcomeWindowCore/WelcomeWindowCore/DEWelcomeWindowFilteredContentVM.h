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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEWelcomeWindowItem;
@protocol DEWelcomeWindowContentAvailabilityChecker;
@protocol DEWelcomeWindowFetcher;
@protocol DEWelcomeWindowViewNavigator;

@interface DEWelcomeWindowFilteredContentVM : NSObject <NSCollectionViewDataSource> {
@protected
  NSArray<DEWelcomeWindowItem *> *_allItems;
@protected
  NSArray<DEWelcomeWindowItem *> *_filteredItems;
@protected
  NSArray<NSString *> *_filters;
@protected
  NSString *_searchText;
}

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithFetcher:(id<DEWelcomeWindowFetcher>)fetcher NS_DESIGNATED_INITIALIZER;

- (void)setFetchCompletionBlock:(void (^)(BOOL success))completionBlock;
- (void)fetch;
- (void)registerAsDataSource:(NSCollectionView *)collection;
- (void)processItemSelection:(DEWelcomeWindowItem *)item;
- (void)didEndDisplayingItem:(DEWelcomeWindowItem *)item;

/// The item represented by a collection view item, if the cell knows it.
- (nullable DEWelcomeWindowItem *)itemForCollectionViewItem:(NSCollectionViewItem *)collectionViewItem;

@property (nonatomic, copy) NSCollectionViewDiffableDataSource<NSNumber *, DEWelcomeWindowItem *> *ds;

@property (nonatomic, weak) id<DEWelcomeWindowViewNavigator> rootNavigator;

@property (nonatomic, assign) NSUInteger currentFilter;

/**
 * The current search text used to filter items.
 * When non-nil and non-empty, items will be filtered to only include those
 * whose title or description contains this text (case-insensitive).
 */
@property (nullable, nonatomic, copy) NSString *searchText;

/// Checks whether the content can be loaded before fetching it. Nil when the content is always available.
@property (nullable, nonatomic, readonly) id<DEWelcomeWindowContentAvailabilityChecker> availabilityChecker;

@property (nonatomic, readonly) CGSize imageSize;
@property (nonatomic, readonly) CGFloat verticalSpacing;
@property (nonatomic, readonly) CGSize cellSize;
@property (nonatomic, readonly) BOOL wantsSeparators;
@property (nonatomic, readonly) NSArray<DEWelcomeWindowItem *> *items;
@property (nonatomic, readonly) NSArray<NSString *> *filters;
@property (nonatomic, readonly) BOOL shouldAnimateFiltering;
@property (nonatomic, readonly) NSString *viewId;

@end

NS_ASSUME_NONNULL_END
