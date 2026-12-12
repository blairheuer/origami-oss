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

#import "DEStarView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

static CGPoint _pointFrom(CGFloat angle, CGFloat radius, const CGPoint &offset)
{
  return {radius * cos(angle) + offset.x, radius * sin(angle) + offset.y};
}

static CGPathRef _starPath(NSUInteger points, CGFloat innerRadius, const CGRect &bounds) CF_RETURNS_RETAINED
{
  const CGPoint center = {CGRectGetMidX(bounds), CGRectGetMidY(bounds)};
  CGFloat outerRadius = CGRectGetWidth(bounds) / 2;
  CGFloat angle = -M_PI_2;
  const CGFloat angleIncrement = M_PI * 2 / (CGFloat)points;

  CGMutablePathRef path = CGPathCreateMutable();
  const CGPoint start = _pointFrom(angle, outerRadius, center);
  CGPathMoveToPoint(path, NULL, start.x, start.y);

  for (NSUInteger i = 0; i < points; i++) {
    const CGPoint mid = _pointFrom(angle + (angleIncrement / 2), innerRadius, center);
    const CGPoint next = _pointFrom(angle + angleIncrement, outerRadius, center);
    CGPathAddLineToPoint(path, NULL, mid.x, mid.y);
    CGPathAddLineToPoint(path, NULL, next.x, next.y);
    angle += angleIncrement;
  }

  CGPathCloseSubpath(path);
  return path;
}

@implementation DEStarView {
  CAShapeLayer *_star;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _star = [CAShapeLayer new];
  [self.layer addSublayer:_star];
  return self;
}

#pragma mark Properties

- (void)setBorderColor:(NSColor *)borderColor
{
  DSetterReturnIfEqualObjects(_borderColor, borderColor);
  _borderColor = [borderColor copy];
  [self setNeedsDisplay:YES];
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

#pragma mark - Layout & Display

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  self.layer.backgroundColor = nil;
  CAShapeLayer *layer = (CAShapeLayer *)_star;
  layer.fillColor = self.backgroundColor.CGColor;
  layer.strokeColor = _borderColor.CGColor;
  const CGFloat scale = self.de_backingScaleFactor;
  layer.lineWidth = 1 / scale;
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  _star.frame = bounds;

  const CGFloat scale = self.de_backingScaleFactor;
  const CGFloat innerRadius = roundToPixelGrid(0.35 * (CGRectGetWidth(bounds) / 2), scale);
  CGPathRef path = _starPath(5, innerRadius, bounds);
  ((CAShapeLayer *)_star).path = path;
  CGPathRelease(path);
}

@end
