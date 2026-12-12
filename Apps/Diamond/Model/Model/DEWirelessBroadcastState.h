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
#import <Model/DEWirelessReceiverOrigin.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchInstance;
@class DEPortModel;

/**
 Provides information about wireless broadcasters as well as vending information about what's hooked up wirelessly.
 */
@interface DEWirelessBroadcastState : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSArray<DEWirelessReceiverOrigin *> *localBroadcasterPatches;
@property (nonatomic, readonly, copy) NSArray<DEWirelessReceiverOrigin *> *globalBroadcasterPatches;

/**
 Maps a wireless receiver patch ID to an object identifying where the value comes from
 */
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DEWirelessReceiverOrigin *> *receiverToBroadcasterMap;

/**
 Creates a new broadcaster state info model.

 @param localBroadcasterPatches Broadcasters that are only available in the current scope
 @param receiverToBroadcasterMap A map of receiver patch ID to an object identifying where this receiver gets its value from
 @return A new broadcaster state model
 */
+ (instancetype)stateWithLocalBroadcasterPatches:(NSArray<DEWirelessReceiverOrigin *> *)localBroadcasterPatches
                        globalBroadcasterPatches:(NSArray<DEWirelessReceiverOrigin *> *)globalBroadcasterPatches
                        receiverToBroadcasterMap:
                          (NSDictionary<NSNumber *, DEWirelessReceiverOrigin *> *)receiverToBroadcasterMap;

/**
 Gets the receiver origin for the given receiver patch. This can return nil if the receiver ID is not mapped in the wireless broadcast state

 @param receiver The patchID of the wireless receiver
 @return A wireless receiver origin object, or nil if the receiver is not found
 */
- (nullable DEWirelessReceiverOrigin *)receiverOriginForReceiverPatch:(DEIdentifier)receiver;

#pragma mark - Local broadcaster specific methods

/**
 This returns the last added local broadcaster

 @return A DEWirelessReceiverOrigin that this receiver can be connected to
 */
- (DEWirelessReceiverOrigin *)broadcasterForNewReceiver;

/**
 This returns the local broadcaster that's setting the value for the specified receiver. If the receiver isn't
 listening to a local broadcaster then this will return nil

 @param receiver The identifier of the receiver patch
 @return A DEWirelessReceiverOrigin that this receiver is connected to
 */
- (nullable DEWirelessReceiverOrigin *)broadcasterForReceiver:(DEIdentifier)receiver;

/**
 Resolves the title of the receivers origin.

 @param origin The origin to resolve
 @return The title of the item connected to the receiver
 */
- (NSString *)titleForReceiverOrigin:(DEWirelessReceiverOrigin *)origin;

/**
 Returns the port that receivers should be connected to, given a broadcaster patch model

 @param broadcaster The broadcaster patch model
 @return The port model to connect a receiver to.
 */
+ (DEPortModel *)broadcasterPort:(DEPatchInstance *)broadcaster;

/**
 Returns the port that should be connected to for a wireless receiver

 @param receiver The receiver to connect to
 @return The port model to connect to from the broadcaster
 */
+ (DEPortModel *)receiverPort:(DEPatchInstance *)receiver;

#pragma mark - Equality

- (BOOL)isEqualToWirelessBroadcastState:(DEWirelessBroadcastState *)other;

@end

NS_ASSUME_NONNULL_END
