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

#import "DEGlobalBroadcasterToReceiversState.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEGlobalBroadcasterToReceiversState

- (instancetype)
  initWithGlobalBroadcasterToProxyPorts:
    (NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *)globalBroadcasterToProxyPorts
        globalBroadcasterToAllReceivers:
          (NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *)globalBroadcasterToAllReceivers
{
  DEReportMustFixIfNil(globalBroadcasterToProxyPorts, @"Expected `globalBroadcasterToProxyPorts` to be non-nil");
  DEReportMustFixIfNil(globalBroadcasterToAllReceivers, @"Expected `globalBroadcasterToAllReceivers` to be non-nil");
  self = [super init];
  if (self) {
    _globalBroadcasterToProxyPorts = [globalBroadcasterToProxyPorts copy];
    _globalBroadcasterToAllReceivers = [globalBroadcasterToAllReceivers copy];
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
  if (![object isKindOfClass:[DEGlobalBroadcasterToReceiversState class]]) {
    return NO;
  }
  DEGlobalBroadcasterToReceiversState *other = object;
  return DEModelObjectsEqual(_globalBroadcasterToProxyPorts, other->_globalBroadcasterToProxyPorts) &&
    DEModelObjectsEqual(_globalBroadcasterToAllReceivers, other->_globalBroadcasterToAllReceivers);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _globalBroadcasterToProxyPorts.hash);
  return DEModelHashCombine(hash, _globalBroadcasterToAllReceivers.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t globalBroadcasterToProxyPorts: %@; \n\t globalBroadcasterToAllReceivers: %@; \n",
                     [super description],
                     _globalBroadcasterToProxyPorts,
                     _globalBroadcasterToAllReceivers];
}

@end

NS_ASSUME_NONNULL_END
