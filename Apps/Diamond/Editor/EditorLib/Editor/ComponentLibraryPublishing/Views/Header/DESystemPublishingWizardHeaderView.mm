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

#import "DESystemPublishingWizardHeaderView.h"

#import <ComponentLibraryPublishingModel/DESystemPublishingWizardHeaderStepModel+Mutations.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYDividerNode.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYScrollContainer.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEScrollView.h>

#import "DESystemPublishingStepViewController.h"
#import "DESystemPublishingWizardConstants.h"
#import "DESystemPublishingWizardController.h"
#import "DESystemPublishingWizardHeaderViewModel.h"
#import "DESystemPublishingWizardStepTitleViewItem.h"

static NSString *const kDESystemPublishingWizardHeaderStepViewIdentifier =
  @"DESystemPublishingWizardHeaderStepTitleViewItem";
static const CGFloat kDEInterItemHorizontalSpacing = 30;
static const CGFloat kDEActiveBarHeight = 4;

@interface DESystemPublishingWizardHeaderView () <NSCollectionViewDelegate>
@end

@implementation DESystemPublishingWizardHeaderView {
  __weak id<DESystemPublishingWizardHeaderViewDelegate> _delegate;

  DYView *_activeBarView;
  DYView *_activeContentView;
  DESystemPublishingWizardHeaderViewModel *_viewModel;
  NSCollectionView *_collectionView;
  NSCollectionViewDiffableDataSource<NSNumber *, DESystemPublishingWizardHeaderStepModel *> *_dataSource;
}

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardHeaderViewDelegate>)delegate
                       viewModel:(DESystemPublishingWizardHeaderViewModel *)viewModel
{
  self = [super initWithFrame:NSZeroRect];
  if (self == nil) {
    return nil;
  }

  _delegate = delegate;
  _viewModel = viewModel;

  [self _setupViews];

  return self;
}

- (void)_setupViews
{
  /*
    ┌─────────────────────────────────────┐
    │ ┌─────────────────────────────────┐ │
    │ │Publish component                │ │
    │ │                                 │ │
    │ │  Step 1     Step 2     Step 3   │ │
    │ │                                 │ │
    │ ├──────────┬──────────┬───────────┤ │
    │ │  Active  │  Space   │   Space   │ │
    └─┴──────────┴──────────┴───────────┴─┘
   */

  self.root.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDESystemPublishingWizardHeaderHeight]];
  self.root.direction = DYContainerDirectionVertical;
  // background of the sheet
  self.rootView.backgroundColor = [NSColor deWashLightest];
  self.root.paddings = [DYEdgeInsets T:kDESystemPublishingWizardPadding
                                     R:kDESystemPublishingWizardPadding
                                     B:0
                                     L:kDESystemPublishingWizardPadding];

  // Adding this padded container ensures that when we manipulate the frames, or setting absolute position
  // we don't lose the padding.
  DYContainer *paddedContainer = [DYContainer newWithView:[DYView new]];
  paddedContainer.size = [DYSize Same:DYDimension.Grow];
  [self.root addChild:paddedContainer];

  {
    // title
    NSAttributedString *titleString =
      [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Publish Components", @"Description for title")
                                      attributes:@ {
                                        NSFontAttributeName : [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold],
                                        NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                      }];

    DYLabel *titleLabel = [[DYLabel alloc] initWithAttributedString:titleString];
    DYNode *titleNode = [DYNode newWithView:titleLabel];
    titleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    titleNode.margins = [DYEdgeInsets Bottom:.5];
    [paddedContainer addChild:titleNode];
  }

  {
    // Step Tab Items
    _collectionView = [NSCollectionView new];
    _collectionView.collectionViewLayout = [self _createCollectionViewLayout];
    _collectionView.focusRingType = NSFocusRingTypeNone;
    _collectionView.allowsMultipleSelection = NO;
    _collectionView.allowsEmptySelection = NO;
    _collectionView.selectable = YES;
    _collectionView.backgroundColors = @[ [NSColor clearColor] ];
    _collectionView.delegate = self;
    [_collectionView registerClass:[DESystemPublishingWizardStepTitleViewItem class]
             forItemWithIdentifier:kDESystemPublishingWizardHeaderStepViewIdentifier];

    DEScrollView *scrollView = [[DEScrollView alloc] initWithFrame:NSZeroRect];
    scrollView.scrollEnabled = NO;

    DYContainer *collectionContainer = [DYContainer newWithView:(id<DYViewProtocol>)_collectionView];
    collectionContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
    collectionContainer.direction = DYContainerDirectionHorizontal;
    DYScrollContainer *scrollContainer = [DYScrollContainer newWithCustomScrollView:scrollView
                                                                        withContent:collectionContainer];
    scrollContainer.size = [DYSize Same:DYDimension.Grow];
    scrollContainer.direction = DYContainerDirectionHorizontal;
    // This is so we are not going pass the divider
    [paddedContainer addChild:scrollContainer];
  }

  {
    // blue active bar indicator
    /*
                                 activeBarContainerOverlay
                            ┌─────────────────────────────────┐
                            │                                 │
                            │                                 │
                            │                                 │
                            │                                 │
                            ├──────────┬──────────┬───────────┤
      _activeContentView ──►│  Active  │  Space   │   Space   │
                            └──────────┴──────────┴───────────┘

     */
    // The active bar needs to over lay the step tab items, in order to do this
    // we need to create an overlay that is as big as the padded container
    // And then lay out the active bar at the bottom of the overlay
    // This is mostly so on selection, there is no white gap between the step tab item
    // and the divider.
    DYContainer *activeBarContainerOverlay = [DYContainer newWithView:[DYView new]];
    activeBarContainerOverlay.size = [DYSize Same:[DYDimension Percentage:100]];
    activeBarContainerOverlay.origin = [DYPosition Zero];
    activeBarContainerOverlay.direction = DYContainerDirectionVertical;
    activeBarContainerOverlay.alignment = DYAlignmentBottom;
    [paddedContainer addChild:activeBarContainerOverlay];
    {
      _activeContentView = [DYView new];
      DYContainer *activeBarContentContainer = [DYContainer newWithView:_activeContentView];
      activeBarContentContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEActiveBarHeight]];
      activeBarContentContainer.direction = DYContainerDirectionHorizontal;
      activeBarContentContainer.horizontalSpacing = [DYSpacing Fixed:kDEInterItemHorizontalSpacing];

      [activeBarContainerOverlay addChild:activeBarContentContainer];
      _activeBarView = [DYView new];
      _activeBarView.backgroundColor = [NSColor fbeAccentColor];
      DYNode *activeBarNode = [DYNode newWithView:_activeBarView];
      activeBarNode.size = [DYSize Same:DYDimension.Grow];
      [activeBarContentContainer addChild:activeBarNode];

      for (int i = 1; i < _viewModel.dataModels.count; i++) {
        // This is to fill in the container with empty spaces based on selection
        // So this way we don't have to do any math and the bar should be
        // as wide as the collection item (step titles)
        DYNode *emptySpaceNode = [DYNode newWithView:[DYView new]];
        emptySpaceNode.size = [DYSize Same:DYDimension.Grow];
        [activeBarContentContainer addChild:emptySpaceNode];
      }
    }
  }

  // divider
  [self.root addChild:[DYDividerNode horizontalDividerWithColor:[NSColor deSeparatorPrimary]]];

  auto __weak weakSelf = self;
  _dataSource = [[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView:_collectionView
              itemProvider:^NSCollectionViewItem *_Nullable(
                NSCollectionView *_Nonnull collectionView, NSIndexPath *_Nonnull indexPath, id _Nonnull obj) {
                DESystemPublishingWizardHeaderStepModel *const model =
                  DESafeCastToClass(obj, DESystemPublishingWizardHeaderStepModel);
                return [weakSelf _collectionView:collectionView
                  itemForRepresentedObjectAtIndexPath:indexPath
                                            withModel:model];
              }];

  [self _reloadData];
}

- (void)_reloadData
{
  DEReportMustFixIfNotMainThread();
  NSArray<NSNumber *> *sections = [NSArray arrayWithObjects:@0, nil];
  NSDiffableDataSourceSnapshot<NSNumber *, DESystemPublishingWizardHeaderStepModel *> *snapshot =
    [NSDiffableDataSourceSnapshot new];
  [snapshot appendSectionsWithIdentifiers:sections];
  [snapshot appendItemsWithIdentifiers:[_viewModel dataModels] intoSectionWithIdentifier:sections[0]];
  [_dataSource applySnapshot:snapshot animatingDifferences:NO];
}

- (NSCollectionViewLayout *)_createCollectionViewLayout
{
  // Creates a horizontal layout, with horizontal spacing between equally-sized cells
  NSCollectionLayoutDimension *const itemWidthDimension = [NSCollectionLayoutDimension fractionalWidthDimension:1.0f];
  NSCollectionLayoutDimension *const itemHeightDimension = [NSCollectionLayoutDimension fractionalHeightDimension:1.0f];

  NSCollectionLayoutSize *const itemLayoutSize = [NSCollectionLayoutSize sizeWithWidthDimension:itemWidthDimension
                                                                                heightDimension:itemHeightDimension];

  NSCollectionLayoutItem *const layoutItem = [NSCollectionLayoutItem itemWithLayoutSize:itemLayoutSize];

  NSCollectionLayoutSize *const groupLayoutSize = [NSCollectionLayoutSize sizeWithWidthDimension:itemWidthDimension
                                                                                 heightDimension:itemHeightDimension];

  NSCollectionLayoutGroup *const layoutGroup =
    [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:groupLayoutSize
                                                   subitem:layoutItem
                                                     count:[_viewModel dataModels].count];

  layoutGroup.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:kDEInterItemHorizontalSpacing];

  NSCollectionLayoutSection *const layoutSection = [NSCollectionLayoutSection sectionWithGroup:layoutGroup];

  return [[NSCollectionViewCompositionalLayout alloc] initWithSection:layoutSection];
}

- (void)setSelectedStep:(NSUInteger)index
{
  if (index >= [_viewModel dataModels].count) {
    DEReportMustFix(@"Selected step %lu is out of bounds", index);
    return;
  }

  // Animator only supports frame changes, so we have to set the frame here to move the
  // active content view, so the blue indicator sits below the right step
  CGFloat x = index * (_activeBarView.bounds.size.width + kDEInterItemHorizontalSpacing);
  auto __weak weakSelf = self;
  [NSAnimationContext
    runAnimationGroup:^(NSAnimationContext *_Nonnull context) {
      if (auto strongSelf = weakSelf) {
        context.duration = kDESystemPublishingWizardAnimationDuration;
        CGRect frame = strongSelf->_activeContentView.frame;
        frame.origin.x = x;
        strongSelf->_activeContentView.animator.frame = frame;
      }
    }
    completionHandler:nil];
}

- (void)updateModelAtIndex:(NSUInteger)index withModel:(DESystemPublishingWizardHeaderStepModel *)model
{
  [_viewModel updateModel:model atIndex:index];

  [self _reloadData];
}

#pragma mark - NSCollectionViewDatasource / ViewModel

- (nonnull NSCollectionViewItem *)_collectionView:(nonnull NSCollectionView *)collectionView
              itemForRepresentedObjectAtIndexPath:(nonnull NSIndexPath *)indexPath
                                        withModel:(nonnull DESystemPublishingWizardHeaderStepModel *)model
{
  NSCollectionViewItem *const defaultCell =
    [collectionView makeItemWithIdentifier:kDESystemPublishingWizardHeaderStepViewIdentifier forIndexPath:indexPath];
  DESystemPublishingWizardStepTitleViewItem *const cell =
    DESafeCastToClass(defaultCell, DESystemPublishingWizardStepTitleViewItem);
  DEReportMustFixIfNil(
    cell, @"Unexpectedly found nil when trying to cast default cell of type: %@ to header step cell", defaultCell);

  [cell configureWithModel:model];

  return cell;
}

#pragma mark - NSCollectionViewDelegate

- (void)collectionView:(NSCollectionView *)collectionView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  const NSUInteger indexOfSelectedItem = [indexPaths anyObject].item;

  [_delegate headerView:self didPressStepAtIndex:indexOfSelectedItem];
}

#pragma mark - DYAutoSizableView
- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return {
    .width = availableSize.width,
    .height = kDESystemPublishingWizardHeaderHeight,
  };
}

@end
