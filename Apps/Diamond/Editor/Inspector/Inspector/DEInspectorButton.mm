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

#import "DEInspectorButton.h"

#import <Inspector/DEHairlineBorderView.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEControlStateUtils.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSTextField+DEAdditions.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

using namespace diamond;

@implementation DEInspectorButton {
  DEHairlineBorderView *_background;
  NSTextField *_titleField;
  state_color_map _backgroundColors;
  state_color_map _borderColors;

  // We keep the old title around if we are in a mixed state so that setting mixed back to NO can reset it
  NSString *_mixedTitle;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _titlePadding = NSEdgeInsetsMake(1, 3, 1, 1);

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 2;
  [self addSubview:_background];

  _titleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _titleField.editable = NO;
  _titleField.stringValue = @"";
  _titleField.bordered = NO;
  [self addSubview:_titleField];

  return self;
}

#pragma mark - Properties

- (void)setMixed:(BOOL)mixed
{
  _mixed = mixed;

  if (mixed) {
    // Keep a copy of the old title so we can reset if needed
    _mixedTitle = [_titleField.stringValue copy];
    _titleField.stringValue = NSLocalizedString(@"\u2026", @"The title to show when the button is in a mixed state");
  } else {
    self.title = _mixedTitle;
  }
  [self setNeedsLayout:YES];
}

- (void)setTitle:(NSString *)title
{
  // If we are mixed then just set the mixed title so when we set mixed to NO it will reset
  if (_mixed) {
    _mixedTitle = [title ?: @"" copy];
    return;
  }

  _titleField.stringValue = title ?: @"";
  [self setNeedsLayout:YES];
}

- (NSString *)title
{
  if (_mixed) {
    return _mixedTitle;
  }
  return _titleField.stringValue;
}

- (void)setFont:(NSFont *)font
{
  _titleField.font = font ?: [NSFont systemFontOfSize:[NSFont systemFontSize]];
  [self setNeedsLayout:YES];
}

- (NSFont *)font
{
  return _titleField.font;
}

- (NSColor *)borderColorForState:(DEControlState)state
{
  return colorForState(_borderColors, state);
}

- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_borderColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (NSColor *)backgroundColorForState:(DEControlState)state
{
  return colorForState(_backgroundColors, state);
}

- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_backgroundColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (void)setTitleColor:(NSColor *)titleColor
{
  _titleField.textColor = titleColor;
}

- (NSColor *)titleColor
{
  return _titleField.textColor;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)setCenterAlignTitle:(BOOL)centerAlignTitle
{
  DSetterReturnIfSameValue(_centerAlignTitle, centerAlignTitle);
  _centerAlignTitle = centerAlignTitle;
  [self setNeedsLayout:YES];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {30, INFINITY}, .height = 22};
}

- (CGSize)sizeThatFits:(CGSize)size
{
  const CGSize titleSize = [_titleField de_sizeThatFits:size];
  return {
    .width = titleSize.width + _titlePadding.left + _titlePadding.right,
    .height = titleSize.height + _titlePadding.top + _titlePadding.bottom,
  };
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  _background.frame = bounds;

  const CGRect titleBounds = DEEdgeInsetsInsetRect(bounds, _titlePadding);
  const CGFloat scale = self.de_backingScaleFactor;
  const CGSize titleSize = [_titleField de_sizeThatFits:titleBounds.size];
  _titleField.frame = {.origin = {.x = _centerAlignTitle
                                    ? roundToPixelGrid(CGRectGetMidX(titleBounds) - (titleSize.width / 2), scale)
                                    : CGRectGetMinX(titleBounds),
                                  .y = roundToPixelGrid(CGRectGetMidY(titleBounds) - (titleSize.height / 2), scale)},
                       .size = {.width = MIN(CGRectGetWidth(titleBounds), titleSize.width),
                                .height = MIN(CGRectGetHeight(titleBounds), titleSize.height)}};
}

- (void)updateLayer
{
  [super updateLayer];

  NSColor *backgroundColor = [self backgroundColorForState:self.state];
  _background.backgroundColor = backgroundColor;
  _titleField.backgroundColor = backgroundColor;
  _background.borderColor = [self borderColorForState:self.state];
}

#pragma mark - Focus Ring

- (NSRect)focusRingMaskBounds
{
  return _background.frame;
}

- (void)drawFocusRingMask
{
  const CGFloat radius = _background.cornerRadius;
  [[NSBezierPath bezierPathWithRoundedRect:_background.frame xRadius:radius yRadius:radius] fill];
}

@end
