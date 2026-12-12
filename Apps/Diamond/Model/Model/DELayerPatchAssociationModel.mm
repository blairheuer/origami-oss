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

#import "DELayerPatchAssociationModel.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerPatchAssociationModel

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                            portId:(DEIdentifier)portId
                              type:(DELayerPatchAssociationType)type
{
  self = [super init];
  if (self) {
    _identifier = identifier;
    _portId = portId;
    _type = type;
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
  if (![object isKindOfClass:[DELayerPatchAssociationModel class]]) {
    return NO;
  }
  DELayerPatchAssociationModel *other = object;
  return _identifier == other->_identifier && _portId == other->_portId && _type == other->_type;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_identifier));
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_portId));
  return DEModelHashCombine(hash, static_cast<NSUInteger>(_type));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t identifier: %llu; \n\t portId: %llu; \n\t type: %tu; \n",
                                    [super description],
                                    static_cast<unsigned long long>(_identifier),
                                    static_cast<unsigned long long>(_portId),
                                    static_cast<NSUInteger>(_type)];
}

@end

NS_ASSUME_NONNULL_END
