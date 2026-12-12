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

#import "DEPatchPickerCollectionView.h"

#import <DYDesktop/DYCollectionView.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextField.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <EditorLib/DEPatchPickerCollectionViewFlowLayout.h>
#import <EditorLib/DEPatchPickerCollectionViewFooter.h>
#import <EditorLib/DEPatchPickerCollectionViewHeader.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEPatchPickerCollectionViewItem.h"

static const NSUInteger kDEPatchPickerCollectionViewNoResultsPaddingTop = 8;
static const NSUInteger kDEPatchPickerCollectionViewNoResultsPaddingLeft = 8;

@implementation DEPatchPickerCollectionView {
  NSUInteger _itemWidth;
  DYCollectionView *_collectionView;
  DEPatchPickerCollectionViewFlowLayout *_collectionViewLayout;
  DYTextField *_noResultsView;
  DYNode *_noResultsViewNode;
}

- (instancetype)init
{
  return [self initWithFrame:NSZeroRect];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.root.alignment = DYAlignmentLeft;
  self.root.direction = DYContainerDirectionVertical;
  self.root.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  self.backgroundColor = [NSColor deWashLightest];

  DYView *bottomBufferView = [DYView new];
  DYContainer *bottomBufferViewNode = [DYContainer newWithView:bottomBufferView];
  [self.root addChild:bottomBufferViewNode];

  bottomBufferViewNode.alignment = DYAlignmentLeft;
  bottomBufferViewNode.direction = DYContainerDirectionVertical;
  bottomBufferViewNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  bottomBufferView.backgroundColor = [NSColor deWashLightest];

  _noResultsView = [DYTextField
    labelWithAttributedString:[[NSAttributedString alloc]
                                initWithString:NSLocalizedString(@"No results", @"")
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverSidebarItemMessageFont],
                                    }]];
  _noResultsViewNode = [DYNode newWithView:_noResultsView];
  _noResultsViewNode.origin = [DYPosition X:kDEPatchPickerCollectionViewNoResultsPaddingLeft
                                          Y:kDEPatchPickerCollectionViewNoResultsPaddingTop];
  _noResultsViewNode.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerCollectionViewItemWidth]
                                    H:[DYDimension Fixed:kDEPatchPickerCollectionViewItemHeight]];
  _noResultsViewNode.enable = NO;
  [self.root addChild:_noResultsViewNode];

  _collectionViewLayout = [DEPatchPickerCollectionViewFlowLayout new];
  _collectionViewLayout.minimumLineSpacing = 0.;
  _collectionViewLayout.headerReferenceSize =
    NSMakeSize(kDEPatchPickerCollectionViewItemWidth, kDEPatchPickerCollectionViewHeaderHeight);
  _collectionViewLayout.sectionInset = NSEdgeInsetsMake(0, 0, 0, 0);
  _collectionViewLayout.sectionHeadersPinToVisibleBounds = YES;

  _collectionView = [DYCollectionView new];
  _collectionView.collectionViewLayout = _collectionViewLayout;
  _collectionView.focusRingType = NSFocusRingTypeNone;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.allowsEmptySelection = NO;
  _collectionView.selectable = YES;
  _collectionView.backgroundColors = @[ [NSColor clearColor] ];

  [_collectionView registerClass:DEPatchPickerCollectionViewItem.class
           forItemWithIdentifier:DEPatchPickerCollectionViewItemIdentifier];
  [_collectionView registerClass:DEPatchPickerCollectionViewHeader.class
      forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                  withIdentifier:DEPatchPickerCollectionViewHeaderIdentifier];
  [_collectionView registerClass:DEPatchPickerCollectionViewFooter.class
      forSupplementaryViewOfKind:DEPatchPickerCollectionElementKindFooter
                  withIdentifier:DEPatchPickerCollectionViewFooterIdentifier];
  [_collectionView registerClass:DEPatchPickerCollectionViewCategory.class
      forSupplementaryViewOfKind:DEPatchPickerCollectionElementKindCategory
                  withIdentifier:DEPatchPickerCollectionViewCategoryIdentifier];

  DYContainer *collectionViewContainer = [DYContainer newWithView:_collectionView];
  DYScrollContainer *scrollView = [DYScrollContainer newWithContent:collectionViewContainer];
  scrollView.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  [self.root addChild:scrollView];

  return self;
}

- (void)setDelegate:(id<NSCollectionViewDelegate>)delegate
{
  _collectionView.delegate = delegate;
}

- (void)setCategoryDelegate:(id<DEPatchPickerCollectionViewCategoryDelegate>)categoryDelegate
{
  _collectionViewLayout.categoryDelegate = categoryDelegate;
}

- (NSCollectionView *)collectionView
{
  return _collectionView;
}

- (BOOL)sendAction:(SEL)commandSelector from:(NSControl *)control
{
  return [control sendAction:commandSelector to:_collectionView];
}

- (void)updateEnclosingScrollingView
{
  CGRect bounds = _collectionView.enclosingScrollView.contentView.bounds;
  bounds.origin.y = 0;
  _collectionView.enclosingScrollView.contentView.bounds = bounds;
}

- (void)selectItemAtPathAndScrollToTop:(NSIndexPath *)newIndexPath
{
  [_collectionView selectItemsAtIndexPaths:[NSSet setWithObject:newIndexPath]
                            scrollPosition:NSCollectionViewScrollPositionTop];
  [_collectionView.delegate collectionView:_collectionView
                didSelectItemsAtIndexPaths:[NSSet setWithObject:newIndexPath]];
}

- (void)setShowResults:(BOOL)showResults
{
  _showResults = showResults;
  _noResultsViewNode.enable = !showResults;
}

@end
