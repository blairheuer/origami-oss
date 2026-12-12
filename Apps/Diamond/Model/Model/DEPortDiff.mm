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

#import "DEPortDiff.h"

#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPortDiff

+ (nullable instancetype)diffChangesFromPort:(DEPortModel *)oldPort toPort:(DEPortModel *)newPort
{
  DEPortDiff *diff = [[self alloc] init];
  if (!diff) {
    return nil;
  }

  // Ports are the same, there's no diff.
  if ([oldPort isEqual:newPort]) {
    return nil;
  }

  diff->_oldPort = oldPort;
  diff->_updatedPort = newPort;

  diff->_nameChanged = ![oldPort.name isEqualToString:newPort.name];

  diff->_typeChanged = ![oldPort.typeInfo isEqual:newPort.typeInfo];

  return diff;
}

- (BOOL)didAnythingChange
{
  return YES;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPortDiff class]]) {
    return NO;
  }

  return [self isEqualToPortDiff:object];
}

- (BOOL)isEqualToPortDiff:(DEPortDiff *)other
{
  return other && (_updatedPort == other->_updatedPort || [_updatedPort isEqual:other->_updatedPort]) &&
    (_oldPort == other->_oldPort || [_oldPort isEqual:other->_oldPort]);
}

- (NSUInteger)hash
{
  return _oldPort.hash ^ _updatedPort.hash;
}

- (instancetype)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

@end

NS_ASSUME_NONNULL_END
