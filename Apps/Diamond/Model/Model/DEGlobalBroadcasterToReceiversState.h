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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEWirelessReceiver;
@class DEWirelessReceiverOrigin;

D_FINAL_CLASS
@interface DEGlobalBroadcasterToReceiversState : NSObject <NSCopying>

@property (nonatomic, readonly, copy)
  NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *globalBroadcasterToProxyPorts;
@property (nonatomic, readonly, copy)
  NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *globalBroadcasterToAllReceivers;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)
  initWithGlobalBroadcasterToProxyPorts:
    (NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *)globalBroadcasterToProxyPorts
        globalBroadcasterToAllReceivers:
          (NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *)globalBroadcasterToAllReceivers
  NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
