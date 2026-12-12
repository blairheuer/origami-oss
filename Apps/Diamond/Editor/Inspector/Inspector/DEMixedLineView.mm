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

#import "DEMixedLineView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

@implementation DEMixedLineView {
  CAShapeLayer *_line;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _line = [CAShapeLayer new];
  _line.lineWidth = 2;
  _line.lineCap = kCALineCapRound;
  [_line de_disableActions];
  [self.layer addSublayer:_line];
  return self;
}

- (void)setStrokeColor:(NSColor *)strokeColor
{
  DSetterReturnIfEqualObjects(_strokeColor, strokeColor);
  _strokeColor = [strokeColor copy];
  [self setNeedsDisplay:YES];
}

static CGPathRef _linePath(const CGRect &bounds) CF_RETURNS_RETAINED
{
  CGMutablePathRef path = CGPathCreateMutable();
  const CGRect b = CGRectInset(bounds, 4, 0);
  CGPathMoveToPoint(path, NULL, CGRectGetMinX(b), CGRectGetMidY(b));
  CGPathAddLineToPoint(path, NULL, CGRectGetMaxX(b), CGRectGetMidY(b));
  return path;
}

- (void)layout
{
  [super layout];
  CGPathRef path = _linePath(self.bounds);
  _line.path = path;
  CGPathRelease(path);
  _line.bounds = self.bounds;
  _line.position = roundPointToPixelGrid(DERectGetMid(self.bounds), self.de_backingScaleFactor);
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  _line.strokeColor = _strokeColor.CGColor;
}

@end
