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

#import "DELineView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>

@implementation DELineView {
  CAShapeLayer *_line;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _line = [CAShapeLayer new];
  [self.layer addSublayer:_line];
  return self;
}

#pragma mark - Properties

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(_color, color);
  _color = [color copy];
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;
  _line.frame = bounds;

  const CGPoint pts[] = {
    {CGRectGetMinX(bounds), CGRectGetMaxY(bounds)},
    {CGRectGetMaxX(bounds), CGRectGetMaxY(bounds)},
  };
  CGMutablePathRef path = CGPathCreateMutable();
  CGPathAddLines(path, NULL, pts, ARRAY_COUNT(pts));
  _line.path = path;
  CGPathRelease(path);
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  _line.strokeColor = _color.CGColor;
  _line.lineWidth = 2;
}

@end
