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

#import "DEPatchUpgradeCollectionViewSubitem.h"

#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const CGFloat kDEPatchUpgradeCollectionViewSubitemPadding = 8;
static const NSUInteger kDEPatchUpgradeCollectionViewSubitemImageMarginRight = 5;
static const CGFloat kDEPatchUpgradeCollectionViewSubitemCornerRadius = 4;
static const CGFloat kDEPatchUpgradeCollectionViewSubitemTextNudgeBottom = 1;
static const CGFloat kDEPatchUpgradeCollectionViewSubitemLeftPadding = 38;

@implementation DEPatchUpgradeCollectionViewSubitem {
  BOOL _selected;
  DYContainer *_root;
  DYView *_itemView;
  DYNode *_iconNode;
  DYImageView *_iconView;
  DYLabel *_titleField;
}

- (void)loadView
{
  self.view = [DEView new];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  self.view.wantsLayer = YES;
  [self setItemBackgroundColor];

  auto *const rootView = [DYView new];
  _root = [DYContainer newWithView:rootView];
  _root.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewSubitemWidth] H:DYDimension.Auto];
  _root.alignment = DYAlignmentTopLeft;
  _root.paddings = [DYEdgeInsets T:0
                                 R:kDEPatchUpgradeCollectionViewSubitemPadding
                                 B:0
                                 L:(kDEPatchUpgradeCollectionViewSubitemPadding + 1)];
  _root.direction = DYContainerDirectionHorizontal;
  [self.view addSubview:rootView];

  _itemView = [DYView new];
  _itemView.wantsLayer = YES;
  _itemView.layer.cornerRadius = kDEPatchUpgradeCollectionViewSubitemCornerRadius;

  auto *const itemViewContainer = [DYContainer newWithView:_itemView];
  itemViewContainer.direction = DYContainerDirectionHorizontal;
  itemViewContainer.size = [DYSize W:[DYDimension Percentage:100]
                                   H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewSubitemHeight]];
  itemViewContainer.alignment = DYAlignmentCenter;
  itemViewContainer.paddings = [DYEdgeInsets Horizontal:kDEPatchUpgradeCollectionViewSubitemPadding];

  [_root addChild:itemViewContainer];

  // spacer
  DYView *spacer = [DYView new];
  auto *const spacerNode = [DYNode newWithView:spacer];
  spacerNode.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewSubitemLeftPadding]
                            H:[DYDimension Percentage:100]];
  [itemViewContainer addChild:spacerNode];

  // icon
  _iconView = [[DYImageView alloc] initWithFrame:NSZeroRect];
  _iconView.imageScaling = NSImageScaleProportionallyDown;
  _iconNode = [DYNode newWithView:_iconView];
  [self _configureIconView:CGSizeZero];
  [itemViewContainer addChild:_iconNode];

  // title
  _titleField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  auto *const titleFieldContainer = [DYContainer newWithView:_titleField];
  titleFieldContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  titleFieldContainer.paddings = [DYEdgeInsets Bottom:kDEPatchUpgradeCollectionViewSubitemTextNudgeBottom];
  _titleField.maxNumberOfLines = 1;
  [itemViewContainer addChild:titleFieldContainer];
}

- (void)viewWillLayout
{
  [self setItemBackgroundColor];
}

- (void)setItemBackgroundColor
{
  if ([NSColor deIsDarkMode]) {
    self.view.layer.backgroundColor = [[NSColor deWashLightestDarkMode] CGColor];
  } else {
    self.view.layer.backgroundColor = [[NSColor deWashLightestLightMode] CGColor];
  }
  [self setSelected:_selected];
}

- (void)setSelected:(BOOL)selected
{
  _selected = selected;
  [super setSelected:selected];

  if (selected) {
    _itemView.layer.backgroundColor = [[NSColor fbeAccentColor] CGColor];
    NSAttributedString *updatedString = [self getTitleStringWithColor:[NSColor whiteColor]];
    [_titleField setAttributedString:updatedString];
    [_iconView setImage:[_iconImage tintWithColor:[NSColor whiteColor]]];
  } else {
    _itemView.layer.backgroundColor = [[NSColor clearColor] CGColor];
    NSAttributedString *updatedString = [self getTitleStringWithColor:[NSColor deTextPrimary]];
    [_titleField setAttributedString:updatedString];
    [_iconView setImage:_iconImage];
    [_iconView.image setTemplate:YES];
  }
}

- (void)setTitleText:(NSString *)titleText
{
  _titleText = titleText;
  NSAttributedString *updatedString = [self getTitleStringWithColor:[NSColor deTextPrimary]];
  [_titleField setAttributedString:updatedString];
}

- (void)setIconImage:(NSImage *)iconImage size:(CGSize)size
{
  _iconImage = iconImage;
  [self _configureIconView:size];
}

- (void)_configureIconView:(CGSize)size
{
  NSUInteger marginRight = 0;
  if (size.width > 0 && size.height > 0) {
    marginRight = kDEPatchUpgradeCollectionViewSubitemImageMarginRight;
  }

  _iconNode.size = [DYSize W:[DYDimension Fixed:size.width] H:[DYDimension Fixed:size.height]];
  _iconNode.margins = [DYEdgeInsets Right:marginRight];
}

- (NSAttributedString *)getTitleStringWithColor:(NSColor *)color
{
  NSDictionary<NSAttributedStringKey, id> *attributes;
  NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
  attributes = @{
    NSForegroundColorAttributeName : color,
    NSFontAttributeName : [NSFont fbePatchPickerPopoverItemFont],
    NSParagraphStyleAttributeName : paragraphStyle,
  };
  return [[NSAttributedString alloc] initWithString:_titleText ?: @"" attributes:attributes];
}

@end
