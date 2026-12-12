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

#import "DYSize.h"

#import <Foundation/Foundation.h>

#import "DYUtils.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Dimension Type

typedef NS_ENUM(NSUInteger, DYDimensionType) {
  DYDimensionTypeFixed = 1,
  DYDimensionTypeAuto,
  DYDimensionTypeGrow,
  DYDimensionTypePercentage,
};

@implementation DYDimension {
  DYDimensionType _type;
  DYFloat _value;
  NSNumber *_minValue;
  NSNumber *_maxValue;
}

+ (instancetype)Grow
{
  static DYDimension *dimension = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    dimension = [[self alloc] init];
    dimension->_type = DYDimensionTypeGrow;
    dimension->_value = 0.;
  });

  return dimension;
}

+ (instancetype)Auto
{
  static DYDimension *dimension = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    dimension = [[self alloc] init];
    dimension->_type = DYDimensionTypeAuto;
    dimension->_value = 0.;
  });

  return dimension;
}

+ (instancetype)Zero
{
  static DYDimension *dimension = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    dimension = [[self alloc] init];
    dimension->_type = DYDimensionTypeFixed;
    dimension->_value = 0.;
  });

  return dimension;
}

- (instancetype)initFixed:(DYFloat)v
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _type = DYDimensionTypeFixed;
  _value = v;

  return self;
}

+ (instancetype)Fixed:(DYFloat)x
{
  return [[self.class alloc] initFixed:x];
}

- (instancetype)initPercentage:(DYFloat)v
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _type = DYDimensionTypePercentage;
  _value = v;

  return self;
}

+ (instancetype)Percentage:(DYFloat)x
{
  return [[self.class alloc] initPercentage:x];
}

- (instancetype)withMinValue:(DYFloat)value
{
  DYDimension *dimension = [self copy];
  dimension->_minValue = @(value);
  return dimension;
}

- (instancetype)withMaxValue:(DYFloat)value
{
  DYDimension *dimension = [self copy];
  dimension->_maxValue = @(value);
  return dimension;
}

- (nullable NSNumber *)value
{
  if (_type == DYDimensionTypePercentage || _type == DYDimensionTypeFixed) {
    return @(_value);
  }

  return nil;
}

- (nullable NSNumber *)percentage
{
  if (_type == DYDimensionTypePercentage) {
    return @(_value);
  }

  return nil;
}

- (nullable NSNumber *)minValue
{
  return _minValue;
}

- (nullable NSNumber *)maxValue
{
  return _maxValue;
}

- (BOOL)isAuto
{
  return (_type == DYDimensionTypeAuto);
}

- (BOOL)isGrow
{
  return (_type == DYDimensionTypeGrow);
}

- (BOOL)isFixed
{
  return (_type == DYDimensionTypeFixed);
}

- (BOOL)isPercentage
{
  return (_type == DYDimensionTypePercentage);
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToDimension:object];
}

- (BOOL)isEqualToDimension:(DYDimension *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_type == other->_type) && (DYFloatEquals(_value, other->_value)) &&
    (_minValue == other->_minValue || [_minValue isEqual:other.minValue]) &&
    (_maxValue == other->_maxValue || [_maxValue isEqual:other.maxValue]);
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  DYDimension *copy = [DYDimension new];
  copy->_type = self->_type;
  copy->_value = self->_value;
  copy->_minValue = [self->_minValue copy];
  copy->_maxValue = [self->_maxValue copy];
  return copy;
}

@end

#pragma mark - Size Type

@implementation DYSize

- (instancetype)initWithW:(DYDimension *)w H:(DYDimension *)h
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _width = w;
  _height = h;

  return self;
}

+ (instancetype)Zero
{
  static DYSize *size = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    size = [[self alloc] init];
    size->_width = DYDimension.Zero;
    size->_height = DYDimension.Zero;
  });

  return size;
}

+ (instancetype)W:(DYDimension *)w H:(DYDimension *)h
{
  return [[self.class alloc] initWithW:w H:h];
}

+ (instancetype)Same:(DYDimension *)same
{
  return [self.class W:same H:same];
}

+ (instancetype)fromCGSize:(CGSize)size
{
  return [self.class W:[DYDimension Fixed:size.width] H:[DYDimension Fixed:size.height]];
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToSize:object];
}

- (BOOL)isEqualToSize:(DYSize *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_width == other->_width || [_width isEqual:other->_width]) &&
    (_height == other->_height || [_height isEqual:other->_height]);
}

@end

NS_ASSUME_NONNULL_END
