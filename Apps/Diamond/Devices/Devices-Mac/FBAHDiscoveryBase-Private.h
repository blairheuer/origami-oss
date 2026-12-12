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

#import <Devices/FBAHDefines.h>
#import <peertalk/PTChannel.h>

@interface FBAHDiscoveryBase () <PTChannelDelegate>

@property (atomic, readonly) dispatch_queue_t consistencyQueue;
// Defaults to main queue
@property (atomic, readonly) dispatch_queue_t callbackQueue;

- (void)addDevices:(NSSet *)devices;
- (void)removeDevices:(NSSet *)devices;
- (void)updateDevices:(NSSet *)devices;

- (void)startDiscoveringDevices NS_REQUIRES_SUPER;
- (void)stopDiscoveringDevices NS_REQUIRES_SUPER;

- (FBAHDevice *)deviceForDiscoveryData:(id)identifier;

- (id<FBAHChannel>)existingChannelForDeviceIdentifier:(NSString *)identifier;

- (void)addConnectedChannel:(id<FBAHChannel>)channel forDevice:(FBAHDevice *)device;

@property (nonatomic, readwrite, assign) FBAHDiscoveryStatus status;

// Abstract methods
// Implement these in your subclass

// Do not store the connection here. For use by the base class to connect to devices.
- (void)_requestConnect:(FBAHDevice *)device
                 onPort:(uint32_t)remotePort
              onConnect:(void (^)(id<FBAHChannel>, NSError *))didConnect;

@end
