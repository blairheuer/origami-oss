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

#import "DESnappingGuide.h"

@implementation DESnappingGuide

- (instancetype)initWithLayer:(DEIdentifier)layerId axis:(DECanvasGuideAxis)axis tolerance:(CGFloat)tolerance
{
  self = [super init];
  if (self) {
    _layer = layerId;
    _axis = axis;
    _tolerance = tolerance;
  }
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DESnappingGuide class]] && [self isEqualToGuide:object];
}

- (BOOL)isEqualToGuide:(DESnappingGuide *)other
{
  return other && _layer == other->_layer && _axis == other->_axis && _tolerance == other->_tolerance;
}

@end

@implementation DEEdgeSnappingGuide

- (instancetype)initWithLayer:(DEIdentifier)layerId
                         axis:(DECanvasGuideAxis)axis
                    tolerance:(CGFloat)tolerance
           coordinateToSnapTo:(CGFloat)coordinateToSnapTo
{
  self = [super initWithLayer:layerId axis:axis tolerance:tolerance];
  if (self) {
    _coordinateToSnapTo = coordinateToSnapTo;
  }
  return self;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p #%llu axis:%@ coord:%.1lf>",
                                    self.class,
                                    self,
                                    self.layer,
                                    self.axis == DECanvasGuideAxisHorizontal ? @"horiz" : @"vertical",
                                    self.coordinateToSnapTo];
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DEEdgeSnappingGuide class]] && [self isEqualToGuide:object];
}

- (BOOL)isEqualToGuide:(DEEdgeSnappingGuide *)other
{
  return other && [super isEqualToGuide:other] && _coordinateToSnapTo == other->_coordinateToSnapTo;
}

@end

@implementation DEDimensionSnappingGuide

- (instancetype)initWithLayer:(DEIdentifier)layerId
                         axis:(DECanvasGuideAxis)axis
                    tolerance:(CGFloat)tolerance
            dimensionToSnapTo:(CGFloat)dimensionToSnapTo
                minCoordinate:(CGFloat)minCoordinate
                maxCoordinate:(CGFloat)maxCoordinate
                        value:(diamond::engine::Dimension)value
{
  self = [super initWithLayer:layerId axis:axis tolerance:tolerance];
  if (self) {
    _dimensionToSnapTo = dimensionToSnapTo;
    _minCoordinate = minCoordinate;
    _maxCoordinate = maxCoordinate;
    _value = value;
  }
  return self;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p #%llu axis:%@ dimension:%.1lf min:%.1lf max:%.1lf>",
                                    self.class,
                                    self,
                                    self.layer,
                                    self.axis == DECanvasGuideAxisHorizontal ? @"horiz" : @"vertical",
                                    self.dimensionToSnapTo,
                                    self.minCoordinate,
                                    self.maxCoordinate];
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DEDimensionSnappingGuide class]] && [self isEqualToGuide:object];
}

- (BOOL)isEqualToGuide:(DEDimensionSnappingGuide *)other
{
  return other && [super isEqualToGuide:other] && _dimensionToSnapTo == other->_dimensionToSnapTo &&
    _minCoordinate == other->_minCoordinate && _maxCoordinate == other->_maxCoordinate && _value == other->_value;
}

- (instancetype)withMinCoordinate:(CGFloat)minCoordinate maxCoordinate:(CGFloat)maxCoordinate
{
  return [[DEDimensionSnappingGuide alloc] initWithLayer:self.layer
                                                    axis:self.axis
                                               tolerance:self.tolerance
                                       dimensionToSnapTo:_dimensionToSnapTo
                                           minCoordinate:minCoordinate
                                           maxCoordinate:maxCoordinate
                                                   value:_value];
}

@end
