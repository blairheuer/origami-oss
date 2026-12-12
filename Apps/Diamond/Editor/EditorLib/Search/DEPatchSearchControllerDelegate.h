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

#import <Model/DEIdentifier.h>

@class DEPatchSearchController;

@protocol DEPatchSearchControllerDelegate <NSObject>

/* Asks the delegate for an array of results, given a specific query */
- (NSArray<NSNumber *> *)searchController:(DEPatchSearchController *)controller searchResultsForQuery:(NSString *)query;

- (NSArray<NSNumber *> *)searchController:(DEPatchSearchController *)controller
        searchResultsWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                  layerId:(std::optional<DEIdentifier>)layerId;

/* Notifies the delegate that our current search index or result count has changed */
- (void)searchController:(DEPatchSearchController *)controller
    didUpdateSearchIndex:(NSUInteger)index
             resultCount:(NSUInteger)count;

/* Asks the delegate to focus a specific search result. searchResult will be the item at the current result index of
 * the array returned from searchResultsForQuery */
- (void)searchController:(DEPatchSearchController *)controller shouldFocusSearchResult:(id)searchResult;

/* Notifies the delegate that our search results have changed.
 * currentlySearching will be set to YES if this action is sent between a call to -beginSearching and -endSearching.
 * If this action is sent outside of a block of -beginSearching and -endSearching then currentlySearching will be NO. It's up to the delegate
 * to decide to take action in this case
 */
- (void)searchController:(DEPatchSearchController *)controller
    updatedSearchResults:(nullable NSArray<NSNumber *> *)searchResults
    isCurrentlySearching:(BOOL)currentlySearching;

@end
