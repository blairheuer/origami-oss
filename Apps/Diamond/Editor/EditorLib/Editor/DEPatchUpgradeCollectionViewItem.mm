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

#import "DEPatchUpgradeCollectionViewItem.h"

#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEPatchPickerCollectionViewCategory.h"
#import "DEPatchPickerCollectionViewFooter.h"

static const NSUInteger kDEPatchUpgradeCollectionViewItemWidth = 200;
static const NSUInteger kDEPatchUpgradeCollectionViewItemHeight = 26;
static const NSUInteger kDEPatchUpgradeCollectionViewItemPadding = 8;
static const NSUInteger kDEPatchUpgradeCollectionViewItemImageMarginRight = 5;
static const NSUInteger kDEPatchUpgradeCollectionViewItemCornerRadius = 4;
static const NSUInteger kDEPatchUpgradeCollectionViewItemTextNudgeBottom = 1;

@implementation DEPatchUpgradeCollectionViewItem {
  BOOL _selected;

  DYContainer *_root;
  DYView *_itemView;
  DYPushButton *_checkbox;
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
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentTopLeft;
  _root.paddings = [DYEdgeInsets T:0
                                 R:kDEPatchUpgradeCollectionViewItemPadding
                                 B:0
                                 L:(kDEPatchUpgradeCollectionViewItemPadding + 1)];
  _root.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemWidth] H:DYDimension.Auto];

  [self.view addSubview:rootView];

  _itemView = [DYView new];
  _itemView.wantsLayer = YES;
  _itemView.layer.cornerRadius = kDEPatchUpgradeCollectionViewItemCornerRadius;
  auto *const itemViewContainer = [DYContainer newWithView:_itemView];
  itemViewContainer.size = [DYSize W:[DYDimension Percentage:100]
                                   H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemHeight]];
  itemViewContainer.direction = DYContainerDirectionHorizontal;
  itemViewContainer.alignment = DYAlignmentCenter;
  itemViewContainer.paddings = [DYEdgeInsets Horizontal:kDEPatchUpgradeCollectionViewItemPadding];
  [_root addChild:itemViewContainer];

  // checkbox
  _checkbox = [DYPushButton checkboxWithTitle:@"" target:self action:@selector(_checkboxClicked)];
  auto *const checkboxNode = [DYNode newWithView:_checkbox];
  checkboxNode.size = [DYSize W:[DYDimension Fixed:14] H:[DYDimension Fixed:14]];
  [itemViewContainer addChild:checkboxNode];

  // spacer
  DYView *spacerView = [DYView new];
  auto *const spacer = [DYNode newWithView:spacerView];
  spacer.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemPadding] H:[DYDimension Percentage:100]];
  [itemViewContainer addChild:spacer];

  // icon
  _iconView = [[DYImageView alloc] initWithFrame:NSZeroRect];
  _iconView.imageScaling = NSImageScaleProportionallyDown;
  _iconNode = [DYNode newWithView:_iconView];
  [self _configureIconView:CGSizeZero];
  [itemViewContainer addChild:_iconNode];

  // title
  _titleField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _titleField.maxNumberOfLines = 1;
  auto *const titleFieldContainer = [DYContainer newWithView:_titleField];
  titleFieldContainer.paddings = [DYEdgeInsets Bottom:kDEPatchUpgradeCollectionViewItemTextNudgeBottom];
  titleFieldContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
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

- (void)_checkboxClicked
{
  const BOOL checked = _checkbox.state == NSControlStateValueOn;
  [_delegate checkboxChanged:checked forItem:_item];
}

- (void)setSelected:(BOOL)selected
{
  _selected = selected;
  [super setSelected:selected];

  if (selected) {
    _itemView.layer.backgroundColor = [[NSColor fbeAccentColor] CGColor];
    NSAttributedString *updatedString = [self getAttributedString:_titleText ?: @"" withColor:[NSColor whiteColor]];
    [_titleField setAttributedString:updatedString];
    [_iconView setImage:_iconImageSelected];
    [_iconView.image tintWithColor:[NSColor whiteColor]];
  } else {
    _itemView.layer.backgroundColor = [[NSColor clearColor] CGColor];
    NSAttributedString *updatedString = [self getAttributedString:_titleText ?: @"" withColor:[NSColor deTextPrimary]];
    [_titleField setAttributedString:updatedString];

    if (_isLocalComponent) {
      [_iconView setImage:_iconImageLocal];
    } else {
      [_iconView setImage:_iconImage];
    }
    [_iconView.image setTemplate:YES];
  }
}

- (void)setTitleText:(NSString *)titleText
{
  _titleText = titleText;
  NSAttributedString *string = [self getAttributedString:_titleText withColor:[NSColor deTextPrimary]];
  [_titleField setAttributedString:string];
}

- (void)setIconImage:(NSImage *)iconImage size:(CGSize)size
{
  _iconImage = iconImage;
  [self _configureIconView:size];
}

- (void)setIconImageSelected:(NSImage *)iconImageSelected size:(CGSize)size
{
  _iconImageSelected = iconImageSelected;
  [self _configureIconView:size];
}

- (void)setIconImageLocal:(NSImage *)iconImageLocal size:(CGSize)size
{
  _iconImageLocal = iconImageLocal;
  [self _configureIconView:size];
}

- (void)_configureIconView:(CGSize)size
{
  NSUInteger marginRight = 0;
  if (size.width > 0 && size.height > 0) {
    marginRight = kDEPatchUpgradeCollectionViewItemImageMarginRight;
  }

  _iconNode.size = [DYSize W:[DYDimension Fixed:size.width] H:[DYDimension Fixed:size.height]];
  _iconNode.margins = [DYEdgeInsets Right:marginRight];
}

- (void)setCheckboxChecked:(BOOL)isChecked
{
  _checkbox.state = isChecked ? NSControlStateValueOn : NSControlStateValueOff;
}

- (NSAttributedString *)getAttributedString:(NSString *)string withColor:(NSColor *)color
{
  NSMutableDictionary<NSAttributedStringKey, id> *const attributes = [NSMutableDictionary new];
  NSMutableParagraphStyle *const paragraphStyle = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
  paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
  attributes[NSForegroundColorAttributeName] = color;
  attributes[NSFontAttributeName] = [NSFont fbePatchPickerPopoverItemFont];
  attributes[NSParagraphStyleAttributeName] = paragraphStyle;
  return [[NSAttributedString alloc] initWithString:string attributes:attributes];
}

@end
