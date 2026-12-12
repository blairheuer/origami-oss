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

#import "DEGlobalVariableTarget.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEGlobalVariableTarget

- (instancetype)initWithPatchIdentifier:(DEIdentifier)patchIdentifier portIdentifier:(DEIdentifier)portIdentifier
{
  self = [super init];
  if (self) {
    _patchIdentifier = patchIdentifier;
    _portIdentifier = portIdentifier;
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
  if (![object isKindOfClass:[DEGlobalVariableTarget class]]) {
    return NO;
  }
  DEGlobalVariableTarget *other = object;
  return _patchIdentifier == other->_patchIdentifier && _portIdentifier == other->_portIdentifier;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_patchIdentifier));
  return DEModelHashCombine(hash, DEModelHashUInt64(_portIdentifier));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t patchIdentifier: %llu; \n\t portIdentifier: %llu; \n",
                                    [super description],
                                    static_cast<unsigned long long>(_patchIdentifier),
                                    static_cast<unsigned long long>(_portIdentifier)];
}

@end

NS_ASSUME_NONNULL_END
