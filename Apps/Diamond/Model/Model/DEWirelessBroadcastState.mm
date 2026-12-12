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

#import "DEWirelessBroadcastState.h"

#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEPatchModel+Classifications.h"
#import "DEPatchModel+Search.h"

@implementation DEWirelessBroadcastState

+ (instancetype)stateWithLocalBroadcasterPatches:(NSArray<DEWirelessReceiverOrigin *> *)localBroadcasterPatches
                        globalBroadcasterPatches:(NSArray<DEWirelessReceiverOrigin *> *)globalBroadcasterPatches
                        receiverToBroadcasterMap:
                          (NSDictionary<NSNumber *, DEWirelessReceiverOrigin *> *)receiverToBroadcasterMap
{
  DEWirelessBroadcastState *state = [[self alloc] init];
  if (!state) {
    return nil;
  }

  state->_localBroadcasterPatches = [localBroadcasterPatches copy];
  state->_globalBroadcasterPatches = [globalBroadcasterPatches copy];
  state->_receiverToBroadcasterMap = [receiverToBroadcasterMap copy];

  return state;
}

- (DEWirelessReceiverOrigin *)broadcasterForNewReceiver
{
  return [_localBroadcasterPatches.reverseObjectEnumerator.allObjects
    de_firstObjectPassingTest:^BOOL(DEWirelessReceiverOrigin *patch, NSUInteger idx, BOOL *stop) {
      __block NSString *broadcasterName = @"";
      [patch
        matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
          broadcasterName = broadcasterPatchName;
        }
            globalBroadcaster:nil
                  exposedPort:nil];
      return broadcasterName.length > 0 && ![broadcasterName isEqualToString:defaultPatchTitle];
    }];
}

- (DEWirelessReceiverOrigin *)receiverOriginForReceiverPatch:(DEIdentifier)receiver
{
  return _receiverToBroadcasterMap[@(receiver)];
}

- (DEWirelessReceiverOrigin *)broadcasterForReceiver:(DEIdentifier)receiver
{
  return _receiverToBroadcasterMap[@(receiver)];
}

- (NSString *)titleForReceiverOrigin:(DEWirelessReceiverOrigin *)origin
{
  __block NSString *name = @"";
  [origin
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      name = broadcasterPatchName;
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      name = broadcasterPatchName;
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      name = portName;
    }];

  return name;
}

+ (DEPortModel *)broadcasterPort:(DEPatchInstance *)broadcaster
{
  return [broadcaster wirelessBroadcasterPort];
}

+ (DEPortModel *)receiverPort:(DEPatchInstance *)receiver
{
  return [receiver findInputPortWithTag:DEWirelessPortTagInput];
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _localBroadcasterPatches.hash ^ _receiverToBroadcasterMap.hash;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }

  return [object isKindOfClass:DEWirelessBroadcastState.class] && [self isEqualToWirelessBroadcastState:object];
}

- (BOOL)isEqualToWirelessBroadcastState:(DEWirelessBroadcastState *)other
{
  if (other == self) {
    return YES;
  }

  return other &&
    (_localBroadcasterPatches == other->_localBroadcasterPatches ||
     [_localBroadcasterPatches isEqualToArray:other->_localBroadcasterPatches]) &&
    (_globalBroadcasterPatches == other->_globalBroadcasterPatches ||
     [_globalBroadcasterPatches isEqualToArray:other->_globalBroadcasterPatches]) &&
    (_receiverToBroadcasterMap == other->_receiverToBroadcasterMap ||
     [_receiverToBroadcasterMap isEqualToDictionary:other->_receiverToBroadcasterMap]);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p broadcasters:%lu connectedReceivers:%lu>",
                                    self.class,
                                    self,
                                    (unsigned long)_localBroadcasterPatches.count,
                                    (unsigned long)_receiverToBroadcasterMap.count];
}

@end
