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

#import "DEDottedDecoratorView.h"

#import <Utils/DSetterDefines.h>

@implementation DEDottedDecoratorView {
  CGFloat topPattern_[2];
  CGFloat basePattern_[2];
}

- (void)_configureDefaults
{
  _lineHeight = 1.;
  _dashLength = 6.;
  _dashGap = 4.;

  _topColor = [NSColor colorWithWhite:0.15 alpha:1.0];
  _baseColor = [NSColor colorWithWhite:0.85 alpha:1.0];

  topPattern_[0] = _dashLength;
  topPattern_[1] = _dashGap;

  basePattern_[0] = _dashGap;
  basePattern_[1] = _dashLength;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  [self _configureDefaults];
  return self;
}

- (void)setLineHeight:(CGFloat)lineHeight
{
  DSetterReturnIfSameValue(_lineHeight, lineHeight);
  _lineHeight = lineHeight;
  [self setNeedsDisplay:YES];
}

- (void)setDashLength:(CGFloat)dashLength
{
  DSetterReturnIfSameValue(_dashLength, dashLength);
  _dashLength = dashLength;
  topPattern_[0] = dashLength;
  basePattern_[1] = dashLength;
  [self setNeedsDisplay:YES];
}

- (void)setDashGap:(CGFloat)dashGap
{
  DSetterReturnIfSameValue(_dashGap, dashGap);
  _dashGap = dashGap;
  topPattern_[1] = dashGap;
  basePattern_[0] = dashGap;
  [self setNeedsDisplay:YES];
}

- (void)setTopColor:(NSColor *)topColor
{
  DSetterReturnIfEqualObjects(_topColor, topColor);
  _topColor = [topColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setBaseColor:(NSColor *)baseColor
{
  DSetterReturnIfEqualObjects(_baseColor, baseColor);
  _baseColor = [baseColor copy];
  [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  CGRect mainRect = CGRectInset(self.bounds, _lineHeight, _lineHeight);

  if (CGRectIsInfinite(mainRect) || CGRectIsEmpty(mainRect)) {
    return;
  }

  NSBezierPath *rectanglePath = [NSBezierPath bezierPathWithRect:mainRect];
  [rectanglePath setLineWidth:_lineHeight];

  // Draw top rect
  [_topColor setStroke];
  [rectanglePath setLineDash:topPattern_ count:2 phase:0];
  [rectanglePath stroke];

  // Reuse the previous rect, and now draw the base rect.
  [_baseColor setStroke];
  [rectanglePath setLineDash:basePattern_ count:2 phase:_dashGap];
  [rectanglePath stroke];
}

@end
