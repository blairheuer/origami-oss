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

#import "DESystemPublishingComponentsView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYDividerNode.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYScrollContainer.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEComponentPublishingCollectionViewCategoryItem.h"
#import "DEComponentPublishingCollectionViewItem.h"
#import "DESystemPublishingWizardConstants.h"

static const CGFloat kDEComponentPublishingHeight = 438.;
static const CGFloat kDECountFieldHeight = 29.;
static const CGFloat kDENudgeTextBottom = 1.;

@implementation DESystemPublishingComponentsView {
  DYContainer *_mainContainer;
  DYView *_mainView;
  NSCollectionView *_collectionView;
  DEComponentPublishingDetailsView *_detailsView;
  DYLabel *_countField;
}

- (instancetype)initWithCollectionView:(NSCollectionView *)collection
                           detailsView:(DEComponentPublishingDetailsView *)details
{
  self = [super initWithFrame:NSZeroRect];
  if (self == nil) {
    return nil;
  }

  _collectionView = collection;

  self.backgroundColor = [NSColor deWashLightest];
  self.root.direction = DYContainerDirectionVertical;

  self.root.alignment = DYAlignmentTopLeft;
  self.root.paddings = [DYEdgeInsets Same:kDESystemPublishingWizardPadding];
  self.backgroundColor = [NSColor clearColor];
  // selection and details
  _mainView = [DYView new];
  _mainView.wantsLayer = YES;
  _mainView.layer.cornerRadius = 8;
  _mainView.layer.borderWidth = 1;
  _mainView.layer.masksToBounds = true;

  _mainContainer = [DYContainer newWithView:_mainView];
  _mainContainer.direction = DYContainerDirectionHorizontal;
  _mainContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEComponentPublishingHeight]];
  _mainContainer.alignment = DYAlignmentTopLeft;

  [self _setBorder];
  [self.root addChild:_mainContainer];

  // collection view and selection count
  {
    DYView *collectionContainerView = [DYView new];
    collectionContainerView.backgroundColor = [NSColor deWashLight];
    DYContainer *selectionViewAndCountNode = [DYContainer newWithView:collectionContainerView];
    selectionViewAndCountNode.direction = DYContainerDirectionVertical;
    selectionViewAndCountNode.size = [DYSize W:[DYDimension Fixed:kDECollectionViewWidth] H:DYDimension.Grow];
    selectionViewAndCountNode.alignment = DYAlignmentTopLeft;

    [_mainContainer addChild:selectionViewAndCountNode];

    // collection view
    DYContainer *collectionViewContainerNode = [DYContainer newWithView:[DYView new]];
    collectionViewContainerNode.direction = DYContainerDirectionHorizontal;
    collectionViewContainerNode.size = [DYSize fromCGSize: {
                                                             .width = kDECollectionViewWidth,
                                                             .height = kDECollectionViewHeight,
                                                           }];
    collectionViewContainerNode.alignment = DYAlignmentTopLeft;

    [selectionViewAndCountNode addChild:collectionViewContainerNode];

    DYContainer *collectionNode = [DYContainer newWithView:(id<DYViewProtocol>)_collectionView];
    collectionNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];

    DYScrollContainer *scrollViewContainer = [DYScrollContainer newWithContent:collectionNode];
    scrollViewContainer.size = [DYSize Same:DYDimension.Grow];

    [collectionViewContainerNode addChild:scrollViewContainer];

    //divider
    [selectionViewAndCountNode addChild:[DYDividerNode horizontalDividerWithColor:[NSColor deSeparatorPrimary]]];

    // component count
    DYView *countContainerView = [DYView new];
    countContainerView.backgroundColor = [NSColor deWashLight];
    DYContainer *countViewNode = [DYContainer newWithView:countContainerView];
    countViewNode.direction = DYContainerDirectionHorizontal;
    countViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDECountFieldHeight]];
    countViewNode.alignment = DYAlignmentLeft;
    countViewNode.paddings = [DYEdgeInsets T:0
                                           R:kDESystemPublishingWizardPadding / 2.
                                           B:kDENudgeTextBottom
                                           L:kDESystemPublishingWizardPadding / 2.];

    [selectionViewAndCountNode addChild:countViewNode];

    // count field
    _countField = [[DYLabel alloc] initWithAttributedString:countTextAttributedString(NSLocalizedString(
                                                              @"# components selected", @"Description for count"))];
    DYNode *countFieldNode = [DYNode newWithView:_countField];
    countFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [countViewNode addChild:countFieldNode];
  }

  [_mainContainer addChild:[DYDividerNode verticalDividerWithColor:[NSColor deSeparatorPrimary]]];

  // details view
  _detailsView = details;
  DYNode *detailNode = [DYNode newWithView:_detailsView];
  detailNode.size = [DYSize Same:DYDimension.Grow];
  [_mainContainer addChild:detailNode];

  return self;
}

- (void)viewDidChangeEffectiveAppearance
{
  [super viewDidChangeEffectiveAppearance];
  [self _setBorder];
}

- (void)_setBorder
{
  if ([NSColor deIsDarkMode]) {
    _mainView.layer.borderColor = [[NSColor deUIBlack15DarkMode] CGColor];
  } else {
    _mainView.layer.borderColor = [[NSColor deUIBlack15LightMode] CGColor];
  }
}

- (void)setSelectedComponentCount:(int)count
{
  NSString *countString = (count == 1) ? [NSString stringWithFormat:@"%d component selected", count]
                                       : [NSString stringWithFormat:@"%d components selected", count];
  [_countField setAttributedString:countTextAttributedString(countString)];
}

static NSAttributedString *countTextAttributedString(NSString *text)
{
  NSDictionary<NSAttributedStringKey, id> *attributes = @ {
    NSFontAttributeName : [NSFont systemFontOfSize:11 weight:NSFontWeightMedium],
    NSForegroundColorAttributeName : [NSColor deTextSecondary],
  };

  return [[NSAttributedString alloc] initWithString:text attributes:attributes];
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return availableSize;
}

@end
