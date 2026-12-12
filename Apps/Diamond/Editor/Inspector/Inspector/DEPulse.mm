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

#import "DEPulse.h"

#import <Inspector/DEInspectorColor.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEControlStateUtils.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>

#import "DEHairlineBorderView.h"
#import "DEInspectorColorPalette.h"
#import "DEMixedLineView.h"

using namespace diamond;

@interface DEPulseContentView : DEView
@property (nonatomic, copy) NSColor *fillColor;
@property (nonatomic, copy) NSColor *foregroundColor;
@property (nonatomic, assign) CGFloat cornerRadius;
@end

@implementation DEPulseContentView {
  CAShapeLayer *_dot;
  CALayer *_foreground;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  CALayer *layer = self.layer;

  _dot = [CAShapeLayer new];
  [_dot de_disableActions];
  [layer addSublayer:_dot];

  _foreground = [CALayer new];
  _foreground.opacity = 0;
  [_foreground de_disableActions];
  [layer addSublayer:_foreground];

  return self;
}

- (void)setFillColor:(NSColor *)fillColor
{
  DSetterReturnIfEqualObjects(_fillColor, fillColor);
  _fillColor = [fillColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setForegroundColor:(NSColor *)foregroundColor
{
  DSetterReturnIfEqualObjects(_foregroundColor, foregroundColor);
  _foregroundColor = [foregroundColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setCornerRadius:(CGFloat)cornerRadius
{
  if (_cornerRadius != cornerRadius) {
    _cornerRadius = cornerRadius;
    [self setNeedsDisplay:YES];
  }
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;

  const CGRect dotBounds = {{0, 0}, {6, 6}};
  CGPathRef path = CGPathCreateWithEllipseInRect(dotBounds, NULL);
  _dot.path = path;
  _dot.bounds = CGRectIntegral(CGPathGetBoundingBox(path));
  _dot.position = DERectGetMid(bounds);
  CGPathRelease(path);

  _foreground.frame = bounds;
}

- (void)updateLayer
{
  [super updateLayer];
  _dot.fillColor = _fillColor.CGColor;
  _foreground.backgroundColor = _foregroundColor.CGColor;
  _foreground.cornerRadius = _cornerRadius;
}

- (void)pulseFromColor:(NSColor *)fromColor toColor:(NSColor *)toColor
{
  CAMediaTimingFunction *tf = [[CAMediaTimingFunction alloc] initWithControlPoints:0.19:1:0.22:1];

  CABasicAnimation *foregroundOpacity = [CABasicAnimation animationWithKeyPath:@"opacity"];
  foregroundOpacity.fromValue = @1;
  foregroundOpacity.toValue = @0;
  foregroundOpacity.duration = 0.2;
  foregroundOpacity.timingFunction = tf;
  [_foreground addAnimation:foregroundOpacity forKey:@"pulse"];

  CABasicAnimation *dotColor = [CABasicAnimation animationWithKeyPath:@"fillColor"];
  dotColor.fromValue = (id)fromColor.CGColor;
  dotColor.toValue = (id)toColor.CGColor;
  dotColor.duration = 1.6;
  dotColor.timingFunction = tf;
  [_dot addAnimation:dotColor forKey:@"pulse"];
}

@end

@implementation DEPulse {
  DEHairlineBorderView *_background;
  DEPulseContentView *_content;
  DEMixedLineView *_mixedLine;

  state_color_map _backgroundColors;
  state_color_map _borderColors;
  state_color_map _dotColors;
  state_color_map _foregroundColors;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 4;
  [self addSubview:_background];

  _content = [[DEPulseContentView alloc] initWithFrame:CGRectZero];
  _content.cornerRadius = _background.cornerRadius;
  [self addSubview:_content];

  _mixedLine = [[DEMixedLineView alloc] initWithFrame:CGRectZero];
  [self addSubview:_mixedLine];

  // Setup some default colors
  using namespace inspector;
  [self setBackgroundColor:palette::background() forState:DEControlStateNormal];
  [self setBorderColor:palette::border() forState:DEControlStateNormal];
  [self setDotColor:palette::dot() forState:DEControlStateNormal];
  [self setDotColor:palette::fill() forState:DEControlStateSelected];
  _pulseColor = palette::fill();

  return self;
}

#pragma mark - Properties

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

- (NSColor *)dotColorForState:(DEControlState)state
{
  return colorForState(_dotColors, state);
}

- (void)setDotColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_dotColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (void)setPulseColor:(NSColor *)pulseColor
{
  DSetterReturnIfEqualObjects(_pulseColor, pulseColor);
  _pulseColor = pulseColor ?: DEInspectorColor(38);
  [self setNeedsDisplay:YES];
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(self.selected, selected);
  super.selected = selected;
  _mixed = NO;
  if (selected) {
    [self _pulse];
  }
}

- (void)setMixed:(BOOL)mixed
{
  DSetterReturnIfSameValue(_mixed, mixed);
  _mixed = mixed;
  super.selected = NO;
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = 14, .height = 14};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;

  _background.frame = bounds;
  _content.frame = bounds;
  _mixedLine.frame = bounds;
}

- (void)updateLayer
{
  [super updateLayer];

  _background.backgroundColor = [self backgroundColorForState:self.state];
  _background.borderColor = [self borderColorForState:self.state];
  _content.fillColor = [self dotColorForState:self.state];
  _content.foregroundColor = _pulseColor;
  _content.hidden = _mixed;

  _mixedLine.hidden = !_mixed;
  _mixedLine.strokeColor = [self dotColorForState:(DEControlStateNormal)];
}

#pragma mark - Focus Ring

- (void)drawFocusRingMask
{
  const CGFloat radius = _background.cornerRadius;
  [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:radius yRadius:radius] fill];
}

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

#pragma mark - Misc

- (void)_pulse
{
  [_content pulseFromColor:[self dotColorForState:DEControlStateSelected]
                   toColor:[self dotColorForState:DEControlStateNormal]];
}

@end
