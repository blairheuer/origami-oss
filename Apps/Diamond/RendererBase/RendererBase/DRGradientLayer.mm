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

#import "DRGradientLayer.h"

#import <Common/DRColor+MainColorSpace.h>
#import <Utils/DSetterDefines.h>

#import "DRCALayerReuseKey.h"
#import "DRRadialGradientLayer.h"

using namespace diamond::engine;

@interface DRCAGradientLayer : CAGradientLayer <DRCALayerStorageProtocol>
@end

@implementation DRCAGradientLayer

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

+ (id<CAAction>)defaultActionForKey:(NSString *)event
{
  return (id)[NSNull null];
}

@end

@implementation DRGradientLayer {
  DRRadialGradientLayer *_radialLayer;
  DRCAGradientLayer *_linearLayer;
  CAShapeLayer *_maskLayer;
  CGFloat _ratio;
}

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

  self.delegate = (id<CALayerDelegate>)self.class;

  _colors = @[];
  _locations = @[];
  _startPoint = CGPointZero;
  _endPoint = CGPointZero;
  _ratio = 1.0;

  return self;
}

- (void)setType:(diamond::engine::GradientType)type
{
  DSetterReturnIfSameValue(_type, type);

  // When the type changes, clear out the layers, so we will rebuild
  [_linearLayer removeFromSuperlayer];
  _linearLayer = nil;
  [_radialLayer removeFromSuperlayer];
  _radialLayer = nil;

  _type = type;
  [self setNeedsLayout];
}

- (void)setColors:(NSArray<DRColor *> *)colors
{
  DSetterReturnIfEqualObjects(_colors, colors);
  _colors = [colors copy];
  [self setNeedsLayout];
}

- (void)setLocations:(NSArray<NSNumber *> *)locations
{
  DSetterReturnIfEqualObjects(_locations, locations);
  _locations = locations;
  [self setNeedsLayout];
}

- (void)setStartPoint:(CGPoint)startPoint
{
  if (CGPointEqualToPoint(_startPoint, startPoint)) {
    return;
  }
  _startPoint = startPoint;
  [self setNeedsLayout];
}

- (void)setEndPoint:(CGPoint)endPoint
{
  if (CGPointEqualToPoint(_endPoint, endPoint)) {
    return;
  }
  _endPoint = endPoint;
  [self setNeedsLayout];
}

- (void)setRatio:(CGFloat)ratio
{
  if (_ratio == ratio) {
    return;
  }
  _ratio = ratio;
  [self setNeedsLayout];
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  CAGradientLayer *currentLayer = [self _currentGradientLayer];
  [self _updateGradientLayerProperties:currentLayer];

  currentLayer.frame = self.bounds;
}

- (CAGradientLayer *)_currentGradientLayer
{
  // Grab the current layer based on the type, making sure it exists.
  switch (_type) {
    case diamond::engine::GradientType::LINEAR: {
      if (_linearLayer == nil) {
        _linearLayer = [DRCAGradientLayer new];
        [self addSublayer:_linearLayer];
      }
      return _linearLayer;
    }

    case diamond::engine::GradientType::RADIAL: {
      if (_radialLayer == nil) {
        _radialLayer = [DRRadialGradientLayer new];
        [self addSublayer:_radialLayer];
      }
      return (CAGradientLayer *)_radialLayer;
    }

    default:
      return nil;
  }
}

- (void)_updateGradientLayerProperties:(CAGradientLayer *)layer
{
  // Set properties on it, so they are up to date.
  layer.locations = _locations;
  layer.colors = _colors;
  layer.startPoint = _startPoint;
  layer.endPoint = _endPoint;

  // Radial layer also needs contents scale and ratio applied.
  if (layer == (CAGradientLayer *)_radialLayer) {
    layer.contentsScale = self.contentsScale;
    _radialLayer.ratio = _ratio;
  }
}

- (void)configureWithGradientColor:(const GradientColor &)gradientColor
{
  self.type = gradientColor.type == GradientColorType::RADIAL ? GradientType::RADIAL : GradientType::LINEAR;

  NSMutableArray *colors = [NSMutableArray arrayWithCapacity:gradientColor.gradientStops.size()];
  NSMutableArray<NSNumber *> *locations = [NSMutableArray arrayWithCapacity:gradientColor.gradientStops.size()];

  for (const auto &stop : gradientColor.gradientStops) {
    DRColor *color = [DRColor colorWithMainColorSpaceRed:stop.color.x
                                                   green:stop.color.y
                                                    blue:stop.color.z
                                                   alpha:stop.color.w];
    [colors addObject:(__bridge id)color.CGColor];
    [locations addObject:@(stop.position)];
  }

  self.colors = colors;
  self.locations = locations;
  self.startPoint = CGPointMake(gradientColor.getStartPosition().x, gradientColor.getStartPosition().y);
  self.endPoint = CGPointMake(gradientColor.getEndPosition().x, gradientColor.getEndPosition().y);
  self.ratio = gradientColor.ratio;
}

- (void)configureWithGradientColor:(const GradientColor &)gradientColor maskPath:(CGPathRef)maskPath
{
  [self configureWithGradientColor:gradientColor];

  if (!_maskLayer) {
    _maskLayer = [CAShapeLayer layer];
  }
  _maskLayer.path = maskPath;
  self.mask = _maskLayer;
}

@end
