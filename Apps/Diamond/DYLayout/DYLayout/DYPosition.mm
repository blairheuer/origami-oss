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

#import "DYPosition.h"

#import "DYUtils.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DYPositionType) {
  DYPositionTypeRelative = 1,
  DYPositionTypeAbsolute,
};

@implementation DYPosition {
  DYPositionType _type;
}

+ (instancetype)Relative
{
  static DYPosition *position = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    position = [[self alloc] init];
    position->_type = DYPositionTypeRelative;
    position->_x = 0.;
    position->_y = 0.;
    position->_anchor = CGPointZero;
  });

  return position;
}

+ (instancetype)Zero
{
  static DYPosition *position = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    position = [[self alloc] init];
    position->_type = DYPositionTypeAbsolute;
    position->_x = 0.;
    position->_y = 0.;
    position->_anchor = CGPointZero;
  });

  return position;
}

- (instancetype)initWithX:(DYFloat)x Y:(DYFloat)y anchor:(CGPoint)anchor
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _type = DYPositionTypeAbsolute;
  _x = x;
  _y = y;
  _anchor = anchor;

  return self;
}

+ (instancetype)X:(DYFloat)x Y:(DYFloat)y anchor:(CGPoint)anchor
{
  return [[self.class alloc] initWithX:x Y:y anchor:anchor];
}

+ (instancetype)X:(DYFloat)x Y:(DYFloat)y
{
  return [self.class X:x Y:y anchor:CGPointZero];
}

+ (instancetype)X:(DYFloat)x Y:(DYFloat)y alignment:(DYAlignment)alignment
{
  return [self.class X:x Y:y anchor:anchorPointFromAlignment(alignment)];
}

+ (instancetype)fromCGPoint:(CGPoint)point
{
  return [self.class X:point.x Y:point.y anchor:CGPointZero];
}

- (BOOL)isRelative
{
  return (_type == DYPositionTypeRelative);
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToPosition:object];
}

- (BOOL)isEqualToPosition:(DYPosition *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_type == other->_type) && (DYFloatEquals(_x, other->_x)) && (DYFloatEquals(_y, other->_y)) &&
    (CGPointEqualToPoint(_anchor, other->_anchor));
}

@end

NS_ASSUME_NONNULL_END
