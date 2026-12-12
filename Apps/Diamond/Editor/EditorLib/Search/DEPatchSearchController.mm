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

#import "DEPatchSearchController.h"

#import <Model/DEPatchGraphSearchQuery.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DSetterDefines.h>

@implementation DEPatchSearchController {
  BOOL _searchControllerIsActive;
  NSArray<NSNumber *> *_currentSearchResultsByFilterCategories;
  NSArray<NSNumber *> *_currentSearchResultsByQueryString;
}

NS_INLINE NSInteger wrapInteger(NSInteger value, NSUInteger count)
{
  if (count == 0) {
    return 0;
  } else if (value < 0) {
    value = count - 1;
  } else if (value >= count) {
    value = 0;
  }
  return value;
}

- (void)updateSearchResultsWithQuery:(NSString *)query
{
  if ([_currentQuery isEqualToString:query]) {
    return;
  }

  _currentQuery = [query copy];

  // Ask for new results from the delegate
  NSArray<NSNumber *> *results = [self.delegate searchController:self searchResultsForQuery:query];

  DSetterReturnIfEqualObjects(_currentSearchResultsByQueryString, results);
  _currentSearchResultsByQueryString = results;
  [self _updateSearchResultsShouldResetIndex:YES];
}

- (void)updateSearchResultsWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                        layerId:(std::optional<DEIdentifier>)layerId
{
  _filterCategories = filterCategories;
  _layerId = layerId;

  // Ask for new results from the delegate
  NSArray<NSNumber *> *const results = [self.delegate searchController:self
                                     searchResultsWithFilterCategories:filterCategories
                                                               layerId:layerId];
  DSetterReturnIfEqualObjects(_currentSearchResultsByFilterCategories, results);
  _currentSearchResultsByFilterCategories = results;
  [self _updateSearchResultsShouldResetIndex:YES];
}

- (void)updateSearchResultsWithQuery:(nullable NSString *)query
                    filterCategories:(NSArray<NSNumber *> *)filterCategories
                             layerId:(std::optional<DEIdentifier>)layerId
{
  _currentQuery = query;
  _filterCategories = filterCategories;
  _layerId = layerId;

  [self _refreshAndUpdateSearchResultsShouldResetIndex:YES];
}

- (void)_refreshAndUpdateSearchResultsShouldResetIndex:(BOOL)shouldResetIndex
{
  NSArray<NSNumber *> *const resultsByQueryString = [self.delegate searchController:self
                                                              searchResultsForQuery:_currentQuery];
  NSArray<NSNumber *> *const resultsByFilterCategories = [self.delegate searchController:self
                                                       searchResultsWithFilterCategories:_filterCategories
                                                                                 layerId:_layerId];

  if ((resultsByQueryString == _currentSearchResultsByQueryString ||
       [resultsByQueryString isEqual:_currentSearchResultsByQueryString]) &&
      (resultsByFilterCategories == _currentSearchResultsByFilterCategories ||
       [resultsByFilterCategories isEqual:_currentSearchResultsByFilterCategories])) {
    return;
  }

  _currentSearchResultsByQueryString = resultsByQueryString;
  _currentSearchResultsByFilterCategories = resultsByFilterCategories;

  [self _updateSearchResultsShouldResetIndex:shouldResetIndex];
}

- (void)_updateSearchResultsShouldResetIndex:(BOOL)shouldResetIndex
{
  NSArray<NSNumber *> *results;

  // Take the intersection of filter categories results and query string results
  // if we have both query string and filter categories applied.
  if (_currentQuery.length && _filterCategories.count) {
    if (_currentSearchResultsByFilterCategories.count && _currentSearchResultsByQueryString.count) {
      NSMutableOrderedSet<NSNumber *> *const resultSet = [NSMutableOrderedSet new];
      [resultSet addObjectsFromArray:_currentSearchResultsByFilterCategories];
      [resultSet intersectOrderedSet:[NSOrderedSet orderedSetWithArray:_currentSearchResultsByQueryString]];
      results = resultSet.array;
    }
  } else if (_currentQuery.length == 0) {
    results = _currentSearchResultsByFilterCategories;
  } else {
    results = _currentSearchResultsByQueryString;
  }

  NSNumber *const currentResult =
    _searchIndex < _currentSearchResults.count ? _currentSearchResults[_searchIndex] : nil;
  NSUInteger const searchIndexInNewResults = currentResult != nil ? [results indexOfObject:currentResult] : NSNotFound;
  if (shouldResetIndex) {
    _searchIndex = 0;
  } else if (searchIndexInNewResults != NSNotFound) {
    _searchIndex = searchIndexInNewResults;
  } else {
    _searchIndex = wrapInteger(_searchIndex, results.count);
  }

  // Notify the delegate of our current state
  [self.delegate searchController:self updatedSearchResults:results isCurrentlySearching:_searchControllerIsActive];
  [self.delegate searchController:self didUpdateSearchIndex:_searchIndex resultCount:results.count];

  _currentSearchResults = [results copy];

  if (_currentSearchResults.count > 0 && shouldResetIndex) {
    [self.delegate searchController:self shouldFocusSearchResult:_currentSearchResults[_searchIndex]];
  }
}

- (void)refreshSearchResults
{
  // Ask for new results from the delegate
  if (_currentQuery.length == 0 && _filterCategories.count == 0) {
    return;
  }

  [self _refreshAndUpdateSearchResultsShouldResetIndex:NO];
}

- (void)updateSearchResultsWithNextResultInDirection:(DESearchDirection)direction
{
  if (_currentSearchResults.count == 0) {
    return;
  }

  // Changing the index with this method should make the controller active
  if (!_searchControllerIsActive) {
    _searchControllerIsActive = YES;
    [self.delegate searchController:self
               updatedSearchResults:_currentSearchResults
               isCurrentlySearching:_searchControllerIsActive];
  }

  NSInteger newIndex = direction == DESearchDirectionForward ? _searchIndex + 1 : _searchIndex - 1;
  _searchIndex = wrapInteger(newIndex, _currentSearchResults.count);

  // Notify the delegate of our current state
  [self.delegate searchController:self didUpdateSearchIndex:_searchIndex resultCount:_currentSearchResults.count];
  [self.delegate searchController:self shouldFocusSearchResult:_currentSearchResults[_searchIndex]];
}

- (void)updateSearchResultsWithResultAtIndex:(NSUInteger)index
{
  if (_currentSearchResults.count == 0) {
    return;
  }

  NSInteger newIndex = index;
  _searchIndex = wrapInteger(newIndex, _currentSearchResults.count);

  // Notify the delegate of our current state
  [self.delegate searchController:self didUpdateSearchIndex:_searchIndex resultCount:_currentSearchResults.count];
}

- (void)beginSearching
{
  _searchControllerIsActive = YES;
  if (_currentSearchResults.count > 0) {
    // If we have existing search state then notify the delegate to allow the UI to reflect the query
    [self.delegate searchController:self
               updatedSearchResults:_currentSearchResults
               isCurrentlySearching:_searchControllerIsActive];
    [self.delegate searchController:self didUpdateSearchIndex:_searchIndex resultCount:_currentSearchResults.count];
    [self.delegate searchController:self shouldFocusSearchResult:_currentSearchResults[_searchIndex]];
  }
}

- (void)endSearching
{
  _searchControllerIsActive = NO;
  if (_currentSearchResults.count > 0) {
    [self.delegate searchController:self
               updatedSearchResults:_currentSearchResults
               isCurrentlySearching:_searchControllerIsActive];
  }
}

- (void)restorePatchGraphSearchQuery:(DEPatchGraphSearchQuery *)searchQuery
{
  if (searchQuery.layerId != nil) {
    _layerId = [searchQuery.layerId deIdentifierValue];
  } else {
    _layerId = std::nullopt;
  }
  _currentQuery = searchQuery.query;
  _filterCategories = searchQuery.filterCategories;
  _currentSearchResults = searchQuery.currentSearchResults;
  _searchIndex = searchQuery.searchIndex;
}

@end
