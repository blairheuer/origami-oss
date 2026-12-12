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

#import "DEViewerOwner.h"

typedef struct {
  NSString *fileType;
} DERemoteCompositionInfo;

@class DEDeviceInfo;
@class FBAHDevice;
@protocol FBAHDiscovery;
@protocol DEViewerOwner;
@protocol DERemoteViewersObserver;
@interface DERemoteViewersManager : NSObject

+ (instancetype)sharedInstance;

@property (nonatomic, readonly, strong) NSArray<FBAHDevice *> *allDevices;

@property (nonatomic, readonly, strong) NSArray<id<FBAHDiscovery>> *discoveryServices;

// When you make a device the desired device for a document, it forces any other document using that device to give it up
- (nullable FBAHDevice *)desiredDeviceForViewerOwner:(id<DEViewerOwner>)owner;
- (void)setDesiredDevice:(FBAHDevice *)device forViewerOwner:(id<DEViewerOwner>)owner documentID:(NSString *)documentID;

- (void)sendCompositionFileWrapper:(NSFileWrapper *)wrapper
               withCompositionInfo:(DERemoteCompositionInfo)compositionInfo
                          toDevice:(FBAHDevice *)device
                        completion:(void (^)(NSError *))completion;

// Sends the given embedded font files to a device that is being mirrored, so the
// Viewer can register them with CoreText. Live mirroring streams render state
// rather than the bundle, so embedded fonts must be pushed explicitly.
- (void)sendFonts:(NSArray<NSURL *> *)fontFileURLs toDevice:(FBAHDevice *)device;

- (void)addObserver:(id<DERemoteViewersObserver>)observer;
- (void)removeObserver:(id<DERemoteViewersObserver>)observer;

- (void)updateDeviceInfo:(DEDeviceInfo *)deviceInfo;

- (void)disconnectDeviceChannel:(FBAHDevice *)device fromCurrentOwner:(id<DEViewerOwner>)currentOwner;

@end

@protocol DERemoteViewersObserver <NSObject>

// Devices or their statuses changed
- (void)remoteViewersManager:(DERemoteViewersManager *)manager remoteDevicesChanged:(NSArray *)allDevices;

- (void)remoteViewersManagerOwnersChanged:(DERemoteViewersManager *)manager;

- (void)remoteViewersManager:(DERemoteViewersManager *)manager didConnectToDevice:(FBAHDevice *)device;

- (void)remoteViewersManager:(DERemoteViewersManager *)manager remoteDeviceAvailable:(FBAHDevice *)device;

- (void)remoteViewersManagerDiscoveryServicesChanged:(DERemoteViewersManager *)manager;

@end
