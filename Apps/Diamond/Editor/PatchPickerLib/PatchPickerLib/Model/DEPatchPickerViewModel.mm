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

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchPickerItemModelIdentifier.h>
#import <EditorLib/DEPatchPickerViewModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <PatchPickerCore/DEPatchPickerAsyncSectionController.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>
#import <PatchPickerCore/DEPatchSuggestionsUIProvider.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSIndexPath+DAdditions.h>

#import "DEPatchPickerAsyncSectionUtils.h"
#import "DEPatchPickerItemModel+Factories.h"

static NSString *const kDEPatchPickerAnalyticsPatchSuggestionsEventKey = @"patch_suggestions_event";
static NSString *const kDEPatchPickerAnalyticsSelectedSuggestedPatchPrototype =
  @"suggestions_selected_suggested_patch_with_prototype";
static NSString *const kDEPatchPickerAnalyticsIndexOfSelectedSuggestedPatch =
  @"suggestions_index_of_selected_suggested_patch";
static NSString *const kDEPatchPickerAnalyticsCurrentlySelectedPatchPrototype =
  @"suggestions_prototype_of_currently_selected_patch";
static NSString *const kDEPatchPickerAnalyticsCurrentlySelectedPatchTypeVariant =
  @"suggestions_typevariant_of_currently_selected_patch";
static NSString *const kDEPatchPickerAnalyticsCurrentlySelectedPatchSubtypeVariant =
  @"suggestions_subtypevariant_of_currently_selected_patch";
static NSString *const kDEPatchPickerAnalyticsCurrentlyDisplayedSuggestedPrototypes =
  @"suggestions_list_of_suggested_patch_prototypes";
static NSString *const kDEPatchPickerAnalyticsSuggestionsGeneratedFromSelectedPort =
  @"suggestions_currently_selected_port";
static NSString *const kDEPatchPickerAnalyticsSuggestionsSelectedPortIsInput =
  @"suggestions_currently_selected_port_is_input";
static NSString *const kDEPatchPickerAnalyticsSuggestionsSelectedPortTag = @"suggestions_currently_selected_port_tag";
static NSString *const kDEPatchPickerAnalyticsNumberOfCurrentlyDisplayedSuggestions =
  @"suggestions_number_of_suggested_patches";
static NSString *const kDEPatchPickerAnalyticsSuggestedPatchIsPlacedBetweenTwoOtherPatches =
  @"suggestions_inserted_suggested_patch_between_two_others";
static NSString *const kDEPatchPickerAnalyticsLeftOutputPatchForInBetweenConnection =
  @"suggestions_left_output_patch_prototype_for_in_between_connection";
static NSString *const kDEPatchPickerAnalyticsLeftOutputPortForInBetweenConnection =
  @"suggestions_left_output_port_tag_for_in_between_connection";
static NSString *const kDEPatchPickerAnalyticsRightInputPatchForInBetweenConnection =
  @"suggestions_right_input_patch_prototype_for_in_between_connection";
static NSString *const kDEPatchPickerAnalyticsRightInputPortForInBetweenConnection =
  @"suggestions_right_input_port_tag_for_in_between_connection";

@implementation DEPatchPickerViewModel {
  NSArray<NSString *> *_patchSections;
  NSArray<id<DEPatchPickerAsyncSectionController>> *_asyncSections;
  NSArray<DEPatchPickerSectionModel *> *_patchSectionModels;
  NSDictionary<NSString *, NSDictionary<NSNumber *, NSString *> *> *_patchCategories;
  NSDictionary<NSString *, NSArray<DEPatchPickerItemModelIdentifier *> *> *_patchData;
  NSInteger _patchesTotal;
  NSArray<NSString *> *_layerSections;
  NSArray<DEPatchPickerSectionModel *> *_layerSectionModels;
  NSDictionary<NSString *, NSDictionary<NSNumber *, NSString *> *> *_layerCategories;
  NSDictionary<NSString *, NSArray<DEPatchPickerItemModelIdentifier *> *> *_layerData;
  NSInteger _layersTotal;
  NSMutableDictionary<DEPatchPickerItemModelIdentifier *, DEPatchPickerItemModel *> *_patchPickerItems;
  NSString *_filter;
  id<DEPatchSuggestionsUIProvider> _suggestionsUIModel;

  // We need to cache some state for async sections
  NSMutableDictionary<DEPatchPickerSectionModel *, id<DEPatchPickerAsyncSectionController>>
    *_asyncSectionControllersBySectionModel;
  NSMutableDictionary<DEPatchPickerSectionModel *, NSArray<id<DEPatchPickerAsyncSectionItem>> *>
    *_loadedDataByAsyncSectionModel;
  NSMutableDictionary<NSString *, DEPatchPickerSectionModel *> *_sectionModelByAsyncSectionIdentifier;
}

- (instancetype)initWithTab:(DEPatchPickerType)tab
  suggestedPatchesUIProvider:(nullable id<DEPatchSuggestionsUIProvider>)suggestedPatchesUIProvider
{
  self = [super init];
  if (!self) {
    return nil;
  }
  self.activeTab = tab;
  _filter = @"";
  _suggestionsUIModel = suggestedPatchesUIProvider;
  _patchPickerItems = [NSMutableDictionary dictionary];
  return self;
}

// NOTE: This expects mains to be in the order that they should be displayed.
- (BOOL)loadPatches:(NSArray<DEPatchLibraryMain *> *)patchMains
                 forFilter:(NSString *)filter
          suggestedPatches:(NSArray<DEPatchSuggestionModel *> *)suggestedPatches
                 andLayers:(NSArray<DEPatchLibraryMain *> *)layerMains
          withSystemLookup:(DESystemLookup *)systemLookup
  asyncSectionsLoadingData:(nonnull NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncSections
{
  // Reset our async section state here. We do this here so we only do it once
  // as opposed to inside of the _loadPatches method, which gets delegated to.
  for (id<DEPatchPickerAsyncSectionController> controller in _asyncSectionControllersBySectionModel.allValues) {
    [controller cancelQuery];
  }
  _asyncSectionControllersBySectionModel = [NSMutableDictionary new];
  _loadedDataByAsyncSectionModel = [NSMutableDictionary new];
  _sectionModelByAsyncSectionIdentifier = [NSMutableDictionary new];
  NSIndexPath *const beforeDiffSelection = [self indexForItem:_selectedItem];
  DEPatchPickerItemModelIdentifier *const beforeIdentifier = _selectedItem;

  BOOL patchesChanged = [self _loadPatches:patchMains
                          suggestedPatches:suggestedPatches
                                    forTab:DEPatchPickerTypePatch
                              systemLookup:systemLookup
                  asyncSectionsLoadingData:asyncSections];

  BOOL layersChanged = [self _loadPatches:layerMains
                         suggestedPatches:suggestedPatches
                                   forTab:DEPatchPickerTypeLayer
                             systemLookup:systemLookup
                 asyncSectionsLoadingData:asyncSections];

  // Reset our selection if we reloaded and it no longer exists
  if (patchesChanged || layersChanged) {
    if (beforeDiffSelection && beforeIdentifier) {
      if ([self indexPathExists:beforeDiffSelection]) {
        DEPatchPickerItemModelIdentifier *const afterIdentifier = [self itemIdForIndexPath:beforeDiffSelection];
        if (![beforeIdentifier isEqualTo:afterIdentifier]) {
          _selectedItem = nil;
        }
      }
    }
  }

  // After we've updated our data model we should tell the new controllers to fetch data
  for (id<DEPatchPickerAsyncSectionController> controller in _asyncSectionControllersBySectionModel.allValues) {
    [controller fetchResultsForQuery:filter];
  }

  if (_activeTab == DEPatchPickerTypePatch) {
    return patchesChanged;
  } else if (_activeTab == DEPatchPickerTypeLayer) {
    return layersChanged;
  } else {
    return NO;
  }
}

- (BOOL)_loadPatches:(NSArray<DEPatchLibraryMain *> *)mains
          suggestedPatches:(NSArray<DEPatchSuggestionModel *> *)suggestedPatches
                    forTab:(DEPatchPickerType)tab
              systemLookup:(DESystemLookup *)systemLookup
  asyncSectionsLoadingData:(nonnull NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncSections
{
  NSMutableArray<NSString *> *sections = [NSMutableArray array];
  NSMutableDictionary<NSString *, NSMutableDictionary<NSNumber *, NSString *> *> *categories =
    [NSMutableDictionary dictionary];
  NSMutableDictionary<NSString *, NSMutableArray<DEPatchPickerItemModelIdentifier *> *> *data =
    [NSMutableDictionary dictionary];
  NSInteger total = mains.count;

  if (tab == DEPatchPickerTypePatch && suggestedPatches.count > 0) {
    // "Suggestions" will only be displayed in the Patches tab
    [self _addSuggestedPatches:suggestedPatches
                    toSections:sections
                    categories:categories
                          data:data
              withSystemLookup:systemLookup];
  }

  NSString *lastSection;
  NSString *lastCategory;
  NSUInteger itemNum = 0;
  for (DEPatchLibraryMain *main in mains) {
    NSString *section = main.libraryInfo.pickerSource;
    NSString *category = main.libraryInfo.pickerCategory;
    if ([category isEqualToString:@"Other"]) {
      category = nil;
    }
    if (![section isEqualToString:lastSection]) {
      [sections addObject:section];
      [categories setObject:[NSMutableDictionary dictionary] forKey:section];
      [data setObject:[NSMutableArray array] forKey:section];
      lastSection = section;
      lastCategory = nil;
      itemNum = 0;
    }
    if ((lastCategory == nil && category != nil) || (lastCategory != nil && category == nil) ||
        (category != nil && lastCategory != nil && ![category isEqualToString:lastCategory])) {
      NSString *categoryText = category ?: @"Other";
      [[categories objectForKey:section] setObject:categoryText forKey:@(itemNum)];
      lastCategory = category;
    }
    DEPatchPickerItemModel *model = [DEPatchPickerItemModel fromLibraryMain:main systemLookup:systemLookup];
    _patchPickerItems[model.identifier] = model;
    [[data objectForKey:main.libraryInfo.pickerSource] addObject:model.identifier];
    itemNum++;
  }

  // We want to add our async sections here but we also need to special case
  // how we turn these into sections when we call -_createSectionModels below,
  // so keep a copy of our sections *without* the async sections and let _createSectionModels
  // handle making section models for all our async sections.
  NSArray<NSString *> *sectionsWithoutAsync = [sections copy];
  // Register async sections here too so we can show a loading indicator
  // For now, these sections will show up in both tabs
  for (id<DEPatchPickerAsyncSectionController> controller in asyncSections) {
    [sections addObject:controller.sectionTitle];
  }

  BOOL changed = NO;
  NSDictionary<NSString *, NSArray<DEPatchPickerItemModelIdentifier *> *> *copiedData = [data copy];
  if (tab == DEPatchPickerTypePatch) {
    changed = !([copiedData isEqualToDictionary:_patchData] && [_patchSections isEqualToArray:sections]);
    _patchSections = [sections copy];
    NSArray<DEPatchPickerSectionModel *> *sectionModels = [self _createSectionModels:sectionsWithoutAsync
                                                                       asyncSections:asyncSections];
    _patchSectionModels = sectionModels;
    _patchCategories = [categories copy];
    _patchData = copiedData;
    _patchesTotal = total;
  } else {
    changed = !([copiedData isEqualToDictionary:_layerData] && [_layerSections isEqualToArray:sections]);
    _layerSections = [sections copy];
    NSArray<DEPatchPickerSectionModel *> *sectionModels = [self _createSectionModels:sectionsWithoutAsync
                                                                       asyncSections:asyncSections];
    _layerSectionModels = sectionModels;
    _layerCategories = [categories copy];
    _layerData = copiedData;
    _layersTotal = total;
  }
  return changed;
}

- (BOOL)isLoadingAsyncResults
{
  for (DEPatchPickerSectionModel *section in _asyncSectionControllersBySectionModel) {
    if (_loadedDataByAsyncSectionModel[section] == nil) {
      return YES;
    }
  }
  return NO;
}

- (NSInteger)numberOfTabs
{
  return 2;
}

- (NSInteger)numberOfSections
{
  return [self _sections].count;
}

- (NSInteger)numberOfItemsInSection:(NSInteger)section
{
  if ([self sectionIsLoading:section]) {
    return 1;
  }
  return [self _section:section].count;
}

- (BOOL)sectionIsAsync:(NSInteger)section
{
  DEPatchPickerSectionModel *const sectionModel = self.sectionModels[section];
  if (!sectionModel) {
    return NO;
  }
  return (BOOL)(_asyncSectionControllersBySectionModel[sectionModel] != nil);
}

- (BOOL)sectionIsLoading:(NSInteger)section
{
  DEPatchPickerSectionModel *const sectionModel = self.sectionModels[section];
  if (!sectionModel) {
    return NO;
  }
  id<DEPatchPickerAsyncSectionController> controller = _asyncSectionControllersBySectionModel[sectionModel];
  return (BOOL)(controller && _loadedDataByAsyncSectionModel[sectionModel] == nil);
}

- (NSUInteger)searchCountForPickerType:(DEPatchPickerType)patchPickerType
{
  switch (patchPickerType) {
    case DEPatchPickerTypePatch:
      return _patchesTotal;
    case DEPatchPickerTypeLayer:
      return _layersTotal;
    default:
      return 0;
  }
}

- (nullable DEPatchPickerItemModelIdentifier *)itemIdForIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath == nil) {
    return nil;
  }
  return [self _sectionForIndexPath:indexPath][indexPath.item];
}

- (nullable DEPatchPickerItemModel *)itemForIndexPath:(NSIndexPath *)indexPath
{
  if (auto identifier = [self itemIdForIndexPath:indexPath]) {
    return [self patchPickerItemModelFromId:identifier];
  }
  return nil;
}

- (nullable NSIndexPath *)indexForItem:(DEPatchPickerItemModelIdentifier *)item
{
  auto haystack = [self _data];
  __block NSIndexPath *indexPath = nil;
  [[self _sections] enumerateObjectsUsingBlock:^(NSString *_Nonnull key, NSUInteger section, BOOL *_Nonnull stop) {
    NSArray<DEPatchPickerItemModelIdentifier *> *items = haystack[key];
    NSUInteger idx = [items indexOfObject:item];
    if (NSNotFound != idx) {
      *stop = YES;
      indexPath = [NSIndexPath indexPathForItem:idx inSection:section];
    }
  }];

  return indexPath;
}

- (nullable DEPatchPickerItemModelIdentifier *)_selectedItemExcludingLoadingItems:
  (nullable DEPatchPickerItemModelIdentifier *)item
{
  if (!item) {
    return nil;
  }
  if (DEPatchPickerIsIdentifierLoading(item)) {
    return nil;
  }
  return item;
}

- (void)selectFirstItem
{
  if ([self numberOfSections]) {
    if (const auto numItems = [self numberOfItemsInSection:0]) {
      _selectedItem = [self
        _selectedItemExcludingLoadingItems:[self itemIdForIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]]];
    }
  }
}

- (void)selectLastItem
{
  if (const auto numberOfSections = [self numberOfSections]) {
    NSUInteger lastSection = numberOfSections - 1;
    if (const auto numItems = [self numberOfItemsInSection:lastSection]) {
      NSUInteger lastItem = numItems - 1;
      _selectedItem =
        [self _selectedItemExcludingLoadingItems:[self itemIdForIndexPath:[NSIndexPath indexPathForItem:lastItem
                                                                                              inSection:lastSection]]];
    }
  }
}

- (NSString *)categoryForIndexPath:(NSIndexPath *)indexPath
{
  if ([self sectionIsAsync:indexPath.section]) {
    return nil;
  }
  if (indexPath == nil || [self _sections].count < indexPath.section) {
    return nil;
  }
  return [[[self _categories] objectForKey:[self _sections][indexPath.section]] objectForKey:@(indexPath.item)];
}

- (NSString *)sectionForIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath == nil) {
    return nil;
  }
  return [self _sections][indexPath.section];
}

- (BOOL)sectionHasCategories:(NSInteger)section
{
  if ([self sectionIsAsync:section]) {
    return NO;
  }
  return [[self _categories] objectForKey:[self _sections][section]].count > 0;
}

- (BOOL)indexPathExists:(NSIndexPath *)indexPath
{
  if (indexPath == nil) {
    return NO;
  }
  return indexPath.section < [self _sections].count && indexPath.item < [self _section:indexPath.section].count;
}

- (NSArray<DEPatchPickerSectionModel *> *)sectionModels
{
  if (_activeTab == DEPatchPickerTypePatch) {
    return _patchSectionModels;
  } else if (_activeTab == DEPatchPickerTypeLayer) {
    return _layerSectionModels;
  } else {
    return @[];
  }
}

- (NSArray<DEPatchPickerSectionModel *> *)_createSectionModels:(NSArray<NSString *> *)sections
                                                 asyncSections:
                                                   (NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncSections
{
  NSMutableArray<DEPatchPickerSectionModel *> *result = [NSMutableArray array];
  for (NSString *section in sections) {
    [result addObject:[[DEPatchPickerSectionModel alloc] initWithName:section]];
  }
  // For now, async sections always go at the bottom
  for (id<DEPatchPickerAsyncSectionController> controller in asyncSections) {
    DEPatchPickerSectionModel *const section = [[DEPatchPickerSectionModel alloc] initWithName:controller.sectionTitle];
    [result addObject:section];
    // Record in our map so we can answer questions later about this section
    _asyncSectionControllersBySectionModel[section] = controller;
    // This allows us to look up the section model from the controller
    _sectionModelByAsyncSectionIdentifier[controller.sectionIdentifier] = section;
  }
  return [result copy];
}

- (NSArray<DEPatchPickerItemModelIdentifier *> *)_loadingItemForSection:(NSInteger)section
{
  id<DEPatchPickerAsyncSectionController> controller =
    _asyncSectionControllersBySectionModel[self.sectionModels[section]];
  return @[ DEMakeAsyncSectionLoadingIdentifier(controller.sectionIdentifier) ];
}

- (NSArray<DEPatchPickerItemModelIdentifier *> *)itemsForSection:(NSInteger)section
{
  if ([self sectionIsLoading:section]) {
    return [self _loadingItemForSection:section];
  }
  return [[self _section:section] copy];
}

- (nullable id<DEPatchPickerAsyncSectionController>)asyncControllerForSection:(NSInteger)section
{
  DEPatchPickerSectionModel *const sectionModel = self.sectionModels[section];
  if (!sectionModel) {
    return nil;
  }
  return _asyncSectionControllersBySectionModel[sectionModel];
}

- (NSInteger)numberOfResultsForTab:(DEPatchPickerType)tab
{
  switch (tab) {
    case DEPatchPickerTypePatch:
      return _patchesTotal;
    case DEPatchPickerTypeLayer:
      return _layersTotal;
    default:
      return 0;
  }
}

- (nullable DEPatchPickerItemModel *)patchPickerItemModelFromId:(DEPatchPickerItemModelIdentifier *)identifier
{
  if (DEPatchPickerIsIdentifierLoading(identifier)) {
    return [DEPatchPickerItemModel loadingIndicatorForSectionIdentifier:identifier.name];
  }
  return _patchPickerItems[identifier];
}

- (nullable NSIndexPath *)indexPathForAsyncSection:(id<DEPatchPickerAsyncSectionController>)section
                                         itemIndex:(NSUInteger)itemIndex
{
  for (DEPatchPickerSectionModel *sectionModel in _asyncSectionControllersBySectionModel) {
    id<DEPatchPickerAsyncSectionController> controller = _asyncSectionControllersBySectionModel[sectionModel];
    if (controller == section) {
      NSUInteger sectionIndex = [[self sectionModels] indexOfObject:sectionModel];
      return [NSIndexPath indexPathForItem:itemIndex inSection:sectionIndex];
    }
  }
  return nil;
}

- (NSArray<DEPatchPickerItemModelIdentifier *> *)_sectionForIndexPath:(NSIndexPath *)indexPath
{
  return [self _section:indexPath.section];
}

- (NSArray<DEPatchPickerItemModelIdentifier *> *)_section:(NSInteger)section
{
  if (section >= [self _sections].count) {
    DEReportMustFix(@"Section index %ld out of bounds for: %@ with count %lu",
                    (long)section,
                    [self _sections],
                    (unsigned long)[self _sections].count);
    return nil;
  }
  if ([self sectionIsLoading:section]) {
    return [self _loadingItemForSection:section];
  }
  return [[self _data] objectForKey:[self _sections][section]];
}

- (NSArray<NSString *> *)_sections
{
  if (_activeTab == DEPatchPickerTypePatch) {
    return _patchSections;
  } else if (_activeTab == DEPatchPickerTypeLayer) {
    return _layerSections;
  } else {
    return @[];
  }
}

- (NSDictionary<NSString *, NSDictionary<NSNumber *, NSString *> *> *)_categories
{
  if (_activeTab == DEPatchPickerTypePatch) {
    return _patchCategories;
  } else if (_activeTab == DEPatchPickerTypeLayer) {
    return _layerCategories;
  } else {
    return @{};
  }
}

- (NSDictionary<NSString *, NSArray<DEPatchPickerItemModelIdentifier *> *> *)_data
{
  if (_activeTab == DEPatchPickerTypePatch) {
    return _patchData;
  } else if (_activeTab == DEPatchPickerTypeLayer) {
    return _layerData;
  } else {
    return @{};
  }
}

#pragma mark Patch Suggestions

- (NSString *)_patchSuggestionSectionTitle
{
  return _suggestionsUIModel.suggestionSectionTitle ?: kDEPatchPickerSuggestedSectionName;
}

- (BOOL)indexPathIsFromSuggestionSection:(NSIndexPath *)indexPath
{
  return [[self sectionForIndexPath:indexPath] isEqualToString:[self _patchSuggestionSectionTitle]];
}

/**
 * Adds a "Suggested" category that contains suggested patches
 *
 * This function executes a query on a database to determine which patches should be suggested based on which patch and/or port is currently selected.
 * If no patches or ports are selected, a set of default patches are always suggested as a backup. These default patches are the Interaction, Switch, Animation and Transition patches, commonly referred to as I.S.A.T.
 *
 * @param sections An array of strings for the title of each section
 * @param categories A dictionary containing patches of the same category. Examples include "Animation" or "Device"
 * @param data A dictionary containing patches within the same overall section. In this case, the section (or key) will be "Suggested"
 * @param systemLookup The system lookup is used to initialize a `DEPatchLibraryMain` object, and by extension, the `DEPatchPickerItemModel` object
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected
 * @param selectedInputPort The currently selected input port by which the query will depend on, if one is selected
 * @param selectedOutputPort The currently selected output port by which the query will depend on, if one is selected
 */
- (void)
  _addSuggestedPatches:(NSArray<DEPatchSuggestionModel *> *)suggestedPatches
            toSections:(NSMutableArray<NSString *> *)sections
            categories:(NSMutableDictionary<NSString *, NSMutableDictionary<NSNumber *, NSString *> *> *)categories
                  data:(NSMutableDictionary<NSString *, NSMutableArray<DEPatchPickerItemModelIdentifier *> *> *)data
      withSystemLookup:(DESystemLookup *)systemLookup
{
  NSString *const sectionTitle = [self _patchSuggestionSectionTitle];
  [sections addObject:sectionTitle];
  [categories setObject:[NSMutableDictionary dictionary] forKey:sectionTitle];

  NSMutableArray<DEPatchPickerItemModelIdentifier *> *identifiers = [NSMutableArray array];
  for (DEPatchSuggestionModel *suggestion in suggestedPatches) {
    DEPatchPickerItemModel *model = [DEPatchPickerItemModel fromPatchSuggestion:suggestion];
    [identifiers addObject:model.identifier];
    _patchPickerItems[model.identifier] = model;
  }

  [data setObject:identifiers forKey:sectionTitle];
}

- (BOOL)itemAtIndexPathIsFromSuggestedSection:(NSIndexPath *)indexPath
{
  NSString *sectionName = [self sectionForIndexPath:indexPath];
  return (indexPath.section == 0 && [sectionName isEqualToString:[self _patchSuggestionSectionTitle]]);
}

- (NSDictionary<NSString *, id> *)
  getSuggestionsAnalyticsDataForSelectedItemAtIndexPath:(NSIndexPath *)indexPath
                                      selectedInputPort:(nullable DEPortModel *)selectedInputPort
                                     selectedOutputPort:(nullable DEPortModel *)selectedOutputPort
                                       connectedPatches:
                                         (nullable DPair<DEPatchInstance *, DEPatchInstance *> *)connectedPatches
                                         connectedPorts:(nullable DPair<DEPortModel *, DEPortModel *> *)connectedPorts
                         currentlySelectedPatchInstance:(nullable DEPatchInstance *)currentlySelectedPatchInstance
{
  if (_activeTab != DEPatchPickerTypePatch) {
    // Suggested patches only exist in the "Patches" tab
    // If this is empty, we are not viewing the Patches tab, so there aren't any suggested patches. Return early
    return @{};
  }

  NSMutableDictionary<NSString *, id> *analyticsExtraDataFields = [NSMutableDictionary new];

  if (currentlySelectedPatchInstance) {
    analyticsExtraDataFields[kDEPatchPickerAnalyticsCurrentlySelectedPatchPrototype] =
      currentlySelectedPatchInstance.prototype;
    analyticsExtraDataFields[kDEPatchPickerAnalyticsCurrentlySelectedPatchTypeVariant] =
      @((int)currentlySelectedPatchInstance.typeVariant);
    analyticsExtraDataFields[kDEPatchPickerAnalyticsCurrentlySelectedPatchSubtypeVariant] =
      @((int)currentlySelectedPatchInstance.subtypeVariant.raw);
  }

  if (selectedInputPort || selectedOutputPort) {
    const bool isInput = selectedInputPort != nil;

    DEPortModel *selectedPort = isInput ? selectedInputPort : selectedOutputPort;
    analyticsExtraDataFields[kDEPatchPickerAnalyticsSuggestionsGeneratedFromSelectedPort] = @{
      kDEPatchPickerAnalyticsSuggestionsSelectedPortIsInput : @(isInput),
      kDEPatchPickerAnalyticsSuggestionsSelectedPortTag : @(selectedPort.tag)
    };
  }

  if (connectedPatches && connectedPorts) {
    analyticsExtraDataFields[kDEPatchPickerAnalyticsSuggestedPatchIsPlacedBetweenTwoOtherPatches] = @{
      kDEPatchPickerAnalyticsLeftOutputPatchForInBetweenConnection : connectedPatches.first.prototype,
      kDEPatchPickerAnalyticsRightInputPatchForInBetweenConnection : connectedPatches.second.prototype,
      kDEPatchPickerAnalyticsLeftOutputPortForInBetweenConnection : @(connectedPorts.first.tag),
      kDEPatchPickerAnalyticsRightInputPortForInBetweenConnection : @(connectedPorts.second.tag),
    };
  }

  const NSInteger indexOfSuggestedSection = 0;
  if (![_patchSections[indexOfSuggestedSection] isEqualToString:[self _patchSuggestionSectionTitle]] &&
      [self _categories][kDEPatchPickerSuggestedSectionName] == nil) {
    // There were no suggestions, but for analytics we still want to send the data accumulated thus far
    analyticsExtraDataFields[kDEPatchPickerAnalyticsNumberOfCurrentlyDisplayedSuggestions] = @(0);
    return analyticsExtraDataFields;
  }

  // ... if there were suggestions, add that data to existing payload

  // This key is used to quickly check if a patch-insertion event was through suggestions
  // If a patch is inserted through some other means, this key (and the rest of the data, by extension) would not exist in the payload
  analyticsExtraDataFields[kDEPatchPickerAnalyticsPatchSuggestionsEventKey] = @(1);

  auto *prototypesOfSuggestedPatches = [[self itemsForSection:indexOfSuggestedSection]
    map:^NSString *_Nullable(DEPatchPickerItemModelIdentifier *_Nonnull model) {
      return model.prototype;
    }];

  if ([self itemAtIndexPathIsFromSuggestedSection:indexPath]) {
    DEPatchLibraryMain *selectedPatchLibraryFromSuggestions = [self itemForIndexPath:indexPath].main;
    NSString *suggestedPatchPrototype = selectedPatchLibraryFromSuggestions.libraryInfo.prototype;

    analyticsExtraDataFields[kDEPatchPickerAnalyticsSelectedSuggestedPatchPrototype] = suggestedPatchPrototype;
    NSUInteger indexOfSelectedSuggestedPatch = [prototypesOfSuggestedPatches indexOfObject:suggestedPatchPrototype];
    if (indexOfSelectedSuggestedPatch != NSNotFound) {
      analyticsExtraDataFields[kDEPatchPickerAnalyticsIndexOfSelectedSuggestedPatch] = @(indexOfSelectedSuggestedPatch);
    }
  }

  analyticsExtraDataFields[kDEPatchPickerAnalyticsCurrentlyDisplayedSuggestedPrototypes] = prototypesOfSuggestedPatches;
  analyticsExtraDataFields[kDEPatchPickerAnalyticsNumberOfCurrentlyDisplayedSuggestions] =
    @(prototypesOfSuggestedPatches.count);

  return analyticsExtraDataFields;
}

#pragma mark - Async Sections

- (void)provideResults:(nullable NSArray<id<DEPatchPickerAsyncSectionItem>> *)results
       forAsyncSection:(id<DEPatchPickerAsyncSectionController>)asyncSection
{
  DEPatchPickerSectionModel *const sectionModel = _sectionModelByAsyncSectionIdentifier[asyncSection.sectionIdentifier];
  if (!sectionModel) {
    DEReportWarning(@"Expected to find a section for the -provideResults async callback, but none was found.");
    return;
  }
  // Set the data
  _loadedDataByAsyncSectionModel[sectionModel] = results;
  // Create real data for our section so we can reload now
  NSMutableArray<DEPatchPickerItemModelIdentifier *> *const loadedIDs = [NSMutableArray new];
  for (id<DEPatchPickerAsyncSectionItem> const item in results) {
    DEPatchPickerItemModel *const itemModel = [DEPatchPickerItemModel fromAsyncItem:item];
    // Record this data
    _patchPickerItems[itemModel.identifier] = itemModel;
    [loadedIDs addObject:itemModel.identifier];
  }
  // Set data for all tabs here
  const auto mutateData = [](NSDictionary<NSString *, NSArray<DEPatchPickerItemModelIdentifier *> *> *data,
                             NSString *newSection,
                             NSArray<DEPatchPickerItemModelIdentifier *> *newData) {
    NSMutableDictionary<id, id> *const mutableData = [data mutableCopy];
    mutableData[newSection] = newData;
    return mutableData;
  };
  _patchData = mutateData(_patchData, asyncSection.sectionTitle, loadedIDs);
  _layerData = mutateData(_layerData, asyncSection.sectionTitle, loadedIDs);
}

@end
