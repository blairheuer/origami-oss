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
#import <DYDesktop/DYViewController.h>
#import <Utils/DDefines.h>
#import <Utils/DPair.h>
#import <ViewUtils/DEComponentDetailAction.h>
#import <ViewUtils/DEComponentDetailSection.h>

@protocol DEComponentDetailViewControllerDelegate;
@protocol DEComponentDetailDataSourceDragDropDelegate;

@protocol DEComponentDetailViewAndDragDelegate <DEComponentDetailViewControllerDelegate,
                                                DEComponentDetailDataSourceDragDropDelegate>
@end

typedef DPair<DEComponentDetailSection *, NSNumber *> DEComponentDetailSectionIndexPair;
typedef NSArray<DEComponentDetailSectionIndexPair *> DEComponentDetailSectionIndexPairCollection;

NS_ASSUME_NONNULL_BEGIN

/**
 Provides an easy way to show a left hand column with selectable items/sections and provides
 an API for setting the detail view controller based on a component item being selected.
 This controller mimics behavior seen in apps like Mail but with a fixed left hand column
 */
D_FINAL_CLASS
@interface DEComponentDetailViewController : DYViewController
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DEComponentDetailViewControllerDelegate>)delegate NS_DESIGNATED_INITIALIZER;

#pragma mark - Delegation

/**
 Implement this to support drag/drop - either in a certain section, or between sections.
 If this is nil (the default) then drag/drop is disabled
 */

@property (nonatomic, weak) id<DEComponentDetailViewAndDragDelegate> delegate;

#pragma mark - Detail

/**
 Set this to display a view controller on the right hand side of the component list.
 The view controllers view will be automatically sized and added as a child view controller
 */
@property (nonatomic, strong) __kindof DYViewController *detailViewController;

/**
 Setting this to YES will prevent any view from becoming the first responder when the detailViewController
 is set. In some situations it feels like a slightly better experience to do this in a component setting.
 Defaults to NO, must be changed before calling -setDetailViewController:
 */
@property (nonatomic, assign) BOOL preventDetailViewControllerHavingInitialFirstResponder;

#pragma mark - Data

/**
 Set the sections displayed in the component list. Updating this will cause the component list to reload.
 */
@property (nonatomic, copy) NSArray<DEComponentDetailSection *> *sections;

/**
 This can be called to force just a set of sections to reload. The sections will be diffed by identifier and
 only changed items will need to reload. If an identifier at a given index changes then the row will be deleted
 and the new item will be inserted.

 @param sections The sections that need to be reloaded - these will be replaced in the .sections array
 */
- (void)reloadSections:(NSArray<DEComponentDetailSection *> *)sections;

- (void)selectRepresentedObject:(id)representedObject;
- (void)selectRepresentedObjects:(NSArray<id> *)representedObjects;
- (void)selectCategoryWithTitle:(NSString *)title section:(DEComponentDetailSection *)section;

// State management when this and its parent needs to be copied
- (NSArray<NSNumber *> *)expandedRows;
- (NSInteger)currentSelection;
- (NSArray<id> *)selectedRepresentedObjects;
- (DEComponentDetailSection *)selectedSection;
- (void)initStateWithExpandedRows:(NSArray<NSNumber *> *)rows selection:(NSInteger)selection;

@end

#pragma mark - Delegate

@protocol DEComponentDetailViewControllerDelegate

/**
 This is called whenever an action on a row/section is clicked. The action has enough information about the section/item to determine
 what to do in response to the action being invoked.

 @param controller The instance of the component view controller
 @param action The action instance that was invoked
 */
- (void)componentDetailViewController:(DEComponentDetailViewController *)controller
                      didInvokeAction:(DEComponentDetailAction *)action;

@end

#pragma mark - DEComponentDetailDataSourceDragDropDelegate

@protocol DEComponentDetailDataSourceDragDropDelegate <NSObject>

- (BOOL)canItemsBeSelected:(NSArray *)items;
- (BOOL)canDragItemInSection:(DEComponentDetailSection *)section;

/**
 This may be called multiple times during the drag/drop gesture. All items in sections have to return YES for any to be successfully dragged.
 */
- (BOOL)canMoveItemsInSections:(NSArray<DEComponentDetailSection *> *)sources
                     toSection:(DEComponentDetailSection *)destination;

/**
 * If we attempt dragging the default section, it should be a no-op. It is not re-orderable.
 */
- (BOOL)isDefaultSection:(DEComponentDetailSection *)section;
- (BOOL)defaultSectionExists;

/**
 Called after the drop so that the data source can update the model accordingly. Usually this will mutate the underlying model,
 then allow the component view controller to refresh sections by rebuilding them and calling -reloadSections

 @param sources The source section/relative index pairs of items to move
 @param destination The section where this item is being dropped
 @param toIndex The index to insert this item in the new section
 @return The success of the drop
 */
- (BOOL)moveItemsInSectionsAndIndexes:(DEComponentDetailSectionIndexPairCollection *)sources
                            toSection:(DEComponentDetailSection *)destination
                                index:(NSUInteger)toIndex
                       updatedSection:(void (^NS_NOESCAPE)(DEComponentDetailSection *))updatedSection;

/*
@param index The index of the item selected (relative to the section)
@param section The section that contains the selected item index
*/
- (void)didSelectItemAtIndex:(NSUInteger)index inSection:(DEComponentDetailSection *)section;

@end

NS_ASSUME_NONNULL_END
