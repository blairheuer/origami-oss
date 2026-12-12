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

#import "DEContainerGlobalVariableState.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEContainerGlobalVariableState

- (instancetype)initWithAvailableGlobalWirelessBroadcasters:
  (NSArray<DEWirelessReceiverOrigin *> *)availableGlobalWirelessBroadcasters
{
  DEReportMustFixIfNil(availableGlobalWirelessBroadcasters,
                       @"Expected `availableGlobalWirelessBroadcasters` to be non-nil");
  self = [super init];
  if (self) {
    _availableGlobalWirelessBroadcasters = [availableGlobalWirelessBroadcasters copy];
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
  if (![object isKindOfClass:[DEContainerGlobalVariableState class]]) {
    return NO;
  }
  DEContainerGlobalVariableState *other = object;
  return DEModelObjectsEqual(_availableGlobalWirelessBroadcasters, other->_availableGlobalWirelessBroadcasters);
}

- (NSUInteger)hash
{
  return DEModelHashCombine(0, _availableGlobalWirelessBroadcasters.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t availableGlobalWirelessBroadcasters: %@; \n",
                                    [super description],
                                    _availableGlobalWirelessBroadcasters];
}

@end

NS_ASSUME_NONNULL_END
