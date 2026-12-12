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

#import "DETableStylePickerController.h"

#import <DEReportObjC/DEReportObjC.h>

#import "DEInspectorColorPalette.h"
#import "DETableStylePickerControllerView.h"
#import "DETableStylePickerItem.h"
#import "DETableStylePickerSection.h"
#import "DETableStylePickerSectionHeaderView.h"
#import "DETableStylePickerTitleSubtitleRowItem.h"

const CGFloat DETableStylePickerStandardPadding = 16.0;

using namespace diamond::inspector;

static NSString *const kTableStylePickerSectionHeaderIdentifier = @"kTableStylePickerSectionHeaderIdentifier";

@interface DETableStylePickerController () <NSCollectionViewDelegate, NSCollectionViewDataSource, NSTextFieldDelegate> {
  DETableStylePickerControllerView *_view;
  NSCollectionView *_collectionView;
  NSCollectionViewFlowLayout *_flowLayout;
  NSMutableSet<NSString *> *_registeredItemClasses;

  NSArray<DETableStylePickerSection *> *_content;

  NSTrackingArea *_trackingArea;
  NSIndexPath *_hoveredItemIndex;
}

@end

@implementation DETableStylePickerController

#define PREFERRED_WIDTH 290.0
#define MAX_HEIGHT 1000.0

- (void)loadView
{
  _view = [[DETableStylePickerControllerView alloc] initWithFrame:CGRectZero];
  self.view = _view;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  _registeredItemClasses = [NSMutableSet set];

  _flowLayout = [NSCollectionViewFlowLayout new];
  _flowLayout.scrollDirection = NSCollectionViewScrollDirectionVertical;
  _flowLayout.minimumInteritemSpacing = 0.0;
  _flowLayout.minimumLineSpacing = 0.0;
  _flowLayout.sectionHeadersPinToVisibleBounds = YES;

  _collectionView = [NSCollectionView new];
  _collectionView.delegate = self;
  _collectionView.dataSource = self;
  _collectionView.backgroundView = [[NSView alloc] initWithFrame:CGRectZero];
  _collectionView.backgroundColors = @[ palette::background() ];
  _collectionView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  _collectionView.collectionViewLayout = _flowLayout;
  _collectionView.selectable = YES;
  _collectionView.allowsMultipleSelection = NO;
  [_collectionView registerClass:[DETableStylePickerSectionHeaderView class]
      forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                  withIdentifier:kTableStylePickerSectionHeaderIdentifier];

  _view.scrollView.documentView = _collectionView;
  _view.filterField.delegate = self;

  NSClickGestureRecognizer *clickRecognizer =
    [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_clickRecognized:)];
  clickRecognizer.delaysPrimaryMouseButtonEvents = NO;
  [_collectionView addGestureRecognizer:clickRecognizer];

  NSTrackingAreaOptions options = NSTrackingInVisibleRect | NSTrackingActiveAlways | NSTrackingMouseMoved;
  _trackingArea = [[NSTrackingArea alloc] initWithRect:CGRectZero options:options owner:self userInfo:nil];
  [self.view addTrackingArea:_trackingArea];
}

- (void)resizeToPreferredSize
{
  NSRect frame = self.view.frame;
  frame.size.width = PREFERRED_WIDTH;
  self.view.frame = frame;
  [self.view layoutSubtreeIfNeeded];

  // Make sure the collectionView content is loaded by accessing the visible items
  [_collectionView visibleItems];

  NSSize contentSize = _flowLayout.collectionViewContentSize;
  CGFloat height = MIN(MAX_HEIGHT, MAX(PREFERRED_WIDTH, contentSize.height));

  [_view growScrollViewToHeight:height];
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  // Weird bug with High Sierra not setting the frame size of the collection view properly, so not able to scroll properly on launch
  NSSize contentSize = _flowLayout.collectionViewContentSize;
  if (contentSize.height != _collectionView.frame.size.height) {
    [_collectionView setFrameSize:contentSize];
  }
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  [self _setCollectionViewSelectionFromModel];
}

- (void)_ensureContentLoaded
{
  if (!_content) {
    _content = [self.delegate contentForFilter:_view.filterField.stringValue inPickerController:self] ?: @[];
  }
}

#pragma mark - Public API

- (void)reloadData
{
  _content = nil;
  [_collectionView reloadData];
}

#pragma mark - NSCollectionViewDataSource

- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView
     itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
  DETableStylePickerSection *pickerSection = [_content objectAtIndex:indexPath.section];
  DETableStylePickerItem *pickerItem = [pickerSection.items objectAtIndex:indexPath.item];

  NSString *className = NSStringFromClass(pickerItem.collectionItemClass);
  if (![_registeredItemClasses containsObject:className]) {
    [collectionView registerClass:pickerItem.collectionItemClass forItemWithIdentifier:className];
    [_registeredItemClasses addObject:className];
  }

  NSCollectionViewItem *rowItem = [collectionView makeItemWithIdentifier:className forIndexPath:indexPath];

  if (pickerItem && pickerItem.itemConfigurationBlock) {
    pickerItem.itemConfigurationBlock(rowItem);
  } else {
    DEReportMustFix(@"invalid view configuration block");
  }
  if ([indexPath isEqual:_hoveredItemIndex]) {
    if ([rowItem respondsToSelector:@selector(setHovered:)]) {
      [(id)rowItem setHovered:YES];
    }
  }

  return rowItem;
}

- (NSView *)collectionView:(NSCollectionView *)collectionView
  viewForSupplementaryElementOfKind:(NSCollectionViewSupplementaryElementKind)kind
                        atIndexPath:(NSIndexPath *)indexPath
{
  DETableStylePickerSectionHeaderView *sectionHeaderView =
    [collectionView makeSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                                 withIdentifier:kTableStylePickerSectionHeaderIdentifier
                                   forIndexPath:indexPath];

  DETableStylePickerSection *pickerSection = [_content objectAtIndex:indexPath.section];
  sectionHeaderView.title = pickerSection.title;

  return sectionHeaderView;
}

- (NSInteger)numberOfSectionsInCollectionView:(NSCollectionView *)collectionView
{
  [self _ensureContentLoaded];
  return _content.count;
}

- (NSInteger)collectionView:(NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section
{
  [self _ensureContentLoaded];
  if (_content.count > section) {
    DETableStylePickerSection *pickerSection = [_content objectAtIndex:section];
    return pickerSection.items.count;
  } else {
    return 0;
  }
}

#pragma mark - Filtering

- (void)controlTextDidChange:(NSNotification *)notification
{
  NSString *text = _view.filterField.stringValue;

  _content = [self.delegate contentForFilter:text inPickerController:self];
  if (_content.count > 0 && _content[0].items.count > 0) {
    // Auto-hover the first item, so if they press return it is obvious which one will be selected
    _hoveredItemIndex = [NSIndexPath indexPathForItem:0 inSection:0];
  } else {
    _hoveredItemIndex = nil;
  }
  [_flowLayout invalidateLayout];
  [_collectionView reloadData];
  [self _setCollectionViewSelectionFromModel];
}

#pragma mark - NSCollectionViewDelegateFlowLayout

- (NSSize)collectionView:(NSCollectionView *)collectionView
                           layout:(NSCollectionViewLayout *)collectionViewLayout
  referenceSizeForHeaderInSection:(NSInteger)section
{
  DETableStylePickerSection *pickerSection = [_content objectAtIndex:section];
  if (pickerSection.title.length == 0) {
    // No header
    return CGSizeZero;
  }
  return CGSizeMake(_view.bounds.size.width, 32);
}

- (NSEdgeInsets)collectionView:(NSCollectionView *)collectionView
                        layout:(NSCollectionViewLayout *)collectionViewLayout
        insetForSectionAtIndex:(NSInteger)section
{
  // Add the extra padding for the first and last cells, because each individual cell only has half the padding
  NSEdgeInsets edgeInsets =
    NSEdgeInsetsMake(DETableStylePickerStandardPadding / 2, 0, DETableStylePickerStandardPadding / 2, 0);

  if (section == 0) {
    DETableStylePickerSection *pickerSection = [_content objectAtIndex:section];
    if (pickerSection.title.length == 0) {
      // When there is no header on the first section then we don't need the top padding because the search bar already has it
      edgeInsets.top = 0;
    }
  }
  return edgeInsets;
}

- (NSSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  DETableStylePickerSection *pickerSection = [_content objectAtIndex:indexPath.section];
  DETableStylePickerItem *pickerItem = [pickerSection.items objectAtIndex:indexPath.item];

  CGFloat height = pickerItem.cachedHeight;
  CGFloat width = collectionView.bounds.size.width;
  if (height < 0) {
    height = pickerItem.itemSizingBlock(width);
    pickerItem.cachedHeight = height;
  }

  return CGSizeMake(width, height);
}

#pragma mark - Selection

- (void)mouseMoved:(NSEvent *)event
{
  // This will update the highlighted item anytime the mouse moves
  // Note that key selection with up/down arrow is handled automatically by NSCollectionView
  NSPoint location = [event locationInWindow];
  location = [_collectionView convertPoint:location fromView:nil];
  if (!CGRectContainsPoint(_collectionView.bounds, location)) {
    return;
  }
  NSIndexPath *mouseOverItem = [_collectionView indexPathForItemAtPoint:location];
  if (!mouseOverItem || [mouseOverItem isEqual:_hoveredItemIndex]) {
    return;
  }

  if (_hoveredItemIndex) {
    // Un-hover the old item
    NSCollectionViewItem *oldItem = [_collectionView itemAtIndexPath:_hoveredItemIndex];
    if ([oldItem respondsToSelector:@selector(setHovered:)]) {
      [(id)oldItem setHovered:false];
    }
  }

  _hoveredItemIndex = mouseOverItem;

  NSCollectionViewItem *oldItem = [_collectionView itemAtIndexPath:_hoveredItemIndex];
  if ([oldItem respondsToSelector:@selector(setHovered:)]) {
    [(id)oldItem setHovered:true];
  }
}

- (void)_clickRecognized:(NSClickGestureRecognizer *)recognizer
{
  NSPoint location = [recognizer locationInView:_collectionView];
  if (!CGRectContainsPoint(_collectionView.bounds, location)) {
    return;
  }
  [self _pickItemAtIndexAndClose:[_collectionView indexPathForItemAtPoint:location]];
}

- (void)_pickItemAtIndexAndClose:(NSIndexPath *)indexPath
{
  if (indexPath) {
    DETableStylePickerSection *pickerSection = [_content objectAtIndex:indexPath.section];
    DETableStylePickerItem *pickerItem = [pickerSection.items objectAtIndex:indexPath.item];

    [self.delegate itemPickedWithIdentifier:pickerItem.identifier inPickerController:self];
  }

  [self.view.window close];
}

- (void)_tryToSelectItem:(NSInteger)item inSection:(NSInteger)section
{
  [self _ensureContentLoaded];

  if (section >= 0 && item >= 0 && _content.count > section) {
    DETableStylePickerSection *sectionItems = [_content objectAtIndex:section];
    if (sectionItems.items.count > item) {
      NSIndexPath *path = [NSIndexPath indexPathForItem:item inSection:section];
      _collectionView.selectionIndexPaths = [NSSet setWithObject:path];

      DETableStylePickerItem *itemModel = sectionItems.items[item];
      [self.delegate itemPickedWithIdentifier:itemModel.identifier inPickerController:self];
    }
  }
}

- (void)_selectDown
{
  NSIndexPath *currentSelection = [[_collectionView selectionIndexPaths] anyObject] ?: _hoveredItemIndex;

  if (!currentSelection || currentSelection.section >= _content.count) {
    // Select the first item
    [self _tryToSelectItem:0 inSection:0];
    return;
  }

  // Try to select the next item in the section
  if ([_content objectAtIndex:currentSelection.section].items.count > currentSelection.item + 1) {
    [self _tryToSelectItem:currentSelection.item + 1 inSection:currentSelection.section];
    return;
  }

  // Select the first of the next section, wrapping back to 0
  NSInteger nextSectionIndex = (currentSelection.section + 1) % _content.count;
  [self _tryToSelectItem:0 inSection:nextSectionIndex];
}

- (void)_selectUp
{
  NSIndexPath *currentSelection = [[_collectionView selectionIndexPaths] anyObject] ?: _hoveredItemIndex;
  if (!currentSelection) {
    // Select the last item
    DETableStylePickerSection *section = _content.lastObject;
    if (section && section.items.count > 0) {
      [self _tryToSelectItem:section.items.count - 1 inSection:_content.count - 1];
    }
    return;
  }

  // Select one item up in the current section
  if (currentSelection.item > 0) {
    [self _tryToSelectItem:currentSelection.item - 1 inSection:currentSelection.section];
    return;
  }

  // Select the last item in the previous section
  NSInteger previousSectionIndex = (currentSelection.section - 1);
  if (previousSectionIndex < 0) {
    // Wrap around to the last section
    previousSectionIndex = _content.count - 1;
  }

  if (previousSectionIndex >= 0 && _content.count > previousSectionIndex) {
    NSInteger itemCount = [_content objectAtIndex:previousSectionIndex].items.count;
    if (itemCount > 0) {
      [self _tryToSelectItem:itemCount - 1 inSection:previousSectionIndex];
      return;
    }
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)fieldEditor doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:)) {
    NSIndexPath *selected = [[_collectionView selectionIndexPaths] anyObject] ?: _hoveredItemIndex;
    [self _pickItemAtIndexAndClose:selected];
    return YES;
  } else if (commandSelector == @selector(moveUp:)) {
    [self _selectUp];
    return YES;
  } else if (commandSelector == @selector(moveDown:)) {
    [self _selectDown];
    return YES;
  }
  return NO;
}

- (void)_setCollectionViewSelectionFromModel
{
  [self _ensureContentLoaded];

  NSMutableSet<NSIndexPath *> *selectedPaths = [NSMutableSet new];
  [_content enumerateObjectsUsingBlock:^(DETableStylePickerSection *section, NSUInteger sectionIndex, BOOL *) {
    [section.items enumerateObjectsUsingBlock:^(DETableStylePickerItem *item, NSUInteger itemIndex, BOOL *) {
      if (item.initiallySelected) {
        [selectedPaths addObject:[NSIndexPath indexPathForItem:itemIndex inSection:sectionIndex]];
      }
    }];
  }];
  _collectionView.selectionIndexPaths = selectedPaths;
}

@end
