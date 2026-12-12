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

#import <Devices/FBAHDevice.h>

@protocol FBAHDiscoveryDelegate;
@protocol FBAHChannel;

typedef NS_ENUM(NSUInteger, FBAHDiscoveryStatus) {
  FBAHDiscoveryStatusUnknown,
  FBAHDiscoveryStatusStopped,
  FBAHDiscoveryStatusRunning,
  FBAHDiscoveryStatusFailed,
};

@protocol FBAHDiscovery <NSObject>

@property (atomic, weak) id<FBAHDiscoveryDelegate> delegate;

@property (nonatomic, readonly, strong) NSString *discoveryName;

- (NSString *)nameForUnnamedDevice;

- (void)startDiscoveringDevices;
- (void)stopDiscoveringDevices;

- (void)connectDevice:(FBAHDevice *)device
            onConnect:(void (^)(id<FBAHChannel>))didConnect
         onDisconnect:(void (^)(id<FBAHChannel> channel, NSError *))disconnect;

@property (nonatomic, readonly, assign) FBAHDiscoveryStatus status;

@end

@protocol FBAHDiscoveryDelegate <NSObject>

- (void)discovery:(id<FBAHDiscovery>)discovery updatedStatus:(FBAHDiscoveryStatus)status;
- (void)discovery:(id<FBAHDiscovery>)discovery discoveredDevice:(FBAHDevice *)device;
- (void)discovery:(id<FBAHDiscovery>)discovery updatedDevice:(FBAHDevice *)device staleDevice:(FBAHDevice *)staleDevice;
- (void)discovery:(id<FBAHDiscovery>)discovery lostDevice:(FBAHDevice *)device;
- (void)discovery:(id<FBAHDiscovery>)discovery
  viewerAppForegroundedForDevice:(FBAHDevice *)device
                         channel:(id<FBAHChannel>)channel;

@end
