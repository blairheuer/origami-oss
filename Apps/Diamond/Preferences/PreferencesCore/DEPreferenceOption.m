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

#import "DEPreferenceOption.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPreferenceOption

- (instancetype)initWithName:(NSString *)name value:(id)value
{
  self = [super init];
  if (self) {
    _name = [name copy];
    _value = [value copy];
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
  if (![object isKindOfClass:[DEPreferenceOption class]]) {
    return NO;
  }
  DEPreferenceOption *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_value, other->_value);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  return DEModelHashCombine(hash, [_value hash]);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t name: %@; \n\t value: %@; \n", [super description], _name, _value];
}

@end

NS_ASSUME_NONNULL_END
