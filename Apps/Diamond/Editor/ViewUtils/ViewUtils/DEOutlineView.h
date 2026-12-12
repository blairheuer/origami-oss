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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const kIgnoreDelegateCallbacksForSelectionChange;

@class DEOutlineView;

@protocol DEOutlineViewMenuDataSource

- (NSMenu *)menuForEvent:(NSEvent *)event;

@end

@protocol DEOutlineViewDelegate <NSOutlineViewDelegate>

@optional
- (BOOL)outlineView:(DEOutlineView *)outlineView keyDown:(NSEvent *)event;
- (void)outlineView:(DEOutlineView *)outlineView didSelectRowAtIndex:(NSInteger)index;

@end

typedef id _Nullable (^DEOutlineViewParentForItemBlock)(id item);

/**
 This is a simple NSOutlineView subclass that selectively disables animations for expanding and collapsing rows.
 It also adds some simple visual fixes for things like drag and drop.
 */
@interface DEOutlineView : NSOutlineView

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) BOOL alwaysExpandSelection;

/**
 Selects a row immediately for an unmodified primary mouse-down.
 Pressing within a multi-row selection retains AppKit's native behavior so the selected rows remain draggable together.
 */
@property (nonatomic, assign) BOOL selectsRowsOnMouseDown;

/**
 NSOutlineView has a pretty poor implementation of drawing the drag + drop line for showing where something can be dropped. It never updates dynamically to show what level the item is being dropped in.
 To fix this, we simply reset and ask the outline view to recompute the potential drop point so the line gets updated dynamically.
 */
- (void)clearCachedDragAndDropFeedbackViews;

//! @abstract Hides selection highlights without changing the selection while a drag is active.
- (void)suppressSelectionHighlightForDrag;

/**
 @abstract Expands the given item, as well as all parents recursively (if needed or wanted).
 @param item The item to expand.
 @param expandingParentsRecursively Whether or not to expand parents recursively as well.
 @param parentBlock An optional block to return a parent of the item being expanded. If nil is passed, -parentForItem: is used.
 @discussion NSOutlineView's -expandItem: won't work if parents aren't expanded, this method automates that.
 */
- (void)expandItem:(id)item
  expandingParentsRecursively:(BOOL)expandingParentsRecursively
                  parentBlock:(nullable DEOutlineViewParentForItemBlock)parentBlock;

/**
 @abstract Forces all selected rows to redraw (i.e. if a selection state changed, or focus changed).
 */
- (void)redrawSelectedRowIndexes;

//! @abstract Performs the supplied block wrapped in a transaction that ignores selection changes.
- (void)ignoringCallbacksForSelectionChange:(nonnull dispatch_block_t)block;

@property (nonatomic, weak) id<DEOutlineViewMenuDataSource> menuDataSource;
@property (atomic, weak) id<DEOutlineViewDelegate> delegate;

//! @abstract Set this to be notified of layout changes.
@property (nonatomic, copy) dispatch_block_t layoutChangedBlock;

@property (nullable, nonatomic, copy) dispatch_block_t draggingExitedBlock;

@end

@protocol DEOutlineViewDraggableRowView <NSObject>

/**
 @return Whether view supports drag and drop.
 */
- (BOOL)prepareForDrawingForDragAndDrop;

/**
 @return Whether view supports drag and drop.
 */
- (BOOL)endDrawingForDragAndDrop;

@end

NS_ASSUME_NONNULL_END
