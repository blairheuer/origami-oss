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

#import "DELayerSearchManager.h"

#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEModelController.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/NSNumber+DEIdentifier.h>

@implementation DELayerSearchManager {
  NSHashTable<id<DELayerSearchObserver>> *_observers;
  NSString *_query;
  FilterCategory _filterCategory;
  NSUInteger _visibleCurrentResultIndex;
  NSUInteger _totalResults;

  // Used to keep track of where our next and previous search result lives.
  // Key is SearchSection enum; Value is the list of results from that class.
  NSMutableDictionary<NSNumber *, NSArray<NSNumber *> *> *_resultsForSurface;

  NSNumber *_lastSelectedLayer;
  __weak id<DELayerSearchObserver> _lastSelectedObserver;

  BOOL _shouldSelectFirstResult;

  NSTimer *_debounceTimer;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _visibleCurrentResultIndex = 0;
  _observers = [NSHashTable weakObjectsHashTable];
  _resultsForSurface = [NSMutableDictionary new];
  _searchFlattenedHierarchy = [DEFlattenedLayerHierarchyModel empty];
  _shouldSelectFirstResult = YES;
  _isSearching = NO;
  return self;
}

- (void)searchWithNewContainer
{
  [self searchQueryChanged:_query withFilterCategory:_filterCategory];
}

- (void)searchWithNewContainerWithoutFocus
{
  // In some cases, we don't want to change layer selection when searching.
  // For example, after making edits to a layer while searching, we should research, but not change which layer is selected.
  _shouldSelectFirstResult = NO;
  [self searchQueryChanged:_query withFilterCategory:_filterCategory];
  _shouldSelectFirstResult = YES;
}

- (void)prevButtonClicked
{
  if ([self _totalResultsAcrossLists] == 0) {
    return;
  }

  if (_visibleCurrentResultIndex == 0) { // multiple layers or non-result selected
    NSArray<NSNumber *> *const resultsInLayerList = [self _resultsInLayerList];
    if (_closestPrevResultID != nil) {
      if (_closestPrevResultID.intValue == 0) {
        // There is not a result above the current selection in the layer list.
        _closestPrevResultID = [self _getLastResultFromPreviousSection];
      }

      // find the index of the result above the current selection
      if ([resultsInLayerList containsObject:_closestPrevResultID]) {
        const NSUInteger indexOfClosestPrevResult = [resultsInLayerList indexOfObject:_closestPrevResultID];
        // +1 to make this user facing
        _visibleCurrentResultIndex =
          [_resultsForSurface objectForKey:@(SearchSectionComponentList)].count + indexOfClosestPrevResult + 1;
      } else {
        const NSUInteger indexOfClosestPrevResult = [[self _resultsInComponentList] indexOfObject:_closestPrevResultID];
        // +1 to make this user facing
        _visibleCurrentResultIndex = indexOfClosestPrevResult + 1;
      }
    }
  } else if (_visibleCurrentResultIndex == 1) {
    _visibleCurrentResultIndex = [self _totalResultsAcrossLists];
  } else {
    _visibleCurrentResultIndex -= 1;
  }
  [self _setFocusToNewResultIndex];
  [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
}

- (void)nextButtonClicked
{
  if ([self _totalResultsAcrossLists] == 0) {
    return;
  }

  if (_visibleCurrentResultIndex == 0) { // multiple layers or non-result selected
    NSArray<NSNumber *> *const resultsInLayerList = [self _resultsInLayerList];
    if (_closestPrevResultID != nil) {
      if (_closestPrevResultID.intValue == 0) { // There is not a result above the current selection in the layer list
        _closestPrevResultID = [self _getLastResultFromPreviousSection];
      }

      // find the index of the result above the current selection
      if ([resultsInLayerList containsObject:_closestPrevResultID]) {
        const NSUInteger indexOfClosestPrevResult = [resultsInLayerList indexOfObject:_closestPrevResultID];
        // +2 bc we need the next index and to make it the user facing index
        _visibleCurrentResultIndex =
          [_resultsForSurface objectForKey:[NSNumber numberWithInt:SearchSectionComponentList]].count +
          indexOfClosestPrevResult + 2;
      } else {
        const NSUInteger indexOfClosestPrevResult = [[self _resultsInComponentList] indexOfObject:_closestPrevResultID];
        // +2 bc we need the next index and to make it the user facing index
        _visibleCurrentResultIndex = indexOfClosestPrevResult + 2;
      }

      // circle around if the visible index is larger than the number of results
      if (_visibleCurrentResultIndex > [self _totalResultsAcrossLists]) {
        _visibleCurrentResultIndex = 1;
      }
    }
  } else if (_visibleCurrentResultIndex == [self _totalResultsAcrossLists]) {
    _visibleCurrentResultIndex = 1;
  } else {
    _visibleCurrentResultIndex += 1;
  }
  [self _setFocusToNewResultIndex];
  [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
}

- (NSNumber *)_getLastResultFromPreviousSection
{
  // If there is no result in the layer list above the selected layer
  // check the component list
  if ([[self _resultsInComponentList] count] > 0) {
    return [[self _resultsInComponentList] lastObject];
  } else {
    // else circle back to end or layer list
    return [[self _resultsInLayerList] lastObject];
  }
}

- (FilterCategory)currentFilterCategory
{
  return _filterCategory;
}

- (void)setIsSearching:(BOOL)newState
{
  _wasSearching = _isSearching;
  _isSearching = newState;
}

- (void)updateResultHintIndexForPatch:(NSArray<NSNumber *> *)selectedPatches
{
  if (selectedPatches.count > 1) {
    _visibleCurrentResultIndex = 0;
    [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
    return;
  }

  // first check if the patch results in the Component list
  NSArray<NSNumber *> *resultsInComponentList =
    [_resultsForSurface objectForKey:[NSNumber numberWithInt:SearchSectionComponentList]];
  if (resultsInComponentList) {
    if ([resultsInComponentList containsObject:[selectedPatches firstObject]]) {
      _visibleCurrentResultIndex = [resultsInComponentList indexOfObject:[selectedPatches firstObject]] + 1;
      [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
      return;
    }
  }
  // if not, check if there are results in the Layer list
  NSArray<NSNumber *> *resultsInLayerList = [self _resultsInLayerList];
  if (resultsInLayerList) {
    if ([resultsInLayerList containsObject:[selectedPatches firstObject]]) {
      _visibleCurrentResultIndex =
        [resultsInLayerList indexOfObject:[selectedPatches firstObject]] + 1 + resultsInComponentList.count;
      [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
      return;
    } else {
      // This should mean the layer selected is not a search result.
      // When the _visibleCurrentResultIndex is 0, we know that no search result is selected.
      // Set the result hint to be empty.
      _visibleCurrentResultIndex = 0;
      [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
    }
  }
}

- (void)setLastSelectedLayer:(NSNumber *)lastSelectedLayer withObserverID:(id<DELayerSearchObserver>)observer
{
  _lastSelectedLayer = lastSelectedLayer;
  _lastSelectedObserver = observer;
}

- (void)selectLastIndex
{
  [_lastSelectedObserver setFocusForResult:_lastSelectedLayer];
}

#pragma mark - Helpers

- (NSArray<NSNumber *> *)_resultsInLayerList
{
  return [_resultsForSurface objectForKey:@(SearchSectionLayerList)];
}

- (NSArray<NSNumber *> *)_resultsInComponentList
{
  return [_resultsForSurface objectForKey:@(SearchSectionComponentList)];
}

- (NSUInteger)_layerCountBeforeSearching
{
  NSUInteger total = 0;
  if (self.dataSource.currentContainer.isRoot) {
    total += self.dataSource.currentContainer.editorData.documentComponentOrdering.count;
  }
  total += self.dataSource.currentContainer.layerHierarchy.identifierSet.count;

  return total;
}

- (void)_cancelSearch
{
  for (id<DELayerSearchObserver> obs in _observers.allObjects) {
    [obs cancelSearch];
  }

  _totalResults = 0;
}

- (void)_updateTotalResultsCount
{
  _totalResults = [self _totalResultsAcrossLists];
}

- (NSUInteger)_totalResultsAcrossLists
{
  NSUInteger total = 0;
  for (NSArray<DEPatchContainer *> *resultsInSurface in [_resultsForSurface allValues]) {
    total += resultsInSurface.count;
  }
  return total;
}

- (void)_setFocusToNewResultIndex
{
  if (_visibleCurrentResultIndex == 0 && _lastSelectedLayer != nil) { // multiple layers or non-layer selected
    [self selectLastIndex];
    [self updateResultHintIndexForPatch:@[ _lastSelectedLayer ]];
    return;
  }

  // first check if there are results in the Component list
  NSArray<NSNumber *> *resultsInComponentList = [self _resultsInComponentList];
  if (resultsInComponentList && resultsInComponentList.count >= _visibleCurrentResultIndex) {
    // get componentlist observer
    for (id<DELayerSearchObserver> obs in _observers.allObjects) {
      if (obs.canProcessComponentsResults) {
        if (resultsInComponentList.count > 0) {
          // notify component list of the identifier we want to select
          NSNumber *layer = resultsInComponentList[_visibleCurrentResultIndex - 1];
          [obs setFocusForResult:layer];
          _lastSelectedLayer = layer;
          _lastSelectedObserver = obs;
        }
      }
    }
  } else {
    // if not, check if there are results in the Layer list
    NSArray<NSNumber *> *resultsInLayerList = [self _resultsInLayerList];
    if (resultsInLayerList && (resultsInLayerList.count + resultsInComponentList.count) >= _visibleCurrentResultIndex) {
      // get layerlist observer
      for (id<DELayerSearchObserver> obs in _observers.allObjects) {
        if (obs.canProcessLayerSectionResults) {
          if (resultsInLayerList.count > 0) {
            // notify layer list of the identifier we want to select
            NSNumber *layer = resultsInLayerList[_visibleCurrentResultIndex - resultsInComponentList.count - 1];
            [obs setFocusForResult:layer];
            _lastSelectedLayer = layer;
            _lastSelectedObserver = obs;
          }
        }
      }
    }
  }
}

#pragma mark - Observers

- (void)addObserver:(id<DELayerSearchObserver>)observer
{
  [_observers addObject:observer];
}

- (void)removeObserver:(id<DELayerSearchObserver>)observer
{
  [_observers removeObject:observer];
}

- (NSString *)_formatFilterToString:(FilterCategory)filter
{
  switch (filter) {
    case NoneFilterCategory:
      return @"NoneFilterCategory";
    case ComponentFilterCategory:
      return @"ComponentFilterCategory";
    case GroupFilterCategory:
      return @"GroupFilterCategory";
    case ImageFilterCategory:
      return @"ImageFilterCategory";
    case ShapeFilterCategory:
      return @"ShapeFilterCategory";
    case TextFilterCategory:
      return @"TextFilterCategory";
    case VideoFilterCategory:
      return @"VideoFilterCategory";
    default:
      DEReportMustFix(@"Unexpected FilterCategory.");
      break;
  }

  return @"UndefinedFilterCategory";
}

#pragma mark - Search Logic

- (NSArray<DEPatchContainer *> *)_searchOnComponents:(NSString *)query withCatergory:(FilterCategory)filter
{
  NSMutableArray<DEPatchContainer *> *results = [NSMutableArray new];

  if (filter == NoneFilterCategory || filter == ComponentFilterCategory) {
    [self.dataSource.currentContainer.editorData.documentComponentOrdering
      enumerateObjectsUsingBlock:^(NSString *_Nonnull prototype, NSUInteger idx, BOOL *_Nonnull stop) {
        // Don't include patches in the layer search
        DEComponent *docComponent =
          [self.dataSource.modelController.composition documentComponentWithPrototype:prototype];
        // Only include patches in the layer search
        if (docComponent.type == DEPatchTypeLayer) {
          if (([docComponent.name.lowercaseString rangeOfString:query.lowercaseString].location != NSNotFound)) {
            [results addObject:docComponent];
          }
        }
      }];
  }

  NSArray<NSNumber *> *const patchIds = [results valueForKey:@"identifier"];
  [self _processSearchResults:patchIds section:SearchSectionComponentList searchFlattenedHierarchy:nil];

  return [results copy];
}

- (nullable DEFlattenedLayerHierarchyModel *)_flattendedLayerUsingSearchResults:(NSArray<DEPatchInstance *> *)results
{
  auto currentContainer = self.dataSource.currentContainer;
  if (!currentContainer) {
    return nil;
  }
  // create list of layers to keep for our new search hierarchy
  __block auto layersToKeep = std::unordered_set<DEIdentifier>();
  for (DEPatchInstance *layer in results) {
    DELayer *l = [currentContainer.layerHierarchy find:layer.identifier];
    if (l) {
      layersToKeep.emplace(l.identifier);

      // keep parent layers
      DELayer *parent = [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:l.identifier];
      while (parent != nil && parent.identifier != DEIdentifierInvalid &&
             parent.identifier != currentContainer.identifier) {
        layersToKeep.emplace(parent.identifier);
        parent = [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:parent.identifier];
      }

      // if layer is masking layers, keep those
      if (l.maskedLayers.count > 0) {
        [l.maskedLayers enumerateObjectsUsingBlock:^(DELayer *_Nonnull layerObj, NSUInteger idx, BOOL *_Nonnull stop) {
          layersToKeep.emplace(layerObj.identifier);
        }];
      }

      // if layer is masked by another, keep the other
      if ([currentContainer.layerHierarchy isLayerMasked:layer.identifier]) {
        [currentContainer.layerHierarchy enumerateChildren:^(DELayer *_Nonnull child,
                                                             DELayer *_Nonnull parentObj,
                                                             DELayer *_Nullable maskedBy,
                                                             NSUInteger level,
                                                             BOOL *_Nonnull stop) {
          if (maskedBy && [maskedBy.maskedLayers containsObject:l]) {
            layersToKeep.emplace(maskedBy.identifier);
          }
        }];
      }
    }
  }

  // create our new hierarchy using layers from our search results
  DELayerHierarchy *searchHierarchy =
    [currentContainer.layerHierarchy layerHierarchyByKeepingLayersPassingTest:^BOOL(DELayer *l) {
      if (l.identifier == currentContainer.layerHierarchy.root.identifier) {
        return YES;
      }
      return (layersToKeep.count(l.identifier) > 0);
    }];

  return [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:searchHierarchy
                     patchGraph:currentContainer.patchGraph
                   lockedLayers:currentContainer.editorData.lockedLayers ?: [NSSet set]
                     mainLookup:self.dataSource.modelController.mainLookup];
}

- (NSArray<NSNumber *> *)_searchLayerSection:(NSString *)query withCatergory:(FilterCategory)filter
{
  auto currentContainer = self.dataSource.currentContainer;
  NSArray<DEPatchInstance *> *results;
  if (filter != NoneFilterCategory) {
    // search using filter category
    switch (filter) {
      case NoneFilterCategory:
        break;
      case ComponentFilterCategory:
        results = [currentContainer findLayersWithLocalComponentPrefixAndQuery:query];
        break;
      case GroupFilterCategory:
        results = [currentContainer findLayersMatchingPrototype:DEPatchPrototypeLayerGroup andQuery:query];
        break;
      case ImageFilterCategory:
        results = [currentContainer findLayersMatchingPrototype:DEPatchPrototypeImageLayer andQuery:query];
        break;
      case ShapeFilterCategory:
        results = [currentContainer findLayersMatchingPrototypes:@[
          DEPatchPrototypeShapeLayer,
          DEPatchPrototypeRectangleLayer,
          DEPatchPrototypeCircle,
          DEPatchPrototypeEllipse
        ]
                                                        andQuery:query];
        break;
      case TextFilterCategory:
        results = [currentContainer findLayersMatchingPrototype:DEPatchPrototypeTextLayer andQuery:query];
        break;
      case VideoFilterCategory:
        results = [currentContainer findLayersMatchingPrototype:DEPatchPrototypeVideoLayer andQuery:query];
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(FilterCategory, filter);
        break;
    }
  } else {
    results = [currentContainer findLayersMatchingSearchQuery:query];
  }

  DEFlattenedLayerHierarchyModel *searchFlattenedHierarchy = [self _flattendedLayerUsingSearchResults:results];

  NSMutableArray<NSNumber *> *searchResults = [NSMutableArray array];
  [searchFlattenedHierarchy.layer enumerateChildren:^(DEFlattenedLayerHierarchyLayer *_Nonnull child,
                                                      DEFlattenedLayerHierarchyLayer *_Nonnull parent,
                                                      DEFlattenedLayerHierarchyLayer *_Nullable maskedBy,
                                                      BOOL *_Nonnull stop) {
    DEPatchInstance *patch = [currentContainer findPatchWithIdentifier:child.identifier.deIdentifierValue];
    if (patch) {
      if ([results containsObject:patch] && ![searchResults containsObject:@(patch.identifier)]) {
        [searchResults addObject:@(patch.identifier)];
      }
    }
  }];

  NSArray<NSNumber *> *const patchIds = [searchResults copy];

  [self _processSearchResults:patchIds
                      section:SearchSectionLayerList
     searchFlattenedHierarchy:searchFlattenedHierarchy];

  return patchIds;
}

#pragma mark - DELayerSearchObserver

- (void)searchQueryChanged:(NSString *)query withFilterCategory:(FilterCategory)filter
{
  [_resultsForSurface removeAllObjects];

  _filterCategory = filter;
  _query = query;

  BOOL filterEmpty = (_filterCategory == NoneFilterCategory);
  BOOL textEmpty = _query.length == 0;

  // if search cancelled or empty
  if (filterEmpty && textEmpty) {
    [self setIsSearching:NO];
    [self _cancelSearch];
    return;
  }

  [self setIsSearching:YES];

  // Only search components if we are at the root level.
  if (self.dataSource.currentContainer.isRoot) {
    auto componentResults = [self _searchOnComponents:query withCatergory:filter];
    for (id<DELayerSearchObserver> obs in _observers.allObjects) {
      if (obs.canProcessComponentsResults) {
        [obs processedComponentsResults:componentResults forQuery:query withCatergory:filter];
      }
    }
  }

  // Search on layers section:
  auto layerResults = [self _searchLayerSection:query withCatergory:filter];
  for (id<DELayerSearchObserver> obs in _observers.allObjects) {
    if (obs.canProcessLayerSectionResults) {
      [obs processedLayerSectionResults:layerResults forQuery:query withCatergory:filter];
    }
  }

  if (_totalResults == 0) {
    _visibleCurrentResultIndex = 0;
  }

  [_delegate updateSearchViewHintWithCurrentIndex:_visibleCurrentResultIndex outOf:_totalResults];
}

- (void)_processSearchResults:(NSArray<NSNumber *> *)results
                      section:(SearchSection)section
     searchFlattenedHierarchy:(nullable DEFlattenedLayerHierarchyModel *)searchFlattenedHierarchy
{
  if (searchFlattenedHierarchy) {
    _searchFlattenedHierarchy = searchFlattenedHierarchy;
  }

  [_resultsForSurface setObject:results forKey:@(section)];

  [self _updateTotalResultsCount];

  // After we have received results from all observers and _shouldSelectFirstResult...
  if (_resultsForSurface.count == _observers.count && _shouldSelectFirstResult) {
    // ...select the first result
    _visibleCurrentResultIndex = (_totalResults > 0) ? 1 : 0;
    [self _setFocusToNewResultIndex];

    [_debounceTimer invalidate];
    auto __weak weakSelf = self;
    _debounceTimer = [NSTimer scheduledTimerWithTimeInterval:1
                                                     repeats:NO
                                                       block:^(NSTimer *_Nonnull timer) {
                                                         [weakSelf _debounceTimerDidFire];
                                                       }];
  }
}

- (void)_debounceTimerDidFire
{
  const BOOL stringPresent = _query.length != 0;
  if ([self isSearching]) {
    [[DEFalcoAnalytics sharedAnalytics] logSearchWithFilter:[self _formatFilterToString:_filterCategory]
                                                  andString:stringPresent
                                         andNumberOfResults:@(_totalResults)];
    NSUInteger layerCountAfterSearch =
      [[_searchFlattenedHierarchy.layerHierarchy identifierSet] count] + [[self _resultsInComponentList] count];
    [[DEFalcoAnalytics sharedAnalytics] logLayerCountBeforeSearch:[self _layerCountBeforeSearching]
                                                    andCountAfter:layerCountAfterSearch];
  }
}

@end
