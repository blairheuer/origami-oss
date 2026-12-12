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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>
#import <Utils/DPair.h>
#import <ViewUtils/DEDetailsRowEnumDefines.h>

@class DEComponentDetailSection;
@class DEOutlineView;

@protocol DEComponentDetailDataSourceDragDropDelegate;

NS_ASSUME_NONNULL_BEGIN

/**
 We are rendering with an outline view but with an essentially flat stucture of sections.
 The goal of this model is to help convert sections into a single array of items for the outline view
 */
@interface DEComponentDetailsSectionSource : NSObject <NSOutlineViewDataSource>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSections:(NSArray<DEComponentDetailSection *> *)sections
                     outlineView:(DEOutlineView *)outlineView
                        delegate:(id<DEComponentDetailDataSourceDragDropDelegate>)delegate NS_DESIGNATED_INITIALIZER;

/**
 Returns the index of the first item that should be selected when this data source is applied, or NSNotFound
 if nothing should be selected by default
 */
@property (nonatomic, readonly, assign) NSUInteger initialSelectedItemIndex;

@property (nonatomic, weak) id<DEComponentDetailDataSourceDragDropDelegate> dragDropDelegate;
@property (nonatomic, weak) DEOutlineView *outlineView;

- (NSArray<id> *)representedObjectsAtIndexes:(NSIndexSet *)indexes;

/**
 The local index of the initial selected item
 */
@property (nonatomic, readonly, assign) NSUInteger initialSelectedItemIndexInSection;

/**
 The actual section containing the item to initially select
 */
@property (nonatomic, readonly, strong) DEComponentDetailSection *initialSelectedSection;

/// The currently selected section. If an Item is selected, it returns the section to which that item belongs.
@property (nonatomic, readonly, strong) DEComponentDetailSection *selectedSection;

- (id)representedObjectForIndex:(NSUInteger)index;
- (NSInteger)indexForRepresentedObject:(id)representedObject;
- (NSInteger)indexForDetailSectionWithTitle:(NSString *)title section:(DEComponentDetailSection *)section;

- (void)updateSelectionWithNewIndex:(NSUInteger)index;

- (BOOL)areIndexesSelectable:(NSIndexSet *)indexes;

/**
 This can be used to find out information about an item reference that was returned from -itemReferenceAtIndex
 The matched item will either be the section itself (for the header) or an item in the section.
 In the case of an item, we also return the section and the *local* index of the item in the section
 (e.g. The flattened index may be 5 but the index of the item in the section may be 1)

 @param itemReference The item in question
 @param section called if this index matches a section itself. Will have a type of either DEDetailsRowTypeFlatSection or DEDetailsRowTypeExpandableSection.
 @param item called if this index matches an item inside of a section
 @param spacer called if this item is a spacer between sections
 */
- (void)matchItem:(id)itemReference
          section:(void (^)(DEComponentDetailSection *section, DEDetailsRowType))section
             item:(void (^)(id representedObject, DEComponentDetailSection *section, NSUInteger sectionIndex))item
           spacer:(void (^)(void))spacer;

- (void)replaceSectionsWithSameSectionIdentifiers:(NSArray<DEComponentDetailSection *> *)sections;

// For maintaining state on popover detach
- (NSArray<NSNumber *> *)expandedRows;

@end

NS_ASSUME_NONNULL_END
