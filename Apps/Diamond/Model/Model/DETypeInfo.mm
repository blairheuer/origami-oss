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

#import "DETypeInfo.h"

#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>
#import <Utils/type_utils.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETypeInfo

- (instancetype)initWithType:(DEValueType)type
                     subtype:(DEValueSubtype)subtype
                maximumValue:(nullable DEValue *)maximumValue
                minimumValue:(nullable DEValue *)minimumValue
           autoSentinelValue:(nullable DEValue *)autoSentinelValue
            dependencyVector:(const std::vector<uint8_t> &)dependencyVec
{
  if ((self = [super init])) {
    _type = type;
    _subtype = subtype;
    _maximumValue = [maximumValue copy];
    _minimumValue = [minimumValue copy];
    _autoSentinelValue = [autoSentinelValue copy];
    _dependencyVector = dependencyVec;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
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
  DETypeInfo *other = static_cast<DETypeInfo *>(object);
  return (_type == other->_type && _dependencyVector == other->_dependencyVector &&
          DEValueSubtypesAreEqual(_subtype, other->_subtype) &&
          (_maximumValue == other->_maximumValue || [_maximumValue isEqual:other->_maximumValue]) &&
          (_minimumValue == other->_minimumValue || [_minimumValue isEqual:other->_minimumValue]) &&
          (_autoSentinelValue == other->_autoSentinelValue || [_autoSentinelValue isEqual:other->_autoSentinelValue]));
}

static NSUInteger _hashVector(const std::vector<uint8_t> &vector)
{
  NSUInteger hash = 0;
  std::hash<uint8_t> hashFn;
  for (uint8_t v : vector) {
    hash ^= hashFn(v);
  }
  return hash;
}

- (NSUInteger)hash
{
  NSUInteger hash = static_cast<NSUInteger>(_type);
  hash = DEModelHashCombine(hash, _subtype.raw);
  hash = DEModelHashCombine(hash, _hashVector(_dependencyVector));
  hash = DEModelHashCombine(hash, _maximumValue.hash);
  hash = DEModelHashCombine(hash, _minimumValue.hash);
  return DEModelHashCombine(hash, _autoSentinelValue.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ -"
                                     " type: %@"
                                     " min: %@"
                                     " max: %@"
                                     " autoSentinel: %@"
                                     " dependencyVec: %@",
                                    [super description],
                                    NSStringFromDEValueType(_type, _subtype),
                                    _minimumValue,
                                    _maximumValue,
                                    _autoSentinelValue,
                                    diamond::types::stringFromDependencyVector(_dependencyVector)];
}

@end

NS_ASSUME_NONNULL_END
