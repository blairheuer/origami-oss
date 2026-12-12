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

#import "DRRadialGradientLayer.h"

#include <vector>

#import "DRCALayerReuseKey.h"

@implementation DRRadialGradientLayer

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

// Prevent actions on our sublayers
+ (id<CAAction>)actionForLayer:(CALayer<DRCALayerStorageProtocol> *)layer forKey:(NSString *)event
{
  return (id)[NSNull null];
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _ratio = 1.0;

  [self setNeedsDisplay];

  self.needsDisplayOnBoundsChange = YES;
  self.delegate = (id<CALayerDelegate>)self.class;

  return self;
}

// For Canvas we want to change the contents scale based on the zoom level.
// CALayer doesn't seem to re-draw custom drawing without returng YES for
// this key here.
#if TARGET_OS_OSX
+ (BOOL)needsDisplayForKey:(NSString *)key
{
  if ([key isEqualToString:@"contentsScale"]) {
    return YES;
  }
  return [super needsDisplayForKey:key];
}

#endif

- (void)drawInContext:(CGContextRef)ctx
{
  // Require at least 2 colors and matching number of locations.
  if (self.colors.count < 2 || self.locations.count != self.colors.count) {
    return;
  }

  if (CGPointEqualToPoint(self.startPoint, self.endPoint)) {
    // CGContextDrawRadialGradient will draw nothing when startPoint and endPoint are equal, but will
    // draw mostly the end color when they are very close to equal. Manually draw the end color when
    // they are equal to make this continuous and not suddenly go transparent when they reach.
    CGContextSetFillColorWithColor(ctx, (__bridge CGColorRef)self.colors.lastObject);
    CGContextFillRect(ctx, self.bounds);
  } else {
    NSUInteger count = self.locations.count;
    std::vector<CGFloat> locations(count);
    for (NSUInteger i = 0; i < count; i++) {
      locations[i] = [self.locations[i] floatValue];
    }

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(colorSpace, (__bridge CFArrayRef)self.colors, locations.data());
    CGColorSpaceRelease(colorSpace);

    CGFloat boundsWidth = self.bounds.size.width;
    CGFloat boundsHeight = self.bounds.size.height;

    CGPoint center = CGPointMake(self.bounds.origin.x + boundsWidth * self.startPoint.x,
                                 self.bounds.origin.y + boundsHeight * self.startPoint.y);
    CGPoint edge = CGPointMake(self.bounds.origin.x + boundsWidth * self.endPoint.x,
                               self.bounds.origin.y + boundsHeight * self.endPoint.y);
    CGFloat radius = hypotf(center.x - edge.x, center.y - edge.y);

    CGContextSaveGState(ctx);

    if (self.ratio != 1.0) {
      // Negate Y because CG uses Y-up but gradient points use Y-down.
      CGFloat angle = atan2(-(edge.y - center.y), edge.x - center.x);
      CGContextTranslateCTM(ctx, center.x, center.y);
      CGContextRotateCTM(ctx, -angle);
      CGContextScaleCTM(ctx, 1.0, self.ratio);
      CGContextRotateCTM(ctx, angle);
      CGContextTranslateCTM(ctx, -center.x, -center.y);
    }

    CGContextDrawRadialGradient(ctx, gradient, center, 0, center, radius, kCGGradientDrawsAfterEndLocation);

    CGContextRestoreGState(ctx);
    CGGradientRelease(gradient);
  }
}

- (void)setColors:(NSArray *)colors
{
  if (_colors == colors || [_colors isEqualToArray:colors]) {
    return;
  }

  _colors = colors;

  [self setNeedsDisplay];
}

- (void)setLocations:(NSArray<NSNumber *> *)locations
{
  if (_locations == locations || [_locations isEqualToArray:locations]) {
    return;
  }

  _locations = locations;

  [self setNeedsDisplay];
}

- (void)setStartPoint:(CGPoint)startPoint
{
  if (CGPointEqualToPoint(_startPoint, startPoint)) {
    return;
  }

  _startPoint = startPoint;

  [self setNeedsDisplay];
}

- (void)setEndPoint:(CGPoint)endPoint
{
  if (CGPointEqualToPoint(_endPoint, endPoint)) {
    return;
  }

  _endPoint = endPoint;

  [self setNeedsDisplay];
}

- (void)setRatio:(CGFloat)ratio
{
  if (_ratio == ratio) {
    return;
  }

  _ratio = ratio;

  [self setNeedsDisplay];
}

@end
