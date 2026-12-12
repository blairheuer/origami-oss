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

#import <optional>

#import <Foundation/Foundation.h>

#import <EditorLib/DEPatchSearchControllerDelegate.h>
#import <EditorLib/DESearchDirection.h>
#import <Model/DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchGraphSearchQuery;

@protocol DEPatchSearchControllerDelegate;

@interface DEPatchSearchController : NSObject

/*
 * Pass nil to clear the current search query
 * This method will always reset the current index and is considered a new search.
 * If you want to refresh the search results with the same query, call -refreshSearchResults instead
 * This method refreshes search results only when the query string has changed.
 */
- (void)updateSearchResultsWithQuery:(nullable NSString *)query;

/* This method refreshes search results only when filter categories have changed.
 */
- (void)updateSearchResultsWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                        layerId:(std::optional<DEIdentifier>)layerId;

/* This method refreshes search results when both query string and filter categorise have changed.
 * The search result will only be refreshed once and the current selected patch will only be bounced and centered once.
 * For example, we call this method when users tap the "Cancel" button or "view associated layers" to launch the search bar.
 */
- (void)updateSearchResultsWithQuery:(nullable NSString *)query
                    filterCategories:(NSArray<NSNumber *> *)filterCategories
                             layerId:(std::optional<DEIdentifier>)layerId;

/* Increments or decrements the current search index based on direction. This method will wrap
 * around the index if it exceeds the bounds of the current search results
 */
- (void)updateSearchResultsWithNextResultInDirection:(DESearchDirection)direction;

/*
 * Jumps the search result index to the one specified. Calling this won't invoke the callback to focus
 * the search result as this is usually called in conjuction with explicitly selecting the result.
 */
- (void)updateSearchResultsWithResultAtIndex:(NSUInteger)index;

/* Refreshes the current search results and maintains the search index if valid */
- (void)refreshSearchResults;

/*
 * Begins searching and notifies the delegate to configure the current search state
 * This method will use the last query passed into -updateSearchResultsWithQuery
 */
- (void)beginSearching;

/*
 * Ends searching and notifies the delegate to accordingly.
 * this method doesn't clear out the current search query or index
 */
- (void)endSearching;

- (void)restorePatchGraphSearchQuery:(DEPatchGraphSearchQuery *)searchQuery;

@property (nonatomic, weak) id<DEPatchSearchControllerDelegate> delegate;

@property (nullable, nonatomic, readonly, copy) NSString *currentQuery;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *filterCategories;
@property (nonatomic, readwrite) std::optional<DEIdentifier> layerId;

@property (nonatomic, readonly, copy) NSArray<NSNumber *> *currentSearchResults;
@property (nonatomic, readonly, assign) NSInteger searchIndex;

@end

NS_ASSUME_NONNULL_END
