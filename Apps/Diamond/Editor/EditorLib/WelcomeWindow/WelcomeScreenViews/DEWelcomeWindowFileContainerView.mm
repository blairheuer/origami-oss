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

#import "DEWelcomeWindowFileContainerView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEWelcomeWindowFileHeaderView.h"
#import "DEWelcomeWindowFileItemView.h"
#import "DEWelcomeWindowGettingStartedViewItem.h"
#import "DEWelcomeWindowHeaderView.h"
#import "DEWelcomeWindowSidebarItem.h"
#import "DEWelcomeWindowSidebarSectionItem.h"

static NSString *const DEWelcomeWindowFileCellIdentifier = @"DEWelcomeWindowFileCellIdentifier";
static NSString *const DEWelcomeWindowFileGroupHeaderIdentifier = @"DEWelcomeWindowFileGroupHeaderIdentifier";
static NSString *const DEWelcomeWindowGettingStartedCellIdentifier = @"DEWelcomeWindowGettingStartedCellIdentifier";

@interface DEWelcomeWindowFileContainerView () <NSCollectionViewDataSource, NSCollectionViewDelegate>
@end

@implementation DEWelcomeWindowFileContainerView {
  NSCollectionView *_collectionView;
  NSCollectionViewFlowLayout *_collectionViewLayout;
}

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;
  self.backgroundColor = NSColor.clearColor;

  _collectionViewLayout = [NSCollectionViewFlowLayout new];
  _collectionViewLayout.minimumLineSpacing = 4;
  _collectionViewLayout.sectionInset = (NSEdgeInsets) {0, 0, 12, 0};

  _collectionView = [NSCollectionView new];
  _collectionView.collectionViewLayout = _collectionViewLayout;
  _collectionView.focusRingType = NSFocusRingTypeNone;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.allowsEmptySelection = YES;
  _collectionView.selectable = YES;
  _collectionView.dataSource = self;
  _collectionView.delegate = self;
  _collectionView.backgroundColors = @[ [NSColor clearColor] ];
  [_collectionView registerClass:DEWelcomeWindowFileItemView.class
           forItemWithIdentifier:DEWelcomeWindowFileCellIdentifier];

  [_collectionView registerClass:DEWelcomeWindowGettingStartedViewItem.class
           forItemWithIdentifier:DEWelcomeWindowGettingStartedCellIdentifier];

  [_collectionView registerClass:DEWelcomeWindowFileHeaderView.class
      forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                  withIdentifier:DEWelcomeWindowFileGroupHeaderIdentifier];

  const auto scrollView = [NSScrollView new];
  scrollView.hasVerticalScroller = YES;
  scrollView.hasHorizontalScroller = NO;
  scrollView.documentView = _collectionView;
  scrollView.backgroundColor = [NSColor clearColor];

  const auto scrollNode = [DYNode newWithView:(id<DYViewProtocol>)scrollView];
  scrollNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  [self.root addChild:scrollNode];

  return self;
}

- (void)layout
{
  [super layout];
  _collectionViewLayout.headerReferenceSize = (NSSize) {CGRectGetWidth(_collectionView.bounds), 20};
}

- (void)selectGettingStartedSectionItem:(NSUInteger)tabIndex
{
  NSSet<NSIndexPath *> *indexPaths =
    [NSSet setWithObject:[NSIndexPath indexPathForItem:tabIndex inSection:DEWelcomeWindowSectionGettingStarted]];
  [_collectionView selectItemsAtIndexPaths:indexPaths scrollPosition:NSCollectionViewScrollPositionNone];
  [self collectionView:_collectionView didSelectItemsAtIndexPaths:indexPaths];
}

#pragma mark - Props

- (void)setItems:(NSArray<DEWelcomeWindowSidebarSectionItem *> *)items
{
  _items = items;
  [_collectionView reloadData];
}

- (void)updateGettingStartedSection:(DEWelcomeWindowSidebarSectionItem *)newGettingStarted
                           oldIndex:(NSInteger)oldIndex
                           newIndex:(NSInteger)newIndex
{
  DEWelcomeWindowSidebarSectionItem *gettingStarted = [_items
    de_firstObjectPassingTest:^BOOL(DEWelcomeWindowSidebarSectionItem *_Nonnull object, NSUInteger idx, BOOL *stop) {
      return (object.section == DEWelcomeWindowSectionGettingStarted);
    }];

  NSInteger sectionIndex = [_items indexOfObject:gettingStarted];
  NSMutableArray<DEWelcomeWindowSidebarSectionItem *> *items = [_items mutableCopy];
  [items removeObject:gettingStarted];
  [items insertObject:newGettingStarted atIndex:sectionIndex];
  _items = [items copy];

  if (newIndex == DEWelcomeWindowGettingStartedItemComponentStore) {
    [[DEFalcoAnalytics sharedAnalytics] logOpenedComponentStore];
  }

  auto indexPaths = @[
    [NSIndexPath indexPathForItem:oldIndex inSection:sectionIndex],
    [NSIndexPath indexPathForItem:newIndex inSection:sectionIndex]
  ];

  [_collectionView reloadItemsAtIndexPaths:[NSSet setWithArray:indexPaths]];
}

#pragma mark - NSCollectionViewDataSource

- (NSInteger)collectionView:(NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
  return _items[section].items.count;
}

- (NSInteger)numberOfSectionsInCollectionView:(NSCollectionView *)collectionView
{
  return _items.count;
}

- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView
     itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
  __block NSCollectionViewItem *retCell = nil;
  DEWelcomeWindowSidebarItem *item = _items[indexPath.section].items[indexPath.item];

  [item
    matchTemplate:^(
      NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSString *_Nonnull key) {
      const auto cell =
        (DEWelcomeWindowFileItemView *)[collectionView makeItemWithIdentifier:DEWelcomeWindowFileCellIdentifier
                                                                 forIndexPath:indexPath];
      cell.item = item;
      retCell = cell;
    }
    file:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSURL *_Nonnull url) {
      const auto cell =
        (DEWelcomeWindowFileItemView *)[collectionView makeItemWithIdentifier:DEWelcomeWindowFileCellIdentifier
                                                                 forIndexPath:indexPath];
      cell.item = item;
      retCell = cell;
    }
    tab:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSInteger index, BOOL current) {
      const auto cell = (DEWelcomeWindowGettingStartedViewItem *)[collectionView
        makeItemWithIdentifier:DEWelcomeWindowGettingStartedCellIdentifier
                  forIndexPath:indexPath];
      cell.item = item;
      retCell = cell;
    }];

  return retCell;
}

- (NSView *)collectionView:(NSCollectionView *)collectionView
  viewForSupplementaryElementOfKind:(NSCollectionViewSupplementaryElementKind)kind
                        atIndexPath:(NSIndexPath *)indexPath
{
  const auto header = (DEWelcomeWindowFileHeaderView *)[collectionView
    makeSupplementaryViewOfKind:kind
                 withIdentifier:DEWelcomeWindowFileGroupHeaderIdentifier
                   forIndexPath:indexPath];
  header.title = _items[indexPath.section].title;
  header.section = _items[indexPath.section].section;
  return header;
}

#pragma mark - NSCollectionViewDelegate

- (void)collectionView:(NSCollectionView *)collectionView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  const auto indexPath = indexPaths.anyObject;
  [self.delegate welcomeWindowFileContainerView:self
                               didSelectSection:_items[indexPath.section]
                                           item:_items[indexPath.section].items[indexPath.item]];
}

- (NSSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  DEWelcomeWindowSidebarItem *item = _items[indexPath.section].items[indexPath.item];
  __block CGFloat preferredHeight = 44.;
  [item
    matchTemplate:^(
      NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSString *_Nonnull key) {
      preferredHeight = 44.;
    }
    file:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSURL *_Nonnull url) {
      preferredHeight = 44.;
    }
    tab:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSInteger index, BOOL current) {
      preferredHeight = 28.;
    }];

  return {CGRectGetWidth(_collectionView.bounds), preferredHeight};
}

@end
