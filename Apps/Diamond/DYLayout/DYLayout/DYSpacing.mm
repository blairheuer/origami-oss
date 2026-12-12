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

#import "DYSpacing.h"

#import "DYUtils.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DYSpacingType) {
  DYSpacingTypeFixed = 1,
  DYSpacingTypeBetween,
  DYSpacingTypeEvenly,
};

@implementation DYSpacing {
  DYSpacingType _type;
  DYFloat _value;
}

+ (instancetype)Zero
{
  static DYSpacing *spacing = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    spacing = [[self alloc] init];
    spacing->_type = DYSpacingTypeFixed;
    spacing->_value = 0.;
  });

  return spacing;
}

+ (instancetype)Evenly
{
  static DYSpacing *spacing = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    spacing = [[self alloc] init];
    spacing->_type = DYSpacingTypeEvenly;
    spacing->_value = 0.;
  });

  return spacing;
}

+ (instancetype)Between
{
  static DYSpacing *spacing = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    spacing = [[self alloc] init];
    spacing->_type = DYSpacingTypeBetween;
    spacing->_value = 0.;
  });

  return spacing;
}

- (instancetype)initFixed:(DYFloat)x
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _type = DYSpacingTypeFixed;
  _value = x;

  return self;
}

+ (instancetype)Fixed:(DYFloat)x
{
  return [[self.class alloc] initFixed:x];
}

- (nullable NSNumber *)value
{
  if (_type == DYSpacingTypeFixed) {
    return @(_value);
  }

  return nil;
}

- (BOOL)isEvenly
{
  return (_type == DYSpacingTypeEvenly);
}

- (BOOL)isBetween
{
  return (_type == DYSpacingTypeBetween);
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToSpacing:object];
}

- (BOOL)isEqualToSpacing:(DYSpacing *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_type == other->_type) && (DYFloatEquals(_value, other->_value));
}

@end

NS_ASSUME_NONNULL_END
