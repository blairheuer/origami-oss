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

#import "DEComponentPublishingCollectionViewItem.h"

#import <DYDesktop/DYCheckboxButton.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DESystemPublishingWizardConstants.h"

static const NSUInteger kDEPatchUpgradeCollectionViewItemWidth = 239;
static const NSUInteger kDEPatchUpgradeCollectionViewItemHeight = 26;
static const NSUInteger kDEPatchUpgradeCollectionViewItemPadding = 8;
static const NSUInteger kDEPatchUpgradeCollectionViewItemCornerRadius = 4;

@implementation DEComponentPublishingCollectionViewItem {
  DYContainerView *_itemView;
  DYCheckboxButton *_checkbox;
  DYNode *_checkboxNode;
  DYLabel *_titleLabel;
  DYNode *_titleLabelNode;
}

- (void)loadView
{
  self.view = [[DYContainerView alloc] initWithFrame:NSZeroRect];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  DYContainerView *containerView = (DYContainerView *)self.view;
  containerView.root.direction = DYContainerDirectionHorizontal;
  containerView.root.alignment = DYAlignmentTopLeft;
  containerView.root.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemWidth] H:DYDimension.Grow];
  containerView.root.paddings = [DYEdgeInsets T:0
                                              R:kDEPatchUpgradeCollectionViewItemPadding
                                              B:0
                                              L:kDEPatchUpgradeCollectionViewItemPadding + 1];

  _itemView = [[DYContainerView alloc] initWithFrame:CGRectZero];
  _itemView.root.direction = DYContainerDirectionHorizontal;
  _itemView.root.alignment = DYAlignmentCenter;
  _itemView.root.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemHeight]];
  _itemView.root.paddings = [DYEdgeInsets T:0
                                          R:kDEPatchUpgradeCollectionViewItemPadding
                                          B:0
                                          L:kDEPatchUpgradeCollectionViewItemPadding];
  _itemView.wantsLayer = YES;
  _itemView.layer.cornerRadius = kDEPatchUpgradeCollectionViewItemCornerRadius;
  DYNode *itemViewNode = [DYNode newWithView:_itemView];
  itemViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemHeight]];
  [containerView.root addChild:itemViewNode];

  // checkbox
  _checkbox = [DYCheckboxButton checkboxWithTitle:@"" target:self action:@selector(_checkboxClicked)];
  _checkboxNode = [DYNode newWithView:_checkbox];
  _checkboxNode.size = [DYSize Same:[DYDimension Fixed:kDESystemPublishingWizardCheckboxSize]];
  [_itemView.root addChild:_checkboxNode];

  // spacer
  DYView *spacer = [DYView new];
  DYNode *spacerNode = [DYNode newWithView:spacer];
  spacerNode.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemPadding] H:DYDimension.Grow];
  [_itemView.root addChild:spacerNode];

  // title
  _titleLabel = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""]];
  _titleLabel.maxNumberOfLines = 1;
  _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
  _titleLabel.enableTruncation = YES;
  _titleLabelNode = [DYNode newWithView:_titleLabel];
  _titleLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [_itemView.root addChild:_titleLabelNode];
}

- (void)_checkboxClicked
{
  const BOOL checked = _checkbox.state == NSControlStateValueOn;
  [_delegate checkboxChanged:checked forItem:_item];
}

- (void)setTitleText:(NSString *)titleText
{
  _titleLabel.attributedString =
    [[NSAttributedString alloc] initWithString:titleText
                                    attributes:@{
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverItemFont],
                                      NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                    }];
  _titleLabel.toolTip = titleText;
}

- (void)setSelected:(BOOL)selected
{
  [super setSelected:selected];

  if (selected) {
    _itemView.layer.backgroundColor = [[NSColor fbeAccentColor] CGColor];
    NSMutableAttributedString *newString =
      [[NSMutableAttributedString alloc] initWithAttributedString:_titleLabel.attributedString];
    [newString addAttribute:NSForegroundColorAttributeName
                      value:[NSColor whiteColor]
                      range:NSMakeRange(0, newString.length)];
    _titleLabel.attributedString = newString;
  } else {
    _itemView.layer.backgroundColor = [[NSColor clearColor] CGColor];
    NSMutableAttributedString *newString =
      [[NSMutableAttributedString alloc] initWithAttributedString:_titleLabel.attributedString];
    [newString addAttribute:NSForegroundColorAttributeName
                      value:[NSColor deTextPrimary]
                      range:NSMakeRange(0, newString.length)];
    _titleLabel.attributedString = newString;
  }
}

- (void)setCheckboxChecked:(BOOL)isChecked
{
  _checkbox.state = isChecked ? NSControlStateValueOn : NSControlStateValueOff;
}

@end
