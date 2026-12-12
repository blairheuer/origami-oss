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

#import "DYListView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

#import "DYCollectionView.h"

NS_ASSUME_NONNULL_BEGIN

@interface DYListView () <NSCollectionViewDelegate, DYListViewItemDelegate>
@end

@implementation DYListView {
  NSCollectionViewDiffableDataSource *_dataSource;
  DYCollectionView *_collectionView;
  NSCollectionViewFlowLayout *_flowLayout;
  NSScrollView *_scrollView;

  CGFloat _headerHeight;
  CGFloat _cellHeight;

  // Properties:
  BOOL _stickyHeaders;
  BOOL _selectable;
  BOOL _allowsMultipleSelection;
}

- (instancetype)initWithCell:(DYListCellConfig)cell
                      header:(DYListHeaderConfig)headerCell
                imageFetcher:(nullable id<DYListImageFetcher>)imgFetcher
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  _cellHeight = cell.height;

  // Set the default properties:
  _stickyHeaders = YES;
  _selectable = YES;
  _allowsMultipleSelection = NO;

  _flowLayout = [NSCollectionViewFlowLayout new];
  _flowLayout.scrollDirection = NSCollectionViewScrollDirectionVertical;
  _flowLayout.minimumInteritemSpacing = 0.0;
  _flowLayout.minimumLineSpacing = 0.0;
  _flowLayout.sectionHeadersPinToVisibleBounds = _stickyHeaders;

  _collectionView = [DYCollectionView new];
  _collectionView.delegate = self;
  _collectionView.backgroundColors = @[ [NSColor clearColor] ];
  _collectionView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  _collectionView.collectionViewLayout = _flowLayout;
  _collectionView.selectable = YES;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.shouldAcceptFirstResponder = NO;

  Class<DYListViewItem> __strong cellClass = DECastNonnullOrReportMustFix(cell.cell);
  NSString *cellIdentifier = NSStringFromClass(cellClass);
  [_collectionView registerClass:cellClass forItemWithIdentifier:cellIdentifier];

  _scrollView = [[NSScrollView alloc] initWithFrame:NSZeroRect];
  _scrollView.documentView = _collectionView;
  _scrollView.drawsBackground = NO;
  _scrollView.backgroundColor = [NSColor clearColor];
  [self addSubview:(id<DYViewProtocol>)_scrollView];

  _dataSource = [[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView:_collectionView
              itemProvider:^NSCollectionViewItem *_Nullable(
                NSCollectionView *_Nonnull collectionView, NSIndexPath *_Nonnull indexPath, id _Nonnull obj) {
                id<DYListViewItem> rowItem = DESafeCastToProtocol(
                  [collectionView makeItemWithIdentifier:cellIdentifier forIndexPath:indexPath], DYListViewItem);
                if ([rowItem respondsToSelector:@selector(setListItemDelegate:)]) {
                  [rowItem setListItemDelegate:self];
                }
                [rowItem setItem:obj indexPath:indexPath imageFetcher:imgFetcher];
                return DESafeCastToClass(rowItem, NSCollectionViewItem);
              }];

  if (headerCell.header) {
    NSString *headerIdentifier = NSStringFromClass(headerCell.header);
    _headerHeight = headerCell.height;
    [_collectionView registerClass:headerCell.header
        forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                    withIdentifier:headerIdentifier];

    _dataSource.supplementaryViewProvider = [self _headerConfiguratorWithIdentifier:headerIdentifier
                                                                         dataSource:_dataSource];
  }

  self.backgroundColor = [NSColor controlBackgroundColor];
  return self;
}

- (NSCollectionViewDiffableDataSourceSupplementaryViewProvider)
  _headerConfiguratorWithIdentifier:(NSString *)headerIdentifier
                         dataSource:(NSCollectionViewDiffableDataSource *)dataSource
{
  auto __weak weakDataSource = _dataSource;
  return ^NSView *_Nullable(
    NSCollectionView *_Nonnull collectionView, NSString *_Nonnull identifier, NSIndexPath *_Nonnull indexPath)
  {
    id itemId = [weakDataSource itemIdentifierForIndexPath:indexPath];
    if (itemId == nil) {
      return nil;
    }
    id sectionObject = [weakDataSource.snapshot sectionIdentifierForSectionContainingItemIdentifier:itemId];
    NSView *headerView = [collectionView makeSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                                                      withIdentifier:headerIdentifier
                                                        forIndexPath:indexPath];
    id<DYListViewHeader> headerItem = DESafeCastToProtocol(headerView, DYListViewHeader);
    if (headerItem && sectionObject) {
      [headerItem setItem:sectionObject indexPath:indexPath];
    }

    return headerView;
  };
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  [_scrollView setFrameSize:frame.size];
}

- (void)moveUp:(nullable id)sender
{
  if (_collectionView.selectionIndexPaths == nil || [_collectionView.selectionIndexPaths count] == 0) {
    auto indexPaths = [NSSet setWithObject:[NSIndexPath indexPathForItem:0 inSection:0]];
    _collectionView.selectionIndexPaths = indexPaths;
    [_delegate listView:self didSelectItemsAtIndexPaths:indexPaths];
  } else {
    [_collectionView moveUp:sender];
  }
}

- (void)moveDown:(nullable id)sender
{
  if (_collectionView.selectionIndexPaths == nil || [_collectionView.selectionIndexPaths count] == 0) {
    auto indexPaths = [NSSet setWithObject:[NSIndexPath indexPathForItem:0 inSection:0]];
    _collectionView.selectionIndexPaths = indexPaths;
    [_delegate listView:self didSelectItemsAtIndexPaths:indexPaths];
  } else {
    [_collectionView moveDown:sender];
  }
}

- (void)keyDown:(NSEvent *)event
{
  [[self nextResponder] keyDown:event];
}

#pragma mark - Properties

- (void)setStickyHeaders:(BOOL)stickyHeaders
{
  _stickyHeaders = stickyHeaders;
  _flowLayout.sectionHeadersPinToVisibleBounds = stickyHeaders;
}

- (void)setSelectable:(BOOL)selectable
{
  _selectable = selectable;
  _collectionView.selectable = selectable;
}

- (void)setAllowsMultipleSelection:(BOOL)allowsMultipleSelection
{
  _allowsMultipleSelection = allowsMultipleSelection;
  _collectionView.allowsMultipleSelection = allowsMultipleSelection;
}

- (void)setShouldAcceptFirstResponder:(BOOL)shouldAcceptFirstResponder
{
  _shouldAcceptFirstResponder = shouldAcceptFirstResponder;
  _collectionView.shouldAcceptFirstResponder = shouldAcceptFirstResponder;
}

- (NSSet<NSIndexPath *> *)selectionIndexPaths
{
  return _collectionView.selectionIndexPaths;
}

- (void)setSelectionIndexPaths:(NSSet<NSIndexPath *> *)selectionIndexPaths
{
  _collectionView.selectionIndexPaths = selectionIndexPaths;
}

#pragma mark - Collection View Delegate

- (void)collectionView:(NSCollectionView *)collectionView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  [_delegate listView:self didSelectItemsAtIndexPaths:indexPaths];
}

- (void)collectionView:(NSCollectionView *)collectionView
  didDeselectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  [_delegate listView:self didDeselectItemsAtIndexPaths:indexPaths];
}

- (NSSet<NSIndexPath *> *)collectionView:(NSCollectionView *)collectionView
         shouldDeselectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  return [_delegate listView:self shouldDeselectItemsAtIndexPaths:indexPaths];
}

- (NSSet<NSIndexPath *> *)collectionView:(NSCollectionView *)collectionView
           shouldSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  return [_delegate listView:self shouldSelectItemsAtIndexPaths:indexPaths];
}

- (void)collectionView:(NSCollectionView *)collectionView
             didEndDisplayingItem:(NSCollectionViewItem *)item
  forRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
  [_delegate listView:self didEndDisplayItemAtIndexPath:indexPath];
}

- (NSSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  return {collectionView.bounds.size.width, _cellHeight};
}

- (NSSize)collectionView:(NSCollectionView *)collectionView
                           layout:(NSCollectionViewLayout *)collectionViewLayout
  referenceSizeForHeaderInSection:(NSInteger)section
{
  id itemId = [self.dataSource itemIdentifierForIndexPath:[NSIndexPath indexPathForItem:0 inSection:section]];
  if (itemId == nil) {
    return NSZeroSize;
  }

  id sectionObject = [self.dataSource.snapshot sectionIdentifierForSectionContainingItemIdentifier:itemId];

  // Search for the cannonical emptyness for the data on the section and in case there's nothing just return 0.
  if ([sectionObject respondsToSelector:@selector(isEmpty)]) {
    if ([sectionObject isEmpty]) {
      return CGSizeZero;
    }
  }

  if ([sectionObject respondsToSelector:@selector(count)]) {
    if ([sectionObject count] == 0) {
      return CGSizeZero;
    }
  }

  if ([sectionObject respondsToSelector:@selector(length)]) {
    if ([sectionObject length] == 0) {
      return CGSizeZero;
    }
  }

  return CGSizeMake(collectionView.bounds.size.width, _headerHeight);
}

#pragma mark - DYListViewItemDelegate

- (void)listViewItem:(id<DYListViewItem>)viewItem
  customActionWithPayload:(id)payload
              atIndexPath:(NSIndexPath *)indexPath
{
  [self.delegate listView:self customActionWithPayload:payload atIndexPath:indexPath];
}

- (void)listViewItem:(id<DYListViewItem>)viewItem selectedIndexPath:(NSIndexPath *)indexPath
{
  auto selection = [NSSet setWithObject:indexPath];
  _collectionView.selectionIndexPaths = selection;
  [self.delegate listView:self didSelectItemsAtIndexPaths:selection];
}

@end

NS_ASSUME_NONNULL_END
