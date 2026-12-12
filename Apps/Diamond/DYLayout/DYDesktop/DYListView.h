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

#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DYListView;

@protocol DYListViewDelegate <NSObject>

/// Called when an item in the list has been selected.
- (void)listView:(DYListView *)listView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths;

/// Called when an item in the list has been deselected.
- (void)listView:(DYListView *)listView didDeselectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths;

/// Called when an item is no longer displayed/visible so it can cancel any pending work on the cell.
- (void)listView:(DYListView *)listView didEndDisplayItemAtIndexPath:(NSIndexPath *)indexPath;

/// Called when an item triggers a custom action event, like an inner button or other type of control inside the cell.
- (void)listView:(DYListView *)listView customActionWithPayload:(id)payload atIndexPath:(NSIndexPath *)indexPath;

/// Called when the deselection of an item is pending approval.
- (NSSet<NSIndexPath *> *)listView:(DYListView *)listView
   shouldDeselectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths;

/// Called when the selection of an item is pending approval.
- (NSSet<NSIndexPath *> *)listView:(DYListView *)listView
     shouldSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths;

@end

@protocol DYListViewItem;

/// Use this delegate to pass a custom user action from your cell objects.
@protocol DYListViewItemDelegate <NSObject>

- (void)listViewItem:(id<DYListViewItem>)viewItem
  customActionWithPayload:(id)payload
              atIndexPath:(NSIndexPath *)indexPath;

- (void)listViewItem:(id<DYListViewItem>)viewItem selectedIndexPath:(NSIndexPath *)indexPath;

@end

/// Interface to retrieve images asynchronously for DYListViewItem
@protocol DYListImageFetcher <NSObject>

- (void)fetchImageFromItem:(id)obj completionBlockOnMainThread:(void (^)(NSImage *_Nullable))completionBlock;

- (void)cancelFetchForItem:(id)obj;

@end

/// Cells must conform to this protocol to be able to be configured by the list.
@protocol DYListViewItem <NSObject>

- (void)setItem:(id)obj indexPath:(NSIndexPath *)indexPath imageFetcher:(nullable id<DYListImageFetcher>)fetcher;

@optional
@property (nonatomic, weak) id<DYListViewItemDelegate> listItemDelegate;

@end

/// Headers must conform to this protocol to be able to be configured by the list.
@protocol DYListViewHeader <NSObject>

- (void)setItem:(id)obj indexPath:(NSIndexPath *)indexPath;

@end

typedef struct {
  Class<DYListViewItem> cell;
  CGFloat height;
} DYListCellConfig;

typedef struct {
  Class<DYListViewHeader> header;
  CGFloat height;
} DYListHeaderConfig;

/// Control that wraps an easy to configure list of elements that may have a header.
/// Internally it wraps a collection view with its proper layout flow and a scroll view that contains it.
/// One of its main constraints is that both cells and headers must have a fixed size for all elements.
/// If you require more control over that configuration you should use the vanilla NSCollectionView/DYCollectionView
///
/// Usage:
/// The initializer needs to be configured with a DYListCellConfig which contains the height of the cell and the class of the CollectionItem for the cell itself.
/// Optionally you can also set a header with DYListHeaderConfig wich also needs the height and the class of the NSView for the header.
/// Each need to conform with DYListViewItem or DYListHeaderConfig protocol, so they can be configured.
/// Following the principle of: "convention over configuration"
/// Implementing the main method on the protocol -[DYListViewItem setItem:indexPath:imageFetcher:] is the way to configure the cell or the header with the model.
/// The data source for this object needs to be a Diffable data source, it's already initialized with the cell and header providers and users of this object
/// only need to pass and apply snapshots to this to populate and handle the data.
@interface DYListView : DYView
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithCell:(DYListCellConfig)cell
                      header:(DYListHeaderConfig)headerCell
                imageFetcher:(nullable id<DYListImageFetcher>)imgFetcher NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

@property (nonatomic, readonly) NSCollectionViewDiffableDataSource *dataSource;
@property (nonatomic, weak) id<DYListViewDelegate> delegate;

#pragma mark - Properties

@property (nonatomic, assign) BOOL stickyHeaders;
@property (nonatomic, assign) BOOL selectable;
@property (nonatomic, assign) BOOL allowsMultipleSelection;
@property (nonatomic, assign) BOOL shouldAcceptFirstResponder;

@property (nonatomic, copy) NSSet<NSIndexPath *> *selectionIndexPaths;

@end

NS_ASSUME_NONNULL_END
