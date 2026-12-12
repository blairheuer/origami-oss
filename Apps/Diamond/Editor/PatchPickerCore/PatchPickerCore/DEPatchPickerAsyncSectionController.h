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

#import <PatchPickerCore/DEPatchPickerAsyncSectionItem.h>

@class DEPatchLibraryMain;
@class NSView;

/**
 Defines how the picker ranks this section
 */
typedef NS_ENUM(NSUInteger, DEPatchPickerAsyncSectionControllerRankingMode) {
  /// The default, lets the picker decide where it wants this section
  DEPatchPickerAsyncSectionControllerRankingModePickerDefined,
  /// The picker will always try to put this section as close to the bottom as it can
  DEPatchPickerAsyncSectionControllerRankingModeAlwaysLast,
};

@protocol DEPatchPickerAsyncSectionController;

/**
 Provides the async section controller a way to interface with the picker and do things like
 request loading new data.
 */
@protocol DEPatchPickerAsyncSectionPickerInterface <NSObject>

/** Analytics properties */
@property (nonatomic, readonly, strong) NSString *documentIdentifier;
@property (nullable, nonatomic, readonly, strong) NSString *previousDocumentIdentifier;
@property (nullable, nonatomic, readonly, strong) NSString *pixelcloudCode;

/// Sometimes async controllers need to resolve mains for prototypes, so the picker resolves the default main from its patch library.
- (nullable DEPatchLibraryMain *)defaultMainForPrototype:(NSString *)prototype;

/// The section can call this when it has results it needs to render as cells
- (void)reloadDataForSection:(id<DEPatchPickerAsyncSectionController>)section;

/// This can be used to insert or replace (depends on how the picker was invoked) a patch or layer based on async item selection
- (void)insertOrReplacePatchWithPrototype:(NSString *)prototype
                               forSection:(id<DEPatchPickerAsyncSectionController>)section
                                itemIndex:(NSUInteger)itemIndex;
@end

/**
 This provides a protocol for a controller object that can be passed to the initializer of the patch picker
 allowing this controller a chance to provide sections that need time to prepare data. This is similar but also different to
 DEPatchSuggestionsProvider, which provides sync suggestions and coalesces them into one "Suggested" section.
 Async sections get more control over how they render the section, and can provide things like loading states.
 */
@protocol DEPatchPickerAsyncSectionController <NSObject>

#pragma mark - Properties

/// This can just be a UUID since the section instance is reused
@property (nonatomic, readonly, strong) NSString *sectionIdentifier;
/// Every section must have a title. For now this is just static.
@property (nonatomic, readonly, strong) NSString *sectionTitle;
@property (nonatomic, readonly, assign) DEPatchPickerAsyncSectionControllerRankingMode rankingMode;
/// If YES and -numberOfRowsForSection returns 0 then this whole section will be removed. If NO, the title will still show as an empty section.
@property (nonatomic, readonly, assign) BOOL hideIfEmpty;
/// This will be set automatically when this async section is mounted into a picker instance
@property (nonatomic, weak) id<DEPatchPickerAsyncSectionPickerInterface> pickerInterface;

#pragma mark - Querying

/// This can be used to only provide results when certain conditions are met in the query.
/// E.g. you could write a results controller that only shows results if the query has the prefix "origami."
/// You can also just return NO here and make a static section.
- (BOOL)wantsToProvideResultsForQuery:(NSString *)query;

/// Called when the picker query changes AND -wantsToProvideResultsForQuery: has returned YES
- (void)fetchResultsForQuery:(NSString *)query;

/// When called, any async operations should also be cancelled by the controller
- (void)cancelQuery;

#pragma mark - Section Data

/// This won't be called until the section calls -reloadDataForSection:self on the picker interface
- (nullable NSArray<id<DEPatchPickerAsyncSectionItem>> *)sectionItems;

/// Called whenever an async item is selected in the picker
- (void)handleSelectionForItemAtIndex:(NSUInteger)index;

#pragma mark - Loading State

/// Returning nil here uses the default spinner, we always show a loading state.
- (nullable NSView *)loadingIndicatorViewForSize:(CGSize)size;

@end
