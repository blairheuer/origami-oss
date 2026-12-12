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

#import "DEPillButton.h"

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <ViewUtils/DEControlStateUtils.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kDEPillButtonHeight = 24.0;
static const CGFloat kDEPillButtonSidePadding = 24.0;

@implementation DEPillButton {
  DYView *_containerView;
  DYContainer *_containerNode;
  DYLabel *_titleField;
  NSString *_title;

  diamond::state_color_map _backgroundColors;
  diamond::state_color_map _fontColors;

  diamond::state_color_map _hoverBackgroundColors;
  diamond::state_color_map _hoverFontColors;

  NSSize _titleFieldSize;
}

- (instancetype)initWithTitle:(NSString *)title
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  _title = [title copy];

  _containerView = [DYView new];
  _containerNode = [DYContainer newWithView:_containerView];
  _containerNode.alignment = DYAlignmentCenter;

  // Set the max corner radius.
  _containerView.layer.cornerRadius = kDEPillButtonHeight / 2.;

  _titleField = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc] initWithString:_title
                                                             attributes:@{
                                                               NSFontAttributeName : [NSFont fbePillButtonFont],
                                                             }]];

  _titleFieldSize = [_titleField autoSize:CGSizeMake(CGFLOAT_MAX, kDEPillButtonHeight)];

  auto labelNode = [DYNode newWithView:_titleField];
  labelNode.size = [DYSize Same:DYDimension.Auto];
  [_containerNode addChild:labelNode];

  [self addSubview:_containerView];

  diamond::setColorForState(_backgroundColors, [NSColor clearColor], DEControlStateNormal);
  diamond::setColorForState(_backgroundColors, [NSColor dePillButtonBackground], DEControlStateSelected);
  diamond::setColorForState(_backgroundColors, [NSColor dePillButtonBackground], DEControlStateHighlighted);

  diamond::setColorForState(_fontColors, [NSColor deUIBlack60], DEControlStateNormal);
  diamond::setColorForState(_fontColors, [NSColor deUIBlack85], DEControlStateSelected);
  diamond::setColorForState(_fontColors, [NSColor deUIBlack85], DEControlStateHighlighted);

  diamond::setColorForState(_hoverBackgroundColors, [NSColor dePillButtonBackground], DEControlStateNormal);
  diamond::setColorForState(_hoverFontColors, [NSColor deUIBlack60], DEControlStateNormal);

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _containerNode.size = [DYSize fromCGSize:frame.size];
  [_containerNode setNeedsLayout];
}

- (void)updateLayer
{
  [super updateLayer];

  _containerView.backgroundColor = [self backgroundColorForState:self.state andHover:self.mouseHover];
  [_titleField setAttributedString:[[NSAttributedString alloc]
                                     initWithString:_title
                                         attributes:@{
                                           NSFontAttributeName : [NSFont fbePillButtonFont],
                                           NSForegroundColorAttributeName : [self fontColorForState:self.state
                                                                                           andHover:self.mouseHover]
                                         }]];
}

- (NSColor *)backgroundColorForState:(DEControlState)state andHover:(BOOL)hover
{
  return (hover && state == DEControlStateNormal) ? diamond::colorForState(_hoverBackgroundColors, state)
                                                  : diamond::colorForState(_backgroundColors, state);
}

- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state andHover:(BOOL)hover
{
  BOOL ok = hover ? diamond::setColorForState(_hoverBackgroundColors, color, state)
                  : diamond::setColorForState(_backgroundColors, color, state);
  if (ok) {
    [self setNeedsDisplay:YES];
  }
}

- (NSColor *)fontColorForState:(DEControlState)state andHover:(BOOL)hover
{
  return (hover && state == DEControlStateNormal) ? diamond::colorForState(_hoverFontColors, state)
                                                  : diamond::colorForState(_fontColors, state);
}

- (void)setFontColor:(NSColor *)color forState:(DEControlState)state andHover:(BOOL)hover
{
  BOOL ok = hover ? diamond::setColorForState(_hoverFontColors, color, state)
                  : diamond::setColorForState(_fontColors, color, state);
  if (ok) {
    [self setNeedsDisplay:YES];
  }
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return {.width = (ceil(_titleFieldSize.width) + kDEPillButtonSidePadding), .height = kDEPillButtonHeight};
}

/// For views that are always the same size, they need to return true for this property.
- (BOOL)hasFixedSize
{
  return NO;
}

@end

NS_ASSUME_NONNULL_END
