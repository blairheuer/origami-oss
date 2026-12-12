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

#import "DEPatchGraphSearchQuery.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchGraphSearchQuery

- (instancetype)initWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                   query:(NSString *)query
                                 layerId:(nullable NSNumber *)layerId
                               layerName:(NSString *)layerName
                    currentSearchResults:(NSArray<NSNumber *> *)currentSearchResults
                             searchIndex:(NSInteger)searchIndex
                               isFocused:(BOOL)isFocused
{
  DEReportMustFixIfNil(filterCategories, @"Expected `filterCategories` to be non-nil");
  DEReportMustFixIfNil(query, @"Expected `query` to be non-nil");
  DEReportMustFixIfNil(layerName, @"Expected `layerName` to be non-nil");
  DEReportMustFixIfNil(currentSearchResults, @"Expected `currentSearchResults` to be non-nil");
  self = [super init];
  if (self) {
    _filterCategories = [filterCategories copy];
    _query = [query copy];
    _layerId = [layerId copy];
    _layerName = [layerName copy];
    _currentSearchResults = [currentSearchResults copy];
    _searchIndex = searchIndex;
    _isFocused = isFocused;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchGraphSearchQuery class]]) {
    return NO;
  }
  DEPatchGraphSearchQuery *other = object;
  return DEModelObjectsEqual(_filterCategories, other->_filterCategories) &&
    DEModelObjectsEqual(_query, other->_query) && DEModelObjectsEqual(_layerId, other->_layerId) &&
    DEModelObjectsEqual(_layerName, other->_layerName) &&
    DEModelObjectsEqual(_currentSearchResults, other->_currentSearchResults) && _searchIndex == other->_searchIndex &&
    _isFocused == other->_isFocused;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _filterCategories.hash);
  hash = DEModelHashCombine(hash, _query.hash);
  hash = DEModelHashCombine(hash, _layerId.hash);
  hash = DEModelHashCombine(hash, _layerName.hash);
  hash = DEModelHashCombine(hash, _currentSearchResults.hash);
  hash = DEModelHashCombine(hash, _searchIndex);
  return DEModelHashCombine(hash, _isFocused);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t filterCategories: %@; \n\t query: %@; \n\t layerId: %@; \n\t layerName: %@; \n\t currentSearchResults: %@; \n\t searchIndex: %td; \n\t isFocused: %d; \n",
      [super description],
      _filterCategories,
      _query,
      _layerId,
      _layerName,
      _currentSearchResults,
      _searchIndex,
      _isFocused];
}

@end

NS_ASSUME_NONNULL_END
