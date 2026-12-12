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

#import "DEPortRankModel.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPortRankModel

- (instancetype)initWithPatchIdentifier:(DEIdentifier)patchIdentifier
                          patchPosition:(CGPoint)patchPosition
                              portIndex:(NSUInteger)portIndex
{
  self = [super init];
  if (self) {
    _patchIdentifier = patchIdentifier;
    _patchPosition = patchPosition;
    _portIndex = portIndex;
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
  if (![object isKindOfClass:[DEPortRankModel class]]) {
    return NO;
  }
  DEPortRankModel *other = object;
  return _patchIdentifier == other->_patchIdentifier && CGPointEqualToPoint(_patchPosition, other->_patchPosition) &&
    _portIndex == other->_portIndex;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_patchIdentifier));
  hash = DEModelHashCombine(hash, DEModelHashPoint(_patchPosition));
  return DEModelHashCombine(hash, _portIndex);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t patchIdentifier: %llu; \n\t patchPosition: {%g, %g}; \n\t portIndex: %tu; \n",
                     [super description],
                     static_cast<unsigned long long>(_patchIdentifier),
                     static_cast<double>(_patchPosition.x),
                     static_cast<double>(_patchPosition.y),
                     _portIndex];
}

@end

NS_ASSUME_NONNULL_END
