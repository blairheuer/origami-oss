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

#import <QuartzCore/QuartzCore.h>

#import <ViewUtils/DECircleView.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEControlStateUtils.h"

using namespace diamond;

@implementation DECircleView {
  CAShapeLayer *_circleLayer;
  state_color_map _backgroundColors;
  state_color_map _borderColors;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _circleLayer = [CAShapeLayer new];
  [_circleLayer de_disableActions];
  [self.layer addSublayer:_circleLayer];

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

#pragma mark - Layout & Display

- (void)updateLayer
{
  [super updateLayer];

  _circleLayer.fillColor = [self backgroundColorForState:self.state].CGColor;
  _circleLayer.strokeColor = [self borderColorForState:self.state].CGColor;
  _circleLayer.lineWidth = 1 / self.de_backingScaleFactor;
}

- (void)layout
{
  [super layout];
  const CGFloat inset = 1 / self.de_backingScaleFactor;
  const CGRect bounds = CGRectInset(self.bounds, inset, inset);
  _circleLayer.bounds = bounds;
  _circleLayer.position = DERectGetMid(bounds);

  const CGPathRef path = CGPathCreateWithEllipseInRect(bounds, NULL);
  _circleLayer.path = path;
  CGPathRelease(path);
}

#pragma mark - Focus Ring

- (void)drawFocusRingMask
{
  CGContextRef context = [NSGraphicsContext currentContext].CGContext;
  CGContextAddPath(context, _circleLayer.path);
  CGContextFillPath(context);
}

@end
