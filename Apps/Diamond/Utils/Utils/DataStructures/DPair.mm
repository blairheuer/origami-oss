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

#import "DPair.h"

#import <ModelSupport/DEModelHash.h>

@implementation DPair {
  NSUInteger _hash;
}

+ (instancetype)newWithFirst:(id)first second:(id)second
{
  return [[self alloc] initWithFirst:first second:second];
}

- (instancetype)initWithFirst:(id)first second:(id)second
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _first = first;
  _second = second;
  _hash = DEModelHashCombine([_first hash], [_second hash]);
  return self;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (!object) {
    return NO;
  }
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[self class]]) {
    return NO;
  }
  DPair *other = (DPair *)object;
  return ((_first == other->_first || [_first isEqual:other->_first]) &&
          (_second == other->_second || [_second isEqual:other->_second]));
}

- (NSUInteger)hash
{
  return _hash;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - first: %@ second: %@", [super description], _first, _second];
}

@end
