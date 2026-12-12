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

#import <Devices/FBAHDiscovery.h>
#import <Utils/DDefines.h>
#import <folly/io/IOBuf.h>

@class FBAHDeviceInfo;

@interface FBAHDiscoveryBase : NSObject <FBAHDiscovery>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRemotePortNumber:(uint32_t)portNumber NS_DESIGNATED_INITIALIZER;

- (void)updateInfoOnMarkedQueue:(FBAHDeviceInfo *)deviceInfo
                         status:(FBAHDeviceStatus)status
                      forDevice:(FBAHDevice *)device;

- (void)receivedMessageOnMarkedQueueType:(uint32_t)type
                                     tag:(uint32_t)tag
                                    data:(std::unique_ptr<folly::IOBuf>)data
                                 channel:(id<FBAHChannel>)channel;

- (void)channelDidEnd:(id<FBAHChannel>)channel;

- (void)viewerAppForegroundedForDevice:(FBAHDevice *)device channel:(id<FBAHChannel>)channel;

@property (atomic, readonly) uint32_t remotePortNumber;

@property (atomic, readonly, copy) NSSet<FBAHDevice *> *discoveredDevices;

- (NSTimeInterval)devicePingInterval;

@end
