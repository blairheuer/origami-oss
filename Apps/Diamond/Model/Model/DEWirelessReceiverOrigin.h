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

#import <Model/DEIdentifier.h>
#import <Model/DETypeInfo.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEWirelessReceiverOriginLocalBroadcasterMatchHandler)(NSString *broadcasterPatchName,
                                                                     DEIdentifier broadcasterPatchIdentifier);
typedef void (^DEWirelessReceiverOriginGlobalBroadcasterMatchHandler)(NSString *broadcasterPatchName,
                                                                      DETypeInfo *broadcasterPatchTypeInfo,
                                                                      NSString *container);
typedef void (^DEWirelessReceiverOriginExposedPortMatchHandler)(NSString *portName,
                                                                DETypeInfo *portTypeInfo,
                                                                NSString *container);

D_FINAL_CLASS
@interface DEWirelessReceiverOrigin : NSObject <NSCopying>

+ (instancetype)exposedPortWithPortName:(NSString *)portName
                           portTypeInfo:(DETypeInfo *)portTypeInfo
                              container:(NSString *)container
  NS_SWIFT_NAME(exposedPort(portName:portTypeInfo:container:));

+ (instancetype)globalBroadcasterWithBroadcasterPatchName:(NSString *)broadcasterPatchName
                                 broadcasterPatchTypeInfo:(DETypeInfo *)broadcasterPatchTypeInfo
                                                container:(NSString *)container
  NS_SWIFT_NAME(globalBroadcaster(broadcasterPatchName:broadcasterPatchTypeInfo:container:));

+ (instancetype)localBroadcasterWithBroadcasterPatchName:(NSString *)broadcasterPatchName
                              broadcasterPatchIdentifier:(DEIdentifier)broadcasterPatchIdentifier
  NS_SWIFT_NAME(localBroadcaster(broadcasterPatchName:broadcasterPatchIdentifier:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchLocalBroadcaster:
          (nullable NS_NOESCAPE DEWirelessReceiverOriginLocalBroadcasterMatchHandler)localBroadcasterMatchHandler
            globalBroadcaster:
              (nullable NS_NOESCAPE DEWirelessReceiverOriginGlobalBroadcasterMatchHandler)globalBroadcasterMatchHandler
                  exposedPort:
                    (nullable NS_NOESCAPE DEWirelessReceiverOriginExposedPortMatchHandler)exposedPortMatchHandler
  NS_SWIFT_NAME(match(localBroadcaster:globalBroadcaster:exposedPort:));

@end

NS_ASSUME_NONNULL_END
