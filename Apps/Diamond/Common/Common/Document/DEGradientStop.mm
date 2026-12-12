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

#import "DEGradientStop.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEGradientStop

- (instancetype)initWithPosition:(CGFloat)position
                             red:(CGFloat)red
                           green:(CGFloat)green
                            blue:(CGFloat)blue
                           alpha:(CGFloat)alpha
{
  self = [super init];
  if (self) {
    _position = position;
    _red = red;
    _green = green;
    _blue = blue;
    _alpha = alpha;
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
  if (![object isKindOfClass:[DEGradientStop class]]) {
    return NO;
  }
  DEGradientStop *other = object;
  return _position == other->_position && _red == other->_red && _green == other->_green && _blue == other->_blue &&
    _alpha == other->_alpha;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashCGFloat(_position));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_red));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_green));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_blue));
  return DEModelHashCombine(hash, DEModelHashCGFloat(_alpha));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t position: %f; \n\t red: %f; \n\t green: %f; \n\t blue: %f; \n\t alpha: %f; \n",
                     [super description],
                     _position,
                     _red,
                     _green,
                     _blue,
                     _alpha];
}

@end

NS_ASSUME_NONNULL_END
