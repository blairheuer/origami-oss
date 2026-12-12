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

#import "DEGradientColor.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEGradientColor

- (instancetype)initWithType:(NSString *)type
                       stops:(NSArray<DEGradientStop *> *)stops
              startPositionX:(CGFloat)startPositionX
              startPositionY:(CGFloat)startPositionY
                endPositionX:(CGFloat)endPositionX
                endPositionY:(CGFloat)endPositionY
                       ratio:(CGFloat)ratio
{
  self = [super init];
  if (self) {
    _type = [type copy];
    _stops = [stops copy];
    _startPositionX = startPositionX;
    _startPositionY = startPositionY;
    _endPositionX = endPositionX;
    _endPositionY = endPositionY;
    _ratio = ratio;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEGradientColor class]]) {
    return NO;
  }
  DEGradientColor *other = object;
  return DEModelObjectsEqual(_type, other->_type) && DEModelObjectsEqual(_stops, other->_stops) &&
    _startPositionX == other->_startPositionX && _startPositionY == other->_startPositionY &&
    _endPositionX == other->_endPositionX && _endPositionY == other->_endPositionY && _ratio == other->_ratio;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _type.hash);
  hash = DEModelHashCombine(hash, _stops.hash);
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_startPositionX));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_startPositionY));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_endPositionX));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_endPositionY));
  return DEModelHashCombine(hash, DEModelHashCGFloat(_ratio));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t type: %@; \n\t stops: %@; \n\t startPositionX: %f; \n\t startPositionY: %f; \n\t endPositionX: %f; \n\t endPositionY: %f; \n\t ratio: %f; \n",
      [super description],
      _type,
      _stops,
      _startPositionX,
      _startPositionY,
      _endPositionX,
      _endPositionY,
      _ratio];
}

@end

NS_ASSUME_NONNULL_END
