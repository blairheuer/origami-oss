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

#import "DEPopupArrowsView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

@implementation DEPopupArrowsView {
  CAShapeLayer *_arrows;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _arrows = [CAShapeLayer new];
  _arrows.lineWidth = 1;
  _arrows.fillColor = nil;
  [_arrows de_disableActions];
  [self.layer addSublayer:_arrows];

  return self;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)setStrokeColor:(NSColor *)strokeColor
{
  DSetterReturnIfEqualObjects(_strokeColor, strokeColor);
  _strokeColor = [strokeColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setDownArrowOnly:(BOOL)downArrowOnly
{
  DSetterReturnIfSameValue(_downArrowOnly, downArrowOnly);
  _downArrowOnly = downArrowOnly;
  [self setNeedsDisplay:YES];
}

- (CGSize)_singleArrowSize
{
  const CGFloat scale = self.de_backingScaleFactor;
  return {scale > 1 ? 5.5 : 5, 3};
}

const CGFloat kArrowSpacing = 6;

- (CGSize)sizeThatFits:(CGSize)size
{
  CGSize arrowSize = [self _singleArrowSize];
  arrowSize.width += 1; // Without this, the view clips the sides of the arrow shape :(
  arrowSize.height = (arrowSize.height * 2) + kArrowSpacing; // We have 2 arrows.
  return arrowSize;
}

static CGPathRef _createArrowPath(const CGSize &size, BOOL downArrowOnly)
{
  const CGPoint pts[] = {{0, size.height}, {size.width / 2, 0}, {size.width, size.height}};
  CGMutablePathRef path = CGPathCreateMutable();
  if (!downArrowOnly) {
    CGPathAddLines(path, NULL, pts, ARRAY_COUNT(pts)); // Up arrow
  }

  CGAffineTransform transform = CGAffineTransformMakeTranslation(0, kArrowSpacing); // Sits below up arrow
  transform = CGAffineTransformScale(transform, 1, -1.0);
  transform = CGAffineTransformTranslate(transform, 0, -size.height);

  CGPathAddLines(path, &transform, pts, ARRAY_COUNT(pts)); // Down arrow
  return path;
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  CGPathRef arrowPath = _createArrowPath([self _singleArrowSize], _downArrowOnly);
  _arrows.path = arrowPath;
  _arrows.bounds = CGPathGetBoundingBox(arrowPath);
  _arrows.position = DERectGetMid(bounds);
  CGPathRelease(arrowPath);
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  _arrows.strokeColor = _strokeColor.CGColor;
}

@end
