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

#import "DERoundColorWell.h"

#import <Common/DRColor+MainColorSpace.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEValue.h>
#import <RendererBase/DRGradientLayer.h>
#import <ViewUtils/DELayerUtils.h>

#import "DEStyle.h"
#import "NSView+FirstResponder.h"

@implementation DERoundColorWell {
  CAShapeLayer *_shape;
  CAShapeLayer *_shapeBackground;
  DRGradientLayer *_gradientLayer;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;

  _shapeBackground = [CAShapeLayer new];
  [_shapeBackground de_disableActions];
  _shapeBackground.fillColor =
    [NSColor colorWithPatternImage:[self.class bundleImageNamed:@"CheckeredPreview"]].CGColor;
  [self.layer addSublayer:_shapeBackground];

  _shape = [CAShapeLayer new];
  [_shape de_disableActions];
  [self.layer addSublayer:_shape];

  _mainColor = [NSColor fbeAccentColor];
  _lineWidth = 1.;

  return self;
}


- (void)setMainColor:(NSColor *)mainColor
{
  if (_mainColor == mainColor || [_mainColor isEqual:mainColor]) {
    return;
  }

  _mainColor = [mainColor copy];

  [self setNeedsDisplay:YES];
}

- (void)setLineWidth:(CGFloat)lineWidth
{
  _lineWidth = lineWidth;

  [self setNeedsDisplay:YES];
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return self.enabled ? [super hitTest:aPoint] : nil;
}

- (BOOL)isFlipped
{
  return YES;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  const CGRect bounds = self.bounds;
  const CGFloat lineWidth = self.active ? 2. : self.lineWidth;

  // Update background path
  // Background diameter removes have the line width so that the line will cover the edge and avoid jagged edges.
  const CGFloat backgroundDiameter = fmin(bounds.size.width - lineWidth / 2, bounds.size.height - lineWidth / 2);
  CGPathRef backgroundCircle =
    CGPathCreateWithEllipseInRect(CGRectMake(0, 0, backgroundDiameter, backgroundDiameter), NULL);
  _shapeBackground.path = backgroundCircle;
  CGPathRelease(backgroundCircle);

  _shapeBackground.frame = CGRectMake((bounds.size.width - backgroundDiameter) / 2,
                                      (bounds.size.height - backgroundDiameter) / 2,
                                      backgroundDiameter,
                                      backgroundDiameter);

  // Update shape path
  // Shape diameter is inset by the line width so that the line will fit within the the bounds.
  const CGFloat shapeDiameter = fmin(bounds.size.width - lineWidth, bounds.size.height - lineWidth);
  CGPathRef shapeCircle = CGPathCreateWithEllipseInRect(CGRectMake(0, 0, shapeDiameter, shapeDiameter), NULL);
  _shape.path = shapeCircle;
  CGPathRelease(shapeCircle);

  _shape.frame = CGRectMake(
    (bounds.size.width - shapeDiameter) / 2, (bounds.size.height - shapeDiameter) / 2, shapeDiameter, shapeDiameter);

  _shape.strokeColor = self.mainColor.CGColor;
  _shape.lineWidth = lineWidth;

  DEValue *value = self.value;
  if (value) {
    const auto gradientColor = value.gradientColorValue;
    if (gradientColor.type != diamond::engine::GradientColorType::NONE && gradientColor.gradientStops.size() >= 2) {
      [self _updateGradientLayer:gradientColor shapeDiameter:shapeDiameter];
      return;
    }
  }

  [self _removeGradientLayer];
  _shape.fillColor = [DRColor colorWithMainColorSpace:self.color].CGColor;
}

- (void)_updateGradientLayer:(const diamond::engine::GradientColor &)gradientColor shapeDiameter:(CGFloat)shapeDiameter
{
  if (!_gradientLayer) {
    _gradientLayer = [DRGradientLayer layer];
    [_gradientLayer de_disableActions];
    [self.layer insertSublayer:_gradientLayer above:_shapeBackground];
  }

  _gradientLayer.frame = _shape.frame;

  CGRect maskBounds = CGRectMake(0, 0, shapeDiameter, shapeDiameter);
  CGPathRef maskPath = CGPathCreateWithEllipseInRect(maskBounds, NULL);
  [_gradientLayer configureWithGradientColor:gradientColor maskPath:maskPath];
  CGPathRelease(maskPath);

  _shape.fillColor = nil;
}

- (void)_removeGradientLayer
{
  [_gradientLayer removeFromSuperlayer];
  _gradientLayer = nil;
}


@end
