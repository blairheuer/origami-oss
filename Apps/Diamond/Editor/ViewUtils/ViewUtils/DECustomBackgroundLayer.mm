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

#import "DECustomBackgroundLayer.h"

#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kDEColorPickerTransparentGrid = 6.;

@implementation DECustomBackgroundLayer {
  CAGradientLayer *_variableColorLayer;
  NSColor *_secondaryColor;
}

+ (instancetype)saturationLuminanceGradient
{
  DECustomBackgroundLayer *background = [[DECustomBackgroundLayer alloc] init];
  if (!background) {
    return nil;
  }

  background->_color = [NSColor colorWithHue:.0 saturation:1.0 brightness:1. alpha:1.0];
  background->_secondaryColor = [NSColor whiteColor];

  background->_variableColorLayer = [CAGradientLayer layer];
  background->_variableColorLayer.colors =
    @[ (id)[background->_color CGColor], (id)[background->_secondaryColor CGColor] ];

  background->_variableColorLayer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_variableColorLayer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_variableColorLayer.contentsGravity = kCAGravityResizeAspect;
  background->_variableColorLayer.transform = CATransform3DMakeRotation(M_PI / 2, 0, 0, 1);

  CAGradientLayer *gradient2 = [CAGradientLayer layer];
  gradient2.colors = @[ (id)[[NSColor clearColor] CGColor], (id)[[NSColor blackColor] CGColor] ];

  gradient2.layoutManager = [CAConstraintLayoutManager layoutManager];
  gradient2.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  gradient2.contentsGravity = kCAGravityResizeAspect;

  background->_layer = [CALayer layer];
  background->_layer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_layer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_layer.contentsGravity = kCAGravityResizeAspect;

  [background->_layer addSublayer:background->_variableColorLayer];
  [background->_layer addSublayer:gradient2];

  return background;
}

+ (NSColor *)customTransparentCheckerboardColor:(NSColor *)firstColor
                                    secondColor:(NSColor *)secondColor
                                    squareWidth:(CGFloat)width
{
  NSImage *pattern = [NSImage imageWithSize:NSMakeSize(width * 2.0, width * 2.0)
                                    flipped:NO
                             drawingHandler:^BOOL(NSRect dstRect) {
                               [firstColor set];
                               NSRectFill({{0, 0}, {width, width}});
                               NSRectFill({{width, width}, {width, width}});

                               [secondColor set];
                               NSRectFill({{width, 0}, {width, width}});
                               NSRectFill({{0, width}, {width, width}});
                               return YES;
                             }];

  return [NSColor colorWithPatternImage:pattern];
}

+ (instancetype)colorAlphaGradient
{
  DECustomBackgroundLayer *background = [[DECustomBackgroundLayer alloc] init];
  if (!background) {
    return nil;
  }

  background->_color = [NSColor redColor];
  background->_secondaryColor = [NSColor colorWithWhite:1.0 alpha:0.0];

  background->_variableColorLayer = [CAGradientLayer layer];
  background->_variableColorLayer.colors =
    @[ (id)[background->_color CGColor], (id)[background->_secondaryColor CGColor] ];

  background->_variableColorLayer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_variableColorLayer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_variableColorLayer.contentsGravity = kCAGravityResizeAspect;
  background->_variableColorLayer.transform = CATransform3DMakeRotation(M_PI / 2, 0, 0, 1);

  NSColor *transparentColor =
    [self.class customTransparentCheckerboardColor:[NSColor colorWithWhite:239 / 255.0 alpha:1]
                                       secondColor:[NSColor colorWithWhite:201. / 255.0 alpha:1]
                                       squareWidth:kDEColorPickerTransparentGrid];

  background->_layer = [CALayer layer];
  background->_layer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_layer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_layer.contentsGravity = kCAGravityResizeAspect;
  background->_layer.backgroundColor = transparentColor.CGColor;

  [background->_layer addSublayer:background->_variableColorLayer];

  return background;
}

+ (instancetype)colorAlphaSolid
{
  DECustomBackgroundLayer *background = [[DECustomBackgroundLayer alloc] init];
  if (!background) {
    return nil;
  }

  background->_color = [NSColor redColor];
  background->_secondaryColor = [NSColor clearColor];

  background->_variableColorLayer = [CAGradientLayer layer];
  background->_variableColorLayer.colors =
    @[ (id)[background->_color CGColor], (id)[background->_secondaryColor CGColor] ];

  background->_variableColorLayer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_variableColorLayer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_variableColorLayer.contentsGravity = kCAGravityResizeAspect;
  background->_variableColorLayer.startPoint = {0., 0.};
  background->_variableColorLayer.endPoint = {0., 0.};

  NSColor *transparentColor =
    [self.class customTransparentCheckerboardColor:[NSColor colorWithWhite:239 / 255.0 alpha:1]
                                       secondColor:[NSColor colorWithWhite:201. / 255.0 alpha:1]
                                       squareWidth:kDEColorPickerTransparentGrid];

  background->_layer = [CALayer layer];
  background->_layer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_layer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_layer.contentsGravity = kCAGravityResizeAspect;
  background->_layer.backgroundColor = transparentColor.CGColor;

  [background->_layer addSublayer:background->_variableColorLayer];

  return background;
}

+ (NSArray<id> *)hueColors
{
  static NSMutableArray<id> *hueColors = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    // Hue is typicall measured in degrees [0, 360] just like RGB in [0, 255]
    // that's why we need to create a gradient with all 360 values.
    hueColors = [[NSMutableArray alloc] initWithCapacity:360];
    for (NSInteger i = 359; i >= 0; i--) {
      [hueColors
        addObject:(id)[[NSColor colorWithHue:(CGFloat)i / 359. saturation:1.0 brightness:1. alpha:1.0] CGColor]];
    }
  });

  return hueColors;
}

+ (instancetype)hueGradient
{
  DECustomBackgroundLayer *background = [[DECustomBackgroundLayer alloc] init];
  if (!background) {
    return nil;
  }

  background->_color = [NSColor clearColor];
  background->_secondaryColor = [NSColor clearColor];

  CAGradientLayer *gradient = [CAGradientLayer layer];
  gradient.colors = [self.class hueColors];

  gradient.layoutManager = [CAConstraintLayoutManager layoutManager];
  gradient.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  gradient.contentsGravity = kCAGravityResizeAspect;
  gradient.transform = CATransform3DMakeRotation(M_PI / 2, 0, 0, 1);

  background->_layer = [CALayer layer];
  background->_layer.layoutManager = [CAConstraintLayoutManager layoutManager];
  background->_layer.autoresizingMask = kCALayerHeightSizable | kCALayerWidthSizable;
  background->_layer.contentsGravity = kCAGravityResizeAspect;

  [background->_layer addSublayer:gradient];
  return background;
}

- (void)setColor:(NSColor *)color
{
  _color = [color copy];
  _variableColorLayer.colors = @[ (id)[_color CGColor], (id)[_secondaryColor CGColor] ];
}

@end

NS_ASSUME_NONNULL_END
