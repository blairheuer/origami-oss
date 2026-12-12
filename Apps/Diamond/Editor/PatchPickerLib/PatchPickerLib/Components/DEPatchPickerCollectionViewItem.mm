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

#import "DEPatchPickerCollectionViewItem.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYProgressIndicator.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <EditorLib/DEPatchPickerCollectionViewFooter.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <ViewUtils/DEImageView.h>

static const NSUInteger kDEPatchPickerCollectionViewItemPaddingHorizontal = 8;
static const CGFloat kDEPatchPickerCollectionViewItemCornerRadius = 4.;

typedef NS_ENUM(NSUInteger, DEPatchPickerCollectionViewItemTextStyle) {
  DEPatchPickerCollectionViewItemTextStyleHeading,
  DEPatchPickerCollectionViewItemTextStyleSubtitle,
  DEPatchPickerCollectionViewItemTextStyleShortcut,
};

@implementation DEPatchPickerCollectionViewItem {
  // This will inset the row so when it's selected it will have nice margins
  DYView *_insetContainerView;
  DYContainer *_insetContainer;

  // This will be the view that gets colored when selected and has a border radius
  DYView *_rootLayoutView;
  DYContainer *_rootContainer;

  // Other UI elements
  DYImageView *_iconView;
  DYContainer *_iconContainer;
  DYNode *_iconNode;
  DYLabel *_titleLabel;
  DYLabel *_subtitleLabel;
  DYNode *_subtitleLabelNode;
  DYLabel *_shortcutKeyLabel;
  DYNode *_shortcutKeyNode;

  DYContainer *_loadingContainer;
  DYProgressIndicator *_loadingIndicator;
}

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:NSZeroRect];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  NSClickGestureRecognizer *doubleClickGesture =
    [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_onDoubleClick:)];
  doubleClickGesture.numberOfClicksRequired = 2;
  doubleClickGesture.delaysPrimaryMouseButtonEvents = NO;
  [self.view addGestureRecognizer:doubleClickGesture];

  [self setItemBackgroundColor];

  _insetContainerView = [DYView new];
  _insetContainer = [DYContainer newWithView:_insetContainerView];
  _insetContainer.paddings = [DYEdgeInsets Horizontal:kDEPatchPickerCollectionViewItemPaddingHorizontal];
  [self.view addSubview:_insetContainerView];

  _rootLayoutView = [DYView new];
  _rootLayoutView.layer.cornerRadius = kDEPatchPickerCollectionViewItemCornerRadius;
  _rootLayoutView.layer.masksToBounds = YES;
  _rootContainer = [DYContainer newWithView:_rootLayoutView];
  _rootContainer.direction = DYContainerDirectionHorizontal;
  _rootContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [_insetContainer addChild:_rootContainer];

  _iconContainer = [DYContainer newWithView:[DYView new]];
  _iconContainer.size = [DYSize W:[DYDimension Fixed:24] H:DYDimension.Grow];
  _iconContainer.alignment = DYAlignmentCenter;
  [_rootContainer addChild:_iconContainer];

  // LHS Icon/Image
  _iconView = [[DYImageView alloc] initWithFrame:CGRectZero];
  _iconView.imageScaling = NSImageScaleProportionallyDown;
  _iconNode = [DYNode newWithView:_iconView];
  _iconNode.size = [DYSize fromCGSize:{24, 24}];
  [_iconContainer addChild:_iconNode];

  // Container for our title/subtitle labels
  DYContainer *const titleContainer = [DYContainer newWithView:[DYView new]];
  titleContainer.paddings = [DYEdgeInsets Horizontal:kDEPatchPickerCollectionViewItemPaddingHorizontal];
  titleContainer.direction = DYContainerDirectionVertical;
  titleContainer.alignment = DYAlignmentLeft;
  titleContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [_rootContainer addChild:titleContainer];

  _titleLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _titleLabel.maxNumberOfLines = 1;
  DYNode *const titleNode = [DYNode newWithView:_titleLabel];
  titleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [titleContainer addChild:titleNode];

  _subtitleLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _subtitleLabel.maxNumberOfLines = 1;
  _subtitleLabelNode = [DYNode newWithView:_subtitleLabel];
  _subtitleLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [titleContainer addChild:_subtitleLabelNode];

  // Label for shortcut
  DYContainer *const verticalAlign = [DYContainer newWithView:[DYView new]];
  verticalAlign.direction = DYContainerDirectionVertical;
  verticalAlign.alignment = DYAlignmentCenter;
  verticalAlign.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  verticalAlign.paddings = [DYEdgeInsets T:0 R:kDEPatchPickerCollectionViewItemPaddingHorizontal B:0 L:0];
  [_rootContainer addChild:verticalAlign];
  _shortcutKeyLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _shortcutKeyNode = [DYNode newWithView:_shortcutKeyLabel];
  _shortcutKeyNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [verticalAlign addChild:_shortcutKeyNode];

  // Loading Indicator
  _loadingIndicator = [DYProgressIndicator new];
  _loadingIndicator.style = NSProgressIndicatorStyleSpinning;
  _loadingIndicator.controlSize = NSControlSizeSmall;
  _loadingIndicator.indeterminate = YES;

  DYView *const loadingContainerView = [DYView new];
  loadingContainerView.userInteractionEnabled = NO;
  _loadingContainer = [DYContainer newWithView:loadingContainerView];
  _loadingContainer.alignment = DYAlignmentCenter;
  _loadingContainer.origin = DYPosition.Zero;
  _loadingContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  DYNode *const loadingIndicatorNode = [DYNode newWithView:_loadingIndicator];
  loadingIndicatorNode.size = [DYSize fromCGSize:{16, 16}];
  [_loadingContainer addChild:loadingIndicatorNode];
  [_rootContainer addChild:_loadingContainer];
}

- (void)viewWillLayout
{
  [super viewWillLayout];
  [self setItemBackgroundColor];
  _insetContainer.size = [DYSize fromCGSize:self.view.bounds.size];
  [_insetContainer layoutIfNeeded];
}

- (void)setItemBackgroundColor
{
  if ([NSColor deIsDarkMode]) {
    self.view.layer.backgroundColor = [[NSColor deWashLightestDarkMode] CGColor];
  } else {
    self.view.layer.backgroundColor = [[NSColor deWashLightestLightMode] CGColor];
  }
}

- (NSAttributedString *)formatString:(NSString *)string
                          asSelected:(BOOL)selected
                             inStyle:(DEPatchPickerCollectionViewItemTextStyle)style
{
  NSMutableDictionary<NSAttributedStringKey, id> *const attributes = [NSMutableDictionary new];
  switch (style) {
    case DEPatchPickerCollectionViewItemTextStyleHeading: {
      attributes[NSForegroundColorAttributeName] = selected ? NSColor.whiteColor : NSColor.deTextPrimary;
      attributes[NSFontAttributeName] = [NSFont fbePatchPickerPopoverItemFont];
      break;
    }
    case DEPatchPickerCollectionViewItemTextStyleSubtitle: {
      attributes[NSForegroundColorAttributeName] = selected ? NSColor.whiteColor : NSColor.deTextSecondary;
      attributes[NSFontAttributeName] = [NSFont labelFontOfSize:NSFont.labelFontSize];
      break;
    }
    case DEPatchPickerCollectionViewItemTextStyleShortcut: {
      attributes[NSForegroundColorAttributeName] = selected ? NSColor.whiteColor : NSColor.fbeAccentColor;
      attributes[NSFontAttributeName] = [NSFont systemFontOfSize:NSFont.systemFontSize];
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPatchPickerCollectionViewItemTextStyle, style);
      break;
  }
  return [[NSAttributedString alloc] initWithString:string ?: @"" attributes:attributes];
}

- (void)setSelected:(BOOL)selected
{
  [super setSelected:selected];

  // Loading indicators shouldn't show a selected state
  if (!_isLoadingIndicator && selected) {
    _rootLayoutView.layer.backgroundColor = [[NSColor fbeAccentColor] CGColor];
    [self _updateIconImage:_iconImageSelected];
  } else {
    _rootLayoutView.layer.backgroundColor = [[NSColor clearColor] CGColor];
    if (_isLocalComponent) {
      [self _updateIconImage:_iconImageLocal];
    } else {
      [self _updateIconImage:_iconImage];
    }
  }
  [_titleLabel setAttributedString:[self formatString:_titleText
                                           asSelected:selected
                                              inStyle:DEPatchPickerCollectionViewItemTextStyleHeading]];
  [_subtitleLabel setAttributedString:[self formatString:_subtitleText
                                              asSelected:selected
                                                 inStyle:DEPatchPickerCollectionViewItemTextStyleSubtitle]];
  [_shortcutKeyLabel setAttributedString:[self formatString:_shortcutKey
                                                 asSelected:selected
                                                    inStyle:DEPatchPickerCollectionViewItemTextStyleShortcut]];
}

- (void)setShortcutKey:(NSString *)shortcutKey
{
  _shortcutKey = shortcutKey;
  [_shortcutKeyLabel setAttributedString:[self formatString:_shortcutKey
                                                 asSelected:self.selected
                                                    inStyle:DEPatchPickerCollectionViewItemTextStyleShortcut]];
  _shortcutKeyNode.enable = shortcutKey.length > 0;
  [_insetContainer setNeedsLayout];
}

- (void)setTitleText:(NSString *)titleText
{
  _titleText = titleText;
  [_titleLabel setAttributedString:[self formatString:_titleText
                                           asSelected:self.selected
                                              inStyle:DEPatchPickerCollectionViewItemTextStyleHeading]];
  [_insetContainer setNeedsLayout];
}

- (void)setSubtitleText:(NSString *)subtitleText
{
  _subtitleText = [subtitleText stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  [_subtitleLabel setAttributedString:[self formatString:_subtitleText
                                              asSelected:self.selected
                                                 inStyle:DEPatchPickerCollectionViewItemTextStyleSubtitle]];
  _subtitleLabelNode.enable = _subtitleText.length > 0;
  [_insetContainer setNeedsLayout];
}

- (void)setIconImage:(NSImage *)iconImage size:(CGSize)size
{
  _iconImage = iconImage;
  [_iconView setImage:iconImage];
  _iconNode.size = [DYSize fromCGSize:size];
}

- (void)setIconImageSelected:(NSImage *)iconImageSelected size:(CGSize)size
{
  _iconImageSelected = iconImageSelected;
  _iconNode.size = [DYSize fromCGSize:size];
}

- (void)setIconImageLocal:(NSImage *)iconImageLocal size:(CGSize)size
{
  _iconImageLocal = iconImageLocal;
  _iconNode.size = [DYSize fromCGSize:size];
}

- (void)setIsLoadingIndicator:(BOOL)isLoadingIndicator
{
  _isLoadingIndicator = isLoadingIndicator;
  _loadingContainer.enable = isLoadingIndicator;
  if (isLoadingIndicator) {
    _iconNode.enable = NO;
    [_loadingIndicator startAnimation:self];
  } else {
    _iconNode.enable = YES;
    [_loadingIndicator stopAnimation:self];
  }
}

- (void)reset
{
  self.shortcutKey = @"";
  self.isLocalComponent = NO;
  self.selected = NO;
  _iconImage = nil;
  _iconImageSelected = nil;
  _iconImageLocal = nil;
  [self _clearIconImage];
  self.titleText = @"";
  self.subtitleText = @"";
  _isLoadingIndicator = NO;
  [_loadingIndicator stopAnimation:self];
  _insetContainer.paddings = [DYEdgeInsets Horizontal:kDEPatchPickerCollectionViewItemPaddingHorizontal];
  _iconContainer.enable = NO;
  _subtitleLabelNode.enable = NO;
  _shortcutKeyNode.enable = NO;
  _loadingContainer.enable = NO;
}

- (void)_clearIconImage
{
  [self _updateIconImage:nil];
}

- (void)_updateIconImage:(NSImage *)iconImage
{
  _iconView.image = iconImage;
  _iconContainer.enable = iconImage != nil;
}

- (void)_onDoubleClick:(id)sender
{
  [_delegate onDoubleClick:[self.collectionView indexPathForItem:self]];
}

#pragma mark - Padding

- (void)padForCategorylessSection
{
  _insetContainer.paddings = [DYEdgeInsets T:kDEPatchPickerCollectionViewItemInCategorylessSectionMarginTop
                                           R:kDEPatchPickerCollectionViewItemPaddingHorizontal
                                           B:_insetContainer.paddings.bottom
                                           L:kDEPatchPickerCollectionViewItemPaddingHorizontal];
  [_insetContainer layoutIfNeeded];
}

- (void)padForCategory
{
  _insetContainer.paddings = [DYEdgeInsets T:kDEPatchPickerCollectionViewCategoryHeight
                                           R:kDEPatchPickerCollectionViewItemPaddingHorizontal
                                           B:_insetContainer.paddings.bottom
                                           L:kDEPatchPickerCollectionViewItemPaddingHorizontal];
  [_insetContainer layoutIfNeeded];
}

- (void)padForFooter
{
  [self padForFooter:kDEPatchPickerCollectionViewFooterHeight];
}

- (void)padForFooter:(NSUInteger)pad
{
  _insetContainer.paddings = [DYEdgeInsets T:_insetContainer.paddings.top
                                           R:kDEPatchPickerCollectionViewItemPaddingHorizontal
                                           B:pad
                                           L:kDEPatchPickerCollectionViewItemPaddingHorizontal];
  [_insetContainer layoutIfNeeded];
}

@end
