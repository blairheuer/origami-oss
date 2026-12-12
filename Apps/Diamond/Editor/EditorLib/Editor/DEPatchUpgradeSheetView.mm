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

#import "DEPatchUpgradeSheetView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYLayout.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>

static const NSUInteger kDESheetWidth = 716;
static const NSUInteger kDESheetHeight = 394;
static const NSUInteger kDEDescriptionHeight = 70;
static const NSUInteger kDEDescriptionSpacerHeight = 8;
static const NSUInteger kDEUpgradesHeight = 260;
static const NSUInteger kDEUpgradesWidth = 200;
static const NSUInteger kDEButtonsViewHeight = 46;
static const NSUInteger kDEPadding = 16;
static const NSUInteger kDEButtonsViewWidth = 8;
static const NSUInteger kDEDividerWidth = 1;

@implementation DEPatchUpgradeSheetView {
  __weak id<DEPatchUpgradeSheetViewDelegate> _delegate;
  DEPatchUpgradeCollectionView *_collectionView;
  DYView *_updatesAndComparisonView;
  DYPushButton *_updateButton;
}

- (instancetype)initWithDelegate:(id<DEPatchUpgradeSheetViewDelegate>)delegate
{
  self = [super initWithFrame:CGRectMake(0, 0, kDESheetWidth, kDESheetHeight)];
  if (self == nil) {
    return nil;
  }

  _delegate = delegate;

  // background of the sheet
  self.rootView.backgroundColor = [NSColor deWashLightest];
  self.root.size = [DYSize W:[DYDimension Fixed:kDESheetWidth] H:[DYDimension Fixed:kDESheetHeight]];
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;
  self.root.paddings = [DYEdgeInsets T:kDEPadding R:kDEPadding B:0 L:kDEPadding];

  // description view
  DYView *descriptionView = [DYView new];
  DYContainer *descriptionContainer = [DYContainer newWithView:descriptionView];
  descriptionContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:kDEDescriptionHeight]];
  descriptionContainer.direction = DYContainerDirectionVertical;
  descriptionContainer.alignment = DYAlignmentTopLeft;

  [self.root addChild:descriptionContainer];

  // description
  DYLabel *description = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(
                                                @"Some Layers and Components in your document are outdated",
                                                @"Description for title")
                                   attributes:@{
                                     NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                     NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightMedium],
                                   }]];

  DYNode *descriptionNode = [DYNode newWithView:description];
  [descriptionContainer addChild:descriptionNode];

  // spacer
  DYNode *spacerNode = [DYNode newWithView:[DYView new]];
  spacerNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:kDEDescriptionSpacerHeight]];
  [descriptionContainer addChild:spacerNode];

  // subdescription
  auto *const subdescription = [[DYLabel alloc]
    initWithAttributedString:
      [[NSAttributedString alloc]
        initWithString:
          NSLocalizedString(
            @"This document contains Components from Systems that have been updated. Review the updates below and click \"Update\" to update all selected Components.",
            @"Description for subtitle")
            attributes:@{
              NSForegroundColorAttributeName : [NSColor deTextSecondary],
              NSFontAttributeName : [NSFont systemFontOfSize:11],
            }]];

  subdescription.frame = CGRectMake(0, 0, descriptionView.frame.size.width, 0);
  DYNode *subdescriptionNode = [DYNode newWithView:subdescription];
  [descriptionContainer addChild:subdescriptionNode];

  // updates and comparison
  _updatesAndComparisonView = [DYView new];
  DYContainer *updatesAndComparisonContainer = [DYContainer newWithView:_updatesAndComparisonView];
  updatesAndComparisonContainer.direction = DYContainerDirectionHorizontal;
  updatesAndComparisonContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:kDEUpgradesHeight]];
  updatesAndComparisonContainer.alignment = DYAlignmentTopLeft;

  _updatesAndComparisonView.wantsLayer = YES;
  _updatesAndComparisonView.layer.cornerRadius = 8;
  [self setBorderColor];
  _updatesAndComparisonView.layer.borderWidth = 1;
  _updatesAndComparisonView.layer.masksToBounds = true;

  [self.root addChild:updatesAndComparisonContainer];

  // upgrades view
  _upgradesView = [[DEPatchUpgradeCollectionView alloc] initWithFrame:NSZeroRect];
  DYNode *upgradesViewNode = [DYNode newWithView:_upgradesView];
  upgradesViewNode.size = [DYSize W:[DYDimension Fixed:kDEUpgradesWidth] H:[DYDimension Fixed:kDEUpgradesHeight]];
  [updatesAndComparisonContainer addChild:upgradesViewNode];

  // divider
  DYView *divider = [DYView new];
  DYNode *dividerNode = [DYNode newWithView:divider];
  dividerNode.size = [DYSize W:[DYDimension Fixed:kDEDividerWidth] H:[DYDimension Fixed:kDEUpgradesHeight]];
  divider.backgroundColor = [NSColor deUIBlack15];
  [updatesAndComparisonContainer addChild:dividerNode];

  // comparison view
  _comparisonView = [[DEPatchUpgradeComparisonView alloc] initWithFrame:NSZeroRect];
  DYNode *comparisonViewNode = [DYNode newWithView:_comparisonView];
  comparisonViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEUpgradesHeight]];
  [updatesAndComparisonContainer addChild:comparisonViewNode];

  // buttonsView
  DYView *buttonsView = [DYView new];
  DYContainer *buttonsViewContainer = [DYContainer newWithView:buttonsView];
  buttonsViewContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:kDEButtonsViewHeight]];
  buttonsViewContainer.direction = DYContainerDirectionHorizontal;
  buttonsViewContainer.alignment = DYAlignmentRight;
  if (@available(macOS 26.0, *)) {
  } else {
    // negative spacing to account for the extra padding around the buttons
    buttonsViewContainer.horizontalSpacing = [DYSpacing Fixed:-7];
  }

  [self.root addChild:buttonsViewContainer];

  // cancel button
  DYPushButton *cancelButton = [DYPushButton new];
  cancelButton.bezelStyle = NSBezelStyleRounded;
  cancelButton.attributedTitle =
    [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Cancel", @"Description for cancel button")];
  cancelButton.target = delegate;
  cancelButton.action = @selector(pressedCancel:);
  DYNode *cancelButtonNode = [DYNode newWithView:cancelButton];
  [buttonsViewContainer addChild:cancelButtonNode];

  // spacer
  DYView *buttonSpacer = [DYView new];
  DYNode *buttonSpacerNode = [DYNode newWithView:buttonSpacer];
  buttonSpacerNode.size = [DYSize W:[DYDimension Fixed:kDEButtonsViewWidth] H:[DYDimension Fixed:kDEButtonsViewHeight]];
  [buttonsViewContainer addChild:buttonSpacerNode];

  // update button
  _updateButton = [DYPushButton new];
  _updateButton.bezelStyle = NSBezelStyleRounded;
  _updateButton.attributedTitle =
    [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Update", @"Description for update button")];
  _updateButton.target = delegate;
  _updateButton.action = @selector(pressedUpdate:);
  [_updateButton setKeyEquivalent:@"\r"];
  DYNode *updateButtonNode = [DYNode newWithView:_updateButton];
  [buttonsViewContainer addChild:updateButtonNode];

  return self;
}

- (void)viewDidChangeEffectiveAppearance
{
  [self setBorderColor];
}

- (void)setBorderColor
{
  if ([NSColor deIsDarkMode]) {
    _updatesAndComparisonView.layer.borderColor = [[NSColor deUIBlack15DarkMode] CGColor];
  } else {
    _updatesAndComparisonView.layer.borderColor = [[NSColor deUIBlack15LightMode] CGColor];
  }
}

- (void)setUpdateButtonEnabled:(BOOL)enabled
{
  [_updateButton setEnabled:enabled];
}

@end
