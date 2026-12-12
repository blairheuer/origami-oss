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

#import "DEConnectionModel.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEConnectionModel

- (instancetype)initWithFromPort:(DEIdentifier)fromPort
                       fromPatch:(DEIdentifier)fromPatch
                          toPort:(DEIdentifier)toPort
                         toPatch:(DEIdentifier)toPatch
{
  self = [super init];
  if (self) {
    _fromPort = fromPort;
    _fromPatch = fromPatch;
    _toPort = toPort;
    _toPatch = toPatch;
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
  if (![object isKindOfClass:[DEConnectionModel class]]) {
    return NO;
  }
  DEConnectionModel *other = object;
  return _fromPort == other->_fromPort && _fromPatch == other->_fromPatch && _toPort == other->_toPort &&
    _toPatch == other->_toPatch;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_fromPort));
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_fromPatch));
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_toPort));
  return DEModelHashCombine(hash, DEModelHashUInt64(_toPatch));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t fromPort: %llu; \n\t fromPatch: %llu; \n\t toPort: %llu; \n\t toPatch: %llu; \n",
                     [super description],
                     static_cast<unsigned long long>(_fromPort),
                     static_cast<unsigned long long>(_fromPatch),
                     static_cast<unsigned long long>(_toPort),
                     static_cast<unsigned long long>(_toPatch)];
}

@end

NS_ASSUME_NONNULL_END
