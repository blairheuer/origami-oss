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
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchPickerItemModel.h>
#import <EditorLib/DEPatchPickerSectionModel.h>
#import <EditorLib/DESystemLookup.h>
#import <Model/DEPortModel.h>
#import <PatchPickerCore/DEPatchPickerType.h>
#import <Utils/DDefines.h>
#import <Utils/DPair.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchSuggestionModel;
@protocol DEPatchSuggestionsUIProvider;
@protocol DEPatchPickerAsyncSectionItem;
@protocol DEPatchPickerAsyncSectionController;

@interface DEPatchPickerViewModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// The active current selected tab.
@property (nonatomic, readwrite, assign) DEPatchPickerType activeTab;

- (instancetype)initWithTab:(DEPatchPickerType)tab
  suggestedPatchesUIProvider:(nullable id<DEPatchSuggestionsUIProvider>)suggestedPatchesUIProvider
  NS_DESIGNATED_INITIALIZER;

/**
 This is the main method to update the view model based on the latest data. We may be waiting for async results here too.
 Any section in asyncSections will show while loading. If they finish loading and don't get results they may be hidden depending on the section behavior
 */
- (BOOL)loadPatches:(NSArray<DEPatchLibraryMain *> *)patchMains
                 forFilter:(NSString *)filter
          suggestedPatches:(NSArray<DEPatchSuggestionModel *> *)suggestedPatches
                 andLayers:(NSArray<DEPatchLibraryMain *> *)layerMains
          withSystemLookup:(DESystemLookup *)systemLookup
  asyncSectionsLoadingData:(NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncSections;

- (NSInteger)numberOfSections;
- (NSInteger)numberOfItemsInSection:(NSInteger)section;
- (NSUInteger)searchCountForPickerType:(DEPatchPickerType)patchPickerType;
- (BOOL)sectionHasCategories:(NSInteger)section;
- (BOOL)indexPathExists:(NSIndexPath *)indexPath;
- (BOOL)indexPathIsFromSuggestionSection:(NSIndexPath *)indexPath;
- (BOOL)sectionIsAsync:(NSInteger)section;
- (BOOL)sectionIsLoading:(NSInteger)section;
- (NSString *)sectionForIndexPath:(NSIndexPath *)indexPath;
- (nullable NSString *)categoryForIndexPath:(NSIndexPath *)indexPath;
- (nullable DEPatchPickerItemModel *)itemForIndexPath:(NSIndexPath *)indexPath;
- (nullable DEPatchPickerItemModelIdentifier *)itemIdForIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)indexForItem:(DEPatchPickerItemModelIdentifier *)item;
- (NSArray<DEPatchPickerSectionModel *> *)sectionModels;
- (NSArray<DEPatchPickerItemModelIdentifier *> *)itemsForSection:(NSInteger)section;
- (nullable id<DEPatchPickerAsyncSectionController>)asyncControllerForSection:(NSInteger)section;
- (NSInteger)numberOfResultsForTab:(DEPatchPickerType)tab;
- (nullable DEPatchPickerItemModel *)patchPickerItemModelFromId:(DEPatchPickerItemModelIdentifier *)identifier;
- (nullable NSIndexPath *)indexPathForAsyncSection:(id<DEPatchPickerAsyncSectionController>)section
                                         itemIndex:(NSUInteger)itemIndex;

- (void)selectFirstItem;
- (void)selectLastItem;

- (NSInteger)numberOfTabs;

/// This can be checked to see if a section is still loading
@property (nonatomic, readonly, assign) BOOL isLoadingAsyncResults;
@property (nullable, nonatomic, strong) DEPatchPickerItemModelIdentifier *selectedItem;

/**
 * Returns a boolean for whether an indexPath for an item is in the "Suggested" section
 *
 * This returns NO if...
 * - the indexPath doesn't exist in the data source, out of bounds, etc.
 * - there is no "Suggested" section (i.e. no patches are being suggested at the moment)
 *
 * Otherwise, this returns YES
 */
- (BOOL)itemAtIndexPathIsFromSuggestedSection:(NSIndexPath *)indexPath;

/**
 * Returns a dictionary that contains analytics data about the recently selected suggested patch
 *
 * The data is expected to sent to an existing DEAnalytics event for inserting patches
 *
 * NOTE: This function is only called if `itemAtIndexPathIsFromSuggestedSection:` returns YES and there are suggested patches currently being displayed
 *
 * @param selectedPatchLibrary The recently selected, and inserted suggested `DEPatchLibraryMain` object
 * @param currentlySelectedPatchInstance The existing patch instance that was selected at the time the Patch Picker was opened
 *
 * @return A dictionary containing various things about the current insertion event, such as the list of suggested patch prototypes, etc.
 */
- (NSDictionary<NSString *, id> *)
  getSuggestionsAnalyticsDataForSelectedItemAtIndexPath:(NSIndexPath *)indexPath
                                      selectedInputPort:(nullable DEPortModel *)selectedInputPort
                                     selectedOutputPort:(nullable DEPortModel *)selectedOutputPort
                                       connectedPatches:
                                         (nullable DPair<DEPatchInstance *, DEPatchInstance *> *)connectedPatches
                                         connectedPorts:(nullable DPair<DEPortModel *, DEPortModel *> *)connectedPorts
                         currentlySelectedPatchInstance:(nullable DEPatchInstance *)currentlySelectedPatchInstance;

#pragma mark - Async Sections

/**
 When an async section indicates they are finished loading we will call this with the results. If results is empty the
 controller can choose if the section is hidden or not.
 */
- (void)provideResults:(nullable NSArray<id<DEPatchPickerAsyncSectionItem>> *)results
       forAsyncSection:(id<DEPatchPickerAsyncSectionController>)asyncSection;

@end

NS_ASSUME_NONNULL_END
