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

#import "DEValueInspectorView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYProgressIndicator.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEStyle.h>
#import <EditorLib/DEValueInspectorDesignConstants.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>

const float kHeaderCenteringPadding = 2.0;

@implementation DEValueInspectorView {
  NSInteger _valueCount;
  DYNode *_scrollViewNode;
  DYNode *_dividerNode;
  DYContainer *_showButtonContainer;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  if (deColorEnabled()) {
    self.backgroundColor = [NSColor textBackgroundColor];
  } else {
    self.backgroundColor = [NSColor deWashLightest];
  }

  // Header: title and subtitle
  {
    DYView *const headerView = [DYView new];
    _headerContainer = [DYContainer newWithView:headerView];
    _headerContainer.alignment = DYAlignmentCenter;
    _headerContainer.direction = DYContainerDirectionVertical;
    _headerContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [self.root addChild:_headerContainer];

    // Centering margin
    DYView *const headerMarginView = [DYView new];
    DYNode *headerMarginNode = [DYNode newWithView:headerMarginView];
    headerMarginNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kHeaderCenteringPadding]];
    [_headerContainer addChild:headerMarginNode];

    // Title
    _titleField = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(
                                                  @"Loop Builder",
                                                  @"Name of popover where you can inspect values in a Loop")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeLoopValuesPopoverTitleFont],
                                       NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                       NSParagraphStyleAttributeName : [DYLabel centeredParagraph],
                                     }]];
    DYNode *titleNode = [DYNode newWithView:_titleField];
    titleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [_headerContainer addChild:titleNode];

    // Subtitle
    _subtitleField = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Loop Index", @"Type of input for the loop builder")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeLoopValuesPopoverTitleFont],
                                       NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                       NSParagraphStyleAttributeName : [DYLabel centeredParagraph],
                                     }]];
    DYNode *subtitleNode = [DYNode newWithView:_subtitleField];
    subtitleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [_headerContainer addChild:subtitleNode];
  }

  // Top margin
  {
    DYView *topMargin = [DYView new];
    DYNode *topMarginNode = [DYNode newWithView:topMargin];
    topMarginNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kRowInsetPadding]];
    [self.root addChild:topMarginNode];
  }

  // Spinner if values are not loaded
  {
    _progressIndicator = [DYProgressIndicator new];
    _progressIndicator.controlSize = NSControlSizeRegular;
    _progressIndicator.style = NSProgressIndicatorStyleSpinning;
    [_progressIndicator sizeToFit];
    [_progressIndicator startAnimation:self];
    _progressIndicatorNode = [DYNode newWithView:_progressIndicator];
    _progressIndicatorNode.size = [DYSize W:DYDimension.Grow
                                          H:[DYDimension Fixed:_progressIndicator.intrinsicContentSize.height]];

    [self.root addChild:_progressIndicatorNode];
  }

  // Loop contents
  {
    _scrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
    _scrollView.hasVerticalScroller = YES;
    _scrollViewNode = [DYNode newWithView:(id<DYViewProtocol>)_scrollView];
    _scrollViewNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
    _scrollView.drawsBackground = NO;
    [self.root addChild:_scrollViewNode];
  }

  // Bottom margin
  {
    DYView *bottomMargin = [DYView new];
    DYNode *bottomMarginNode = [DYNode newWithView:bottomMargin];
    bottomMarginNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kRowInsetPadding]];
    [self.root addChild:bottomMarginNode];
  }

  // Divider
  {
    DYView *dividerView = [DYView new];
    dividerView.backgroundColor = [NSColor deUIBlack15];
    _dividerNode = [DYNode newWithView:dividerView];
    _dividerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1]];
    [self.root addChild:_dividerNode];
  }

  // Show button
  {
    auto *showButtonView = [DYView new];
    _showButtonContainer = [DYContainer newWithView:showButtonView];
    _showButtonContainer.alignment = DYAlignmentLeft;
    _showButtonContainer.direction = DYContainerDirectionVertical;
    _showButtonContainer.paddings = [DYEdgeInsets Left:kShowButtonLeftPadding];
    _showButtonContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kShowButtonHeightWithPadding]];

    DYPushButton *showButton = [DYPushButton new];
    showButton.attributedTitle =
      [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Show", @"Button to show the patch")];
    showButton.target = self;
    showButton.action = @selector(showPatch:);

    DYNode *showButtonNode = [DYNode newWithView:(id<DYViewProtocol>)showButton];
    showButtonNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [_showButtonContainer addChild:showButtonNode];
    [self.root addChild:_showButtonContainer];
  }

  // Hide elements that should only be shown when detached
  [_headerContainer setEnable:NO];
  [_scrollViewNode setEnable:NO];
  [_dividerNode setEnable:NO];
  [_showButtonContainer setEnable:NO];

  // Set the corner radius so we will show with rounded corners regardless
  // of whether in popover or window.
  self.wantsLayer = YES;
  self.layer.masksToBounds = YES;
  self.layer.cornerRadius = 6.;

  return self;
}

- (void)setValueCount:(NSInteger)valueCount
{
  DSetterReturnIfSameValue(_valueCount, valueCount);

  _valueCount = valueCount;
  if (_valueCount > 0) {
    [_scrollViewNode setEnable:YES];
    [_progressIndicatorNode setEnable:NO];
  } else {
    [_scrollViewNode setEnable:NO];
    [_progressIndicatorNode setEnable:YES];
  }
  [self setNeedsLayout];
}

- (void)showTitleAndButton
{
  [_headerContainer setEnable:YES];
  [_dividerNode setEnable:YES];
  [_showButtonContainer setEnable:YES];
  [self setNeedsLayout];
}

- (void)setName:(NSString *)name
{
  if (name) {
    [_titleField setAttributedString:[[NSAttributedString alloc]
                                       initWithString:name
                                           attributes:@{
                                             NSFontAttributeName : [NSFont fbeLoopValuesPopoverTitleFont],
                                             NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                             NSParagraphStyleAttributeName : [DYLabel centeredParagraph],
                                           }]];
    [self setNeedsLayout];
  }
}

- (void)setType:(DEValueType)type andSubtype:(DEValueSubtype)subtype
{
  if (NSString *v = NSStringFromDEValueType(type, subtype)) {
    [_subtitleField setAttributedString:[[NSAttributedString alloc]
                                          initWithString:v
                                              attributes:@{
                                                NSFontAttributeName : [NSFont fbeLoopValuesPopoverTitleFont],
                                                NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                NSParagraphStyleAttributeName : [DYLabel centeredParagraph],
                                              }]];
    [self setNeedsLayout];
  }
}

- (void)showPatch:(NSButton *)sender
{
  [_delegate showPatch:sender];
}

- (DEIdentifier)dictionaryPortId
{
  return _delegate.dictionaryPortId;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  CGSize size = availableSize;
  size.width = fmin(size.width, kMinWidth);
  size.height = fmin(size.height, kRowHeight + 2 * kRowInsetPadding);
  return size;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
