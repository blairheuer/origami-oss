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

#import "DELayerNavigationBar.h"

#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <EditorLib/DETextField.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <ViewUtils/DELineView.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DELayerNavigationItem.h"

@implementation DELayerNavigationBar {
  DYContainer *_root;
  DYView *_containerView;
  DYPushButton *_backButton;
  DELineView *_hairlineView;
  DYImageView *_iconImageView;
  NSMutableParagraphStyle *_titleStyle;
  DYLabel *_titleLabel;
  DYPushButton *_infoButton;
}

+ (CGFloat)headerHeight
{
  return 40;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _containerView = [DYView new];
  _root = [DYContainer newWithView:_containerView];
  _root.direction = DYContainerDirectionVertical;
  _root.alignment = DYAlignmentCenter;
  _root.verticalSpacing = [DYSpacing Between];
  _root.size = [DYSize W:[DYDimension Fixed:250] H:[DYDimension Fixed:[[self class] headerHeight]]];
  [self addSubview:_containerView];

  auto rowView = [DYView new];
  rowView.backgroundColor = [NSColor clearColor];
  auto row = [DYContainer newWithView:rowView];
  row.direction = DYContainerDirectionHorizontal;
  row.alignment = DYAlignmentCenter;
  row.horizontalSpacing = [DYSpacing Fixed:4];
  row.size = [DYSize W:[DYDimension Percentage:100]
                     H:[DYDimension Fixed:[[self class] headerHeight] - (1.0 / self.de_backingScaleFactor)]];
  row.paddings = [DYEdgeInsets T:0 R:4 B:0 L:4];

  [_root addChild:row];

  _hairlineView = [[DELineView alloc] initWithFrame:CGRectZero];
  _hairlineView.color = NSColor.deUIBlack10;
  auto hairlineNode = [DYNode newWithView:_hairlineView];
  hairlineNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:(1.0 / self.de_backingScaleFactor)]];
  [_root addChild:hairlineNode];

  _backButton = [DYPushButton new];
  _backButton.bordered = NO;
  [_backButton setButtonType:NSButtonTypeMomentaryLight];
  auto backButtonImage = [self.class bundleImageNamed:@"LayerBarBack"];
  [backButtonImage setTemplate:YES];
  [_backButton setImage:backButtonImage];
  _backButton.target = self;
  _backButton.action = @selector(_backButtonHandler:);
  auto backButtonNode = [DYNode newWithView:_backButton];
  backButtonNode.size = [DYSize W:[DYDimension Fixed:16] H:[DYDimension Fixed:16]];
  [row addChild:backButtonNode];

  _iconImageView = [DYImageView new];
  [_iconImageView addGestureRecognizer:[[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                 action:@selector(_titleDidClick:)]];
  auto iconImageNode = [DYNode newWithView:_iconImageView];
  iconImageNode.size = [DYSize W:[DYDimension Fixed:16] H:[DYDimension Fixed:16]];
  [row addChild:iconImageNode];

  _titleStyle = [NSMutableParagraphStyle new];
  _titleStyle.lineBreakMode = NSLineBreakByTruncatingTail;
  _titleLabel = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""]];
  [_titleLabel setUserInteractionEnabled:YES];
  [_titleLabel setEnableTruncation:YES];
  [_titleLabel addGestureRecognizer:[[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                              action:@selector(_titleDidClick:)]];
  auto titleNode = [DYNode newWithView:_titleLabel];
  titleNode.margins = [DYEdgeInsets T:0 R:8 B:0 L:2];
  titleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [row addChild:titleNode];

  _infoButton = [DYPushButton new];
  _infoButton.bordered = NO;
  [_infoButton setButtonType:NSButtonTypeMomentaryLight];
  auto infoButtonImage = [self.class bundleImageNamed:@"LayerInfo"];
  [infoButtonImage setTemplate:YES];
  [_infoButton setImage:infoButtonImage];
  _infoButton.target = self;
  _infoButton.action = @selector(_infoButtonHandler:);
  auto infoButtonNode = [DYNode newWithView:_infoButton];
  infoButtonNode.size = [DYSize W:[DYDimension Fixed:16] H:[DYDimension Fixed:16]];
  infoButtonNode.margins = [DYEdgeInsets T:0 R:4 B:0 L:0];
  [row addChild:infoButtonNode];

  return self;
}

- (void)updateWidth:(DYFloat)width
{
  _root.size = [DYSize W:[DYDimension Fixed:width] H:[DYDimension Fixed:[[self class] headerHeight]]];
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return {availableSize.width, CGFloat([[self class] headerHeight])};
}

- (BOOL)hasFixedSize
{
  return NO;
}

#pragma mark - Public API

- (void)setBackItems:(NSArray<DELayerNavigationItem *> *)items
{
  _backItems = [items copy];
}

- (void)setCurrentItem:(DELayerNavigationItem *)currentItem
{
  _currentItem = currentItem;

  [_titleLabel
    setAttributedString:[[NSAttributedString alloc] initWithString:currentItem.title ?: @""
                                                        attributes:@{
                                                          NSFontAttributeName : NSFont.fbeLayerNavigationBarTitleFont,
                                                          NSForegroundColorAttributeName : [NSColor deUIBlack100],
                                                          NSParagraphStyleAttributeName : _titleStyle,
                                                        }]];
  [_iconImageView setImage:currentItem.image];
  [_iconImageView setEnabled:!!currentItem.image];
}

#pragma mark - Control handlers

- (void)_backButtonHandler:(id)sender
{
  if (DELayerNavigationItem *item = _backItems.lastObject) {
    [self.delegate layerNavigationBar:self didNavigateToItem:item];
  }
}

- (void)_infoButtonHandler:(id)sender
{
  [self.delegate layerNavigationBar:self didShowInfoForItem:self.currentItem fromView:_infoButton];
}

- (void)_titleDidClick:(NSClickGestureRecognizer *)gesture
{
  if (NSView *const view = gesture.view) {
    [self.delegate layerNavigationBar:self didClickTitleView:view];
  }
}

#pragma mark - DECollapsibleViewControllerHeaderViewProtocol

- (CGFloat)preferredHeight
{
  return [[self class] headerHeight];
}

@end
