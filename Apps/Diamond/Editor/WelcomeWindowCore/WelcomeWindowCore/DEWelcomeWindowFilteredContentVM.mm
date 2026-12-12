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

#import "DEWelcomeWindowFilteredContentVM.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorRemodel/DEWelcomeWindowItem.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DEFuzzySearchMatcher.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEWelcomeWindowFetcher.h"
#import "DEWelcomeWindowTemplateViewItem.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowFilteredContentVM {
  id<DEWelcomeWindowFetcher> _fetcher;
  NSUInteger _currentFilter;
  DEFuzzySearchMatcher *_fuzzySearchMatcher;
}

- (instancetype)initWithFetcher:(id<DEWelcomeWindowFetcher>)fetcher
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _fetcher = fetcher;
  _currentFilter = NSNotFound;
  _fuzzySearchMatcher = [DEFuzzySearchMatcher new];
  _filteredItems = @[];

  return self;
}

- (void)setFetchCompletionBlock:(void (^)(BOOL))completionBlock
{
  auto __weak weakSelf = self;
  [_fetcher
    setFetchSuccessBlock:^(NSArray<DEWelcomeWindowItem *> *_Nonnull items, NSArray<NSString *> *_Nonnull filters) {
      [weakSelf _handleFetchSuccessWithItems:items filters:filters completionBlock:completionBlock];
    }];
  [_fetcher setFetchFailureBlock:^(NSString *_Nonnull fileName, NSError *_Nonnull error) {
    DECReportWarning(@"Could not fetch %@: %@", fileName, error);
    completionBlock(NO);
  }];
}

- (void)_handleFetchSuccessWithItems:(NSArray<DEWelcomeWindowItem *> *)items
                             filters:(NSArray<NSString *> *)filters
                     completionBlock:(void (^)(BOOL))completionBlock
{
  // If the items and filters are the same as last time, then just bail to avoid
  // forcing reloads too often.
  if ([_allItems isEqualToArray:items] && [_filters isEqualToArray:filters]) {
    return;
  }

  _allItems = [items copy];
  _filters = [filters copy];

  // Force this back to the zeroth filter so that items will get reset based on current items/filters.
  [self _setCurrentFilterWithoutChecks:0];

  completionBlock(YES);
}

- (void)fetch
{
  [_fetcher fetch];
}

- (void)didEndDisplayingItem:(DEWelcomeWindowItem *)item
{
}

- (void)processItemSelection:(DEWelcomeWindowItem *)item
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (nullable DEWelcomeWindowItem *)itemForCollectionViewItem:(NSCollectionViewItem *)collectionViewItem
{
  return nil;
}

- (nullable id<DEWelcomeWindowContentAvailabilityChecker>)availabilityChecker
{
  return nil;
}

- (CGSize)imageSize
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return CGSizeZero;
}

- (CGFloat)verticalSpacing
{
  return 24;
}

- (BOOL)shouldAnimateFiltering
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return NO;
}

- (NSString *)viewId
{
  return @"DEWelcomeWindowGenericCellIdentifier";
}

- (CGSize)cellSize
{
  return {self.imageSize.width, self.imageSize.height + 56.};
}

- (BOOL)wantsSeparators
{
  return NO;
}

- (NSArray<DEWelcomeWindowItem *> *)items
{
  return _filteredItems;
}

- (NSArray<NSString *> *)filters
{
  return _filters;
}

- (void)setCurrentFilter:(NSUInteger)currentFilter
{
  if (currentFilter >= _filters.count) {
    currentFilter = 0;
  }

  DSetterReturnIfSameValue(_currentFilter, currentFilter);
  [self _setCurrentFilterWithoutChecks:currentFilter];
}

- (void)setSearchText:(nullable NSString *)searchText
{
  DSetterReturnIfEqualObjects(_searchText, searchText);

  _searchText = [searchText copy];

  // Re-apply filtering with the new search text
  [self _applyFiltering];
}

- (void)_setCurrentFilterWithoutChecks:(NSUInteger)currentFilter
{
  _currentFilter = currentFilter;
  [self _applyFiltering];
}

- (void)_applyFiltering
{
  // First apply category filter
  NSArray<DEWelcomeWindowItem *> *categoryFilteredItems;
  if (0 == _currentFilter && _fetcher.includesAllFilter) {
    categoryFilteredItems = _allItems;
  } else {
    if (_filters.count > _currentFilter) {
      NSString *key = _filters[_currentFilter];
      categoryFilteredItems = [_allItems filter:^BOOL(DEWelcomeWindowItem *object) {
        __block NSOrderedSet<NSString *> *_tags;
        [object
          matchTemplate:^(DEWelcomeWindowTemplateModel *model) {
            _tags = model.tags;
          }
          component:^(DEWelcomeWindowComponentModel *model) {
            _tags = model.tags;
          }];
        return [_tags containsObject:key];
      }];
    }
  }

  // Then apply search text filter if needed
  if (_searchText.length > 0) {
    _filteredItems = [categoryFilteredItems filter:^BOOL(DEWelcomeWindowItem *object) {
      __block NSString *title = nil;
      __block NSString *description = nil;

      [object
        matchTemplate:^(DEWelcomeWindowTemplateModel *model) {
          title = model.title;
          description = model.details;
        }
        component:^(DEWelcomeWindowComponentModel *model) {
          title = model.title;
          description = model.tagline;
        }];

      NSString *searchTextLowercase = [_searchText lowercaseString];
      BOOL titleMatch = title && [[title lowercaseString] containsString:searchTextLowercase];
      BOOL descriptionMatch = description && [[description lowercaseString] containsString:searchTextLowercase];

      return titleMatch || descriptionMatch;
    }];

    // If no exact matches found, apply fuzzy search on titles
    if (_filteredItems.count == 0 && DEPreferences.enableFuzzySearch) {
      _filteredItems = [self _performFuzzySearch:categoryFilteredItems];
    }
  } else {
    _filteredItems = categoryFilteredItems;
  }

  // Ensure _filteredItems is never nil
  if (_filteredItems == nil) {
    _filteredItems = @[];
  }
}

- (NSArray<DEWelcomeWindowItem *> *)_performFuzzySearch:(NSArray<DEWelcomeWindowItem *> *)items
{
  return [items filter:^BOOL(DEWelcomeWindowItem *object) {
    __block NSString *title = nil;

    [object
      matchTemplate:^(DEWelcomeWindowTemplateModel *model) {
        title = model.title;
      }
      component:^(DEWelcomeWindowComponentModel *model) {
        title = model.title;
      }];

    return title && [_fuzzySearchMatcher fuzzyMatchString:title withQuery:_searchText];
  }];
}

- (NSUInteger)currentFilter
{
  return _currentFilter;
}

- (void)registerAsDataSource:(NSCollectionView *)collection
{
  [self _registerViewClass:collection];

  _ds = [[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView:collection
              itemProvider:^NSCollectionViewItem *_Nullable(
                NSCollectionView *_Nonnull collectionView, NSIndexPath *_Nonnull indexPath, id _Nonnull obj) {
                return [self itemForCollectionView:collection
                                      forIndexPath:indexPath
                                               obj:DESafeCastToClass(obj, DEWelcomeWindowItem)];
              }];
}

- (void)_registerViewClass:(NSCollectionView *)collection
{
  [collection registerClass:DEWelcomeWindowTemplateViewItem.class forItemWithIdentifier:self.viewId];
}

#pragma mark - Collection view data source

- (NSCollectionViewItem *)itemForCollectionView:(NSCollectionView *)collectionView
                                   forIndexPath:(NSIndexPath *)indexPath
                                            obj:(nullable DEWelcomeWindowItem *)item
{
  DEWelcomeWindowTemplateViewItem *rowItem =
    (DEWelcomeWindowTemplateViewItem *)[collectionView makeItemWithIdentifier:self.viewId forIndexPath:indexPath];
  if (indexPath.item < _filteredItems.count) {
    rowItem.item = _filteredItems[indexPath.item];
  }

  rowItem.imageSize = self.imageSize;
  return rowItem;
}

- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView
     itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
  return [self itemForCollectionView:collectionView forIndexPath:indexPath obj:nil];
}

- (NSInteger)collectionView:(nonnull NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
  return _filteredItems.count;
}

@end

NS_ASSUME_NONNULL_END
