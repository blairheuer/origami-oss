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

#import "DEInspectorColorStyleWell.h"

#import <Common/DRColor+MainColorSpace.h>
#import <Inspector/DEInspectorColor.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DECheckerboardView.h"
#import "DEHairlineBorderView.h"
#import "DEInspectorColorPalette.h"
#import "DEPopupArrowsView.h"

using namespace diamond::inspector;
using namespace origami::ui::core;

@implementation DEInspectorColorStyleWell {
  NSColor *_backgroundColor;

  DEPopupArrowsView *_arrow;
  DEHairlineBorderView *_background;
  DECheckerboardView *_checkerboard;
  DEHairlineBorderView *_foreground;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 2;
  _background.borderColor = DEInspectorColor(205);
  [self addSubview:_background];

  _arrow = [[DEPopupArrowsView alloc] initWithFrame:CGRectZero];
  _arrow.downArrowOnly = YES;
  _arrow.strokeColor = palette::text();
  [self addSubview:_arrow];

  _checkerboard = [[DECheckerboardView alloc] initWithFrame:CGRectZero];
  _checkerboard.cornerRadius = 1;
  _checkerboard.primaryColor = palette::checkerboard();
  [self addSubview:_checkerboard];

  _foreground = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _foreground.cornerRadius = 1;
  _foreground.borderColor = palette::wellBorder();
  [self addSubview:_foreground];

  return self;
}

#pragma mark - Properties

- (void)setMixed:(BOOL)mixed
{
  DSetterReturnIfSameValue(_mixed, mixed);
  _mixed = mixed;
  [self setNeedsLayout:YES];
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _background.borderColor = borderColor;
}

- (NSColor *)borderColor
{
  return _background.borderColor;
}

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  DSetterReturnIfEqualObjects(_backgroundColor, backgroundColor);
  _backgroundColor = [backgroundColor copy];
  [self setNeedsDisplay:YES];
}

- (NSColor *)backgroundColor
{
  return _background.backgroundColor;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(_color, color);
  _color = [color copy];
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 22};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  _background.frame = bounds;

  const CGFloat scale = self.de_backingScaleFactor;
  const CGSize arrowSize = [_arrow sizeThatFits:bounds.size];
  CGFloat arrowXFromRight = (arrowSize.width + 6);
  _arrow.frame = {.origin = {.x = CGRectGetMaxX(bounds) - arrowXFromRight,
                             .y = roundToPixelGrid(CGRectGetMidY(bounds) - (arrowSize.height / 2), scale)},
                  .size = arrowSize};

  CGRect foregroundFrame = bounds;
  foregroundFrame.size.width -= arrowXFromRight;
  foregroundFrame = CGRectInset(foregroundFrame, 3, 3);
  _checkerboard.frame = foregroundFrame;
  _foreground.frame = foregroundFrame;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  _background.backgroundColor = self.highlighted ? palette::border() : _backgroundColor;
  _foreground.backgroundColor = [DRColor colorWithMainColorSpace:self.color];
}

#pragma mark - Focus Ring

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:2 yRadius:2] fill];
}

@end
