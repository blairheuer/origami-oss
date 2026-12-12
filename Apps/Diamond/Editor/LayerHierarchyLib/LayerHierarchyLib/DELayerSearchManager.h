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

#import <LayerHierarchyLib/DEFlattenedLayerHierarchyModel.h>
#import <LayerHierarchyLib/DELayerSearchViewController.h>
#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@class DEModelController;

typedef NS_ENUM(NSUInteger, SearchSection) {
  SearchSectionComponentList,
  SearchSectionLayerList,
};

typedef NS_ENUM(NSUInteger, FilterCategory) {
  NoneFilterCategory = 0,
  ComponentFilterCategory,
  GroupFilterCategory,
  ImageFilterCategory,
  ShapeFilterCategory,
  TextFilterCategory,
  VideoFilterCategory,
  MAX = VideoFilterCategory,
};

@protocol DELayerSearchObserver;

@protocol DELayerSearchManagerDelegate <NSObject>
- (void)updateSearchViewHintWithCurrentIndex:(NSInteger)currentIndex outOf:(NSInteger)totalResults;
@end

@protocol DELayerSearchManagerDataSource <NSObject>
- (nullable DEPatchContainer *)currentContainer;
- (DEModelController *)modelController;
@end

@interface DELayerSearchManager : NSObject

/**
 The user facing current selected result index. For example, the view might say "2 of 4", where 2 is visibleCurrentResultIndex.
 Since this is user facing, the first index should be 1.
 If this value is 0, it might mean we have selected a non-result layer.
 */
@property (nonatomic, readonly) NSUInteger visibleCurrentResultIndex;

@property (nonatomic, readonly) DEFlattenedLayerHierarchyModel *searchFlattenedHierarchy;
@property (nonatomic, weak) id<DELayerSearchManagerDelegate> delegate;
@property (nonatomic, weak) id<DELayerSearchManagerDataSource> dataSource;
@property (nonatomic, readonly) BOOL isSearching;
@property (nonatomic, readonly) BOOL wasSearching;
@property (nonatomic, readonly) FilterCategory currentFilterCategory;
@property (nullable, nonatomic, readwrite, copy) NSNumber *closestPrevResultID;

- (void)searchQueryChanged:(NSString *)query withFilterCategory:(FilterCategory)filter;

- (void)prevButtonClicked;
- (void)nextButtonClicked;

/** User might have selected a non-result layer, so we need to update the result hint to reflect that by showing no hint.*/
- (void)updateResultHintIndexForPatch:(NSArray<NSNumber *> *)selectedPatches;

/** User might have navigated inside the component, so re-search with new hierarchy.*/
- (void)searchWithNewContainer;

/** User might have made edits to a layer while searching, so re-search without selecing changing the current selected item*/
- (void)searchWithNewContainerWithoutFocus;

/** Keep track of the last selected layer and what section it is in. Useful when the user cancels search, we can focus the last layer. */
- (void)setLastSelectedLayer:(NSNumber *)lastSelectedLayer withObserverID:(id<DELayerSearchObserver>)observer;

/** Used when closing search, to keep the last selected item selected. */
- (void)selectLastIndex;

- (void)addObserver:(id<DELayerSearchObserver>)observer;
- (void)removeObserver:(id<DELayerSearchObserver>)observer;

@end

@protocol DELayerSearchObserver <NSObject>
- (void)processedLayerSectionResults:(NSArray<NSNumber *> *)identifiers
                            forQuery:(NSString *)query
                       withCatergory:(FilterCategory)filter;

- (void)processedComponentsResults:(NSArray<DEPatchContainer *> *)results
                          forQuery:(NSString *)query
                     withCatergory:(FilterCategory)filter;

- (void)setFocusForResult:(NSNumber *)identifier;
- (void)cancelSearch;
- (BOOL)canProcessComponentsResults;
- (BOOL)canProcessLayerSectionResults;
@end

NS_ASSUME_NONNULL_END
