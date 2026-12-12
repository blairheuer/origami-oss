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

typedef void (^DEWirelessReceiverConnectionRequestLocalBroadcasterMatchHandler)(
  DEIdentifier broadcasterPatchIdentifier);
typedef void (^DEWirelessReceiverConnectionRequestGlobalBroadcasterMatchHandler)(NSString *broadcasterPatchName,
                                                                                 DETypeInfo *broadcasterPatchTypeInfo);
typedef void (^DEWirelessReceiverConnectionRequestNoneMatchHandler)(NSString *noBroadcasterName);

D_FINAL_CLASS
@interface DEWirelessReceiverConnectionRequest : NSObject <NSCopying>

+ (instancetype)globalBroadcasterWithBroadcasterPatchName:(NSString *)broadcasterPatchName
                                 broadcasterPatchTypeInfo:(DETypeInfo *)broadcasterPatchTypeInfo
  NS_SWIFT_NAME(globalBroadcaster(broadcasterPatchName:broadcasterPatchTypeInfo:));
+ (instancetype)localBroadcasterWithBroadcasterPatchIdentifier:(DEIdentifier)broadcasterPatchIdentifier
  NS_SWIFT_NAME(localBroadcaster(broadcasterPatchIdentifier:));
+ (instancetype)noneWithNoBroadcasterName:(NSString *)noBroadcasterName NS_SWIFT_NAME(none(noBroadcasterName:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchLocalBroadcaster:(nullable NS_NOESCAPE DEWirelessReceiverConnectionRequestLocalBroadcasterMatchHandler)
                                localBroadcasterMatchHandler
            globalBroadcaster:(nullable NS_NOESCAPE DEWirelessReceiverConnectionRequestGlobalBroadcasterMatchHandler)
                                globalBroadcasterMatchHandler
                         none:(nullable NS_NOESCAPE DEWirelessReceiverConnectionRequestNoneMatchHandler)noneMatchHandler
  NS_SWIFT_NAME(match(localBroadcaster:globalBroadcaster:none:));

@end

NS_ASSUME_NONNULL_END
