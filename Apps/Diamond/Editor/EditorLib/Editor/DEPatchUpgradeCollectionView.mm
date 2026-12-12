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

#import "DEPatchUpgradeCollectionView.h"

#import <DYDesktop/DYCollectionView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <DYLayout/DYNode.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEPatchPickerCollectionViewFlowLayout.h"
#import "DEPatchUpgradeCollectionViewCategoryItem.h"
#import "DEPatchUpgradeCollectionViewFooter.h"
#import "DEPatchUpgradeCollectionViewHeader.h"
#import "DEPatchUpgradeCollectionViewItem.h"
#import "DEPatchUpgradeCollectionViewSubitem.h"

@implementation DEPatchUpgradeCollectionView {
  DEPatchPickerCollectionViewFlowLayout *_collectionViewLayout;
  DYCollectionView *_collectionView;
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

  self.root.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Percentage:100]];
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;
  self.rootView.backgroundColor = [NSColor deWashLightest];

  _collectionViewLayout = [DEPatchPickerCollectionViewFlowLayout new];
  _collectionViewLayout.minimumLineSpacing = 0.;
  _collectionViewLayout.headerReferenceSize =
    NSMakeSize(kDEPatchUpgradeCollectionViewItemWidth, kDEPatchUpgradeCollectionViewItemHeight);
  _collectionViewLayout.sectionInset = NSEdgeInsetsMake(0, 0, 0, 0);
  _collectionViewLayout.sectionHeadersPinToVisibleBounds = YES;

  _collectionView = [DYCollectionView new];
  _collectionView.collectionViewLayout = _collectionViewLayout;
  _collectionView.focusRingType = NSFocusRingTypeNone;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.allowsEmptySelection = NO;
  _collectionView.selectable = YES;
  _collectionView.backgroundColors = @[ [NSColor clearColor] ];

  [_collectionView registerClass:DEPatchUpgradeCollectionViewItem.class
           forItemWithIdentifier:DEPatchUpgradeCollectionViewItemIdentifier];
  [_collectionView registerClass:DEPatchUpgradeCollectionViewSubitem.class
           forItemWithIdentifier:DEPatchUpgradeCollectionViewSubitemIdentifier];
  [_collectionView registerClass:DEPatchUpgradeCollectionViewCategoryItem.class
           forItemWithIdentifier:DEPatchUpgradeCollectionViewCategoryItemIdentifier];
  [_collectionView registerClass:DEPatchUpgradeCollectionViewHeader.class
      forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                  withIdentifier:DEPatchUpgradeCollectionViewHeaderIdentifier];
  [_collectionView registerClass:DEPatchUpgradeCollectionViewFooter.class
      forSupplementaryViewOfKind:DEPatchUpgradeCollectionElementKindFooter
                  withIdentifier:DEPatchUpgradeCollectionViewFooterIdentifier];

  NSScrollView *scrollView = [NSScrollView new];
  scrollView.documentView = _collectionView;

  auto *const scrollViewNode = [DYNode newWithView:(id<DYViewProtocol>)scrollView];
  scrollViewNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Percentage:100]];
  [self.root addChild:scrollViewNode];

  return self;
}

- (void)setDelegate:(id<NSCollectionViewDelegate>)delegate
{
  _collectionView.delegate = delegate;
}

- (void)setDataSource:(id<NSCollectionViewDataSource>)dataSource
{
  _collectionView.dataSource = dataSource;
}

- (NSCollectionView *)collectionView
{
  return _collectionView;
}

@end
