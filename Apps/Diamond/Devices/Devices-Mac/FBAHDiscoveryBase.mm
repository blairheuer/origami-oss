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

#import "FBAHDiscoveryBase.h"
#import "FBAHDiscoveryBase-Private.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Devices/FBAHDevice.h>
#import <Devices/FBAHDeviceInfo+JSON.h>
#import <Devices/FBAHPeertalkChannel.h>
#import <Devices/FBAHPeertalkPrivate.h>
#import <Log/DLog.h>
#import <Utils/DSetterDefines.h>
#import <diamond/LiveSocket/FBAHConstant.h>

static const NSTimeInterval kDEReconnectTime = 1.0;

static const NSTimeInterval kDEDevicePingInterval = 5.0;

@implementation FBAHDiscoveryBase {
  // All long-lived mirroring channels.
  NSMutableArray *_channels;
  NSMapTable *_onDisconnectForChannels;

  NSMutableSet<NSString *> *_devicesScheduledForReconnect;

  // Short lived channels just query info about a device
  NSMutableArray *_deviceInfoChannels;
  BOOL _waitingToPingDevices;
}

@synthesize delegate = _delegate;

- (instancetype)init
{
  return [self initWithRemotePortNumber:0];
}

- (instancetype)initWithRemotePortNumber:(uint32_t)portNumber
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _remotePortNumber = portNumber;

  _discoveredDevices = [NSSet set];

  _channels = [NSMutableArray array];
  _deviceInfoChannels = [NSMutableArray array];

  _devicesScheduledForReconnect = [NSMutableSet set];

  _onDisconnectForChannels = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsWeakMemory
                                                   valueOptions:NSPointerFunctionsStrongMemory];

  _consistencyQueue = dispatch_queue_create("com.facebook.FBAHDiscoveryBase", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_consistencyQueue);

  _callbackQueue = dispatch_get_main_queue();

  return self;
}

- (NSString *)discoveryName
{
  DEReportMustFix(@"Must override this method");
  return nil;
}

- (NSString *)nameForUnnamedDevice
{
  DEReportMustFix(@"Must override this method");
  return nil;
}

- (NSTimeInterval)devicePingInterval
{
  return kDEDevicePingInterval;
}

- (void)startDiscoveringDevices
{
  dispatch_async(self.consistencyQueue, ^{
    [self _enqueueNextDevicePing];
  });
}

- (void)stopDiscoveringDevices
{
  // Need to clear out any devices we discovered.
  if (self.discoveredDevices.count) {
    auto __weak weakSelf = self;
    dispatch_async(_consistencyQueue, ^{
      if (auto strongSelf = weakSelf) {
        [strongSelf removeDevices:strongSelf.discoveredDevices];
      }
    });
  }
}

- (void)setStatus:(FBAHDiscoveryStatus)status
{
  DSetterReturnIfSameValue(_status, status);

  _status = status;

  auto __weak weakSelf = self;
  dispatch_async(_callbackQueue, ^{
    if (auto strongSelf = weakSelf) {
      [strongSelf.delegate discovery:strongSelf updatedStatus:status];
    }
  });
}

- (void)_requestConnect:(FBAHDevice *)device
                 onPort:(uint32_t)remotePort
              onConnect:(void (^)(id<FBAHChannel>, NSError *))didConnect
{
  DEReportMustFix(@"Must override this method");
}

- (FBAHDevice *)deviceForDiscoveryData:(id)identifier
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  for (FBAHDevice *d in _discoveredDevices) {
    if ([d.discoveryData isEqual:identifier]) {
      return d;
    }
  }
  return nil;
}

- (void)updateInfo:(FBAHDeviceInfo *)deviceInfo status:(FBAHDeviceStatus)status forDevice:(FBAHDevice *)device
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  DLogVerbose(@"Device with status (%@) checked in: %@.", NSStringFromFBAHDeviceStatus(status), device.discoveryData);

  FBAHDevice *updatedDevice = [FBAHDevice deviceWithIdentifier:device.deviceIdentifier
                                                    deviceInfo:deviceInfo
                                                     discovery:device.discovery
                                                  deviceStatus:status
                                                 discoveryData:device.discoveryData];

  [self updateDevices:[NSSet setWithArray:@[ updatedDevice ]]];
}

- (void)updateDevices:(NSSet *)devices
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Keep a map of deviceIdentifiers to the previous versions of the devices, so we can pass them to the
  // delegate method, so delegates can compare the current and previous device for changes.
  NSMutableDictionary *staleDevices = [NSMutableDictionary dictionaryWithCapacity:devices.count];

  NSMutableSet *updatedDiscoveredDevices = [_discoveredDevices mutableCopy];
  for (FBAHDevice *updatedDevice in devices) {
    // Find the device, replace with updated version based on the equality of the discoveryData
    for (FBAHDevice *existing in _discoveredDevices) {
      if ([existing.deviceIdentifier isEqualToString:updatedDevice.deviceIdentifier]) {
        [updatedDiscoveredDevices removeObject:existing];
        [updatedDiscoveredDevices addObject:updatedDevice];

        staleDevices[updatedDevice.deviceIdentifier] = existing;

        break;
      }
    }
  }

  if ([_discoveredDevices isEqualToSet:updatedDiscoveredDevices]) {
    return;
  }

  _discoveredDevices = [updatedDiscoveredDevices copy];

  __weak id<FBAHDiscoveryDelegate> delegate = self.delegate;
  dispatch_async(_callbackQueue, ^{
    for (FBAHDevice *updatedDevice in devices) {
      [delegate discovery:self updatedDevice:updatedDevice staleDevice:staleDevices[updatedDevice.deviceIdentifier]];
    }
  });
}

- (void)viewerAppForegroundedForDevice:(FBAHDevice *)device channel:(id<FBAHChannel>)channel
{
  [self.delegate discovery:self viewerAppForegroundedForDevice:device channel:channel];
}

- (void)addDevices:(NSSet *)devices
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  _discoveredDevices = [_discoveredDevices setByAddingObjectsFromSet:devices];

  __weak id<FBAHDiscoveryDelegate> delegate = self.delegate;
  dispatch_async(_callbackQueue, ^{
    for (FBAHDevice *device in devices) {
      [delegate discovery:self discoveredDevice:device];
    }
  });
}

- (void)removeDevices:(NSSet *)devices
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  NSMutableSet *ms = [_discoveredDevices mutableCopy];
  [ms minusSet:devices];
  _discoveredDevices = [ms copy];

  __weak id<FBAHDiscoveryDelegate> delegate = self.delegate;
  dispatch_async(_callbackQueue, ^{
    for (FBAHDevice *device in devices) {
      [delegate discovery:self lostDevice:device];
    }
  });
}

#pragma mark - Device Data Queries

- (void)_enqueueNextDevicePing
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  if (_waitingToPingDevices) {
    return;
  }

  _waitingToPingDevices = YES;
  auto __weak weakSelf = self;
  dispatch_after(
    dispatch_time(DISPATCH_TIME_NOW, (int64_t)([self devicePingInterval] * NSEC_PER_SEC)), _consistencyQueue, ^{
      [weakSelf pingDevicesNow];
    });
}

- (void)pingDevicesNow
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  _waitingToPingDevices = NO;

  if (_discoveredDevices.count > 0) {
    DLogVerbose(@"Pinging devices");
  }

  // Ask all devices to report in about their device info and status
  for (FBAHDevice *device in _discoveredDevices) {
    // Check if this device is already connected
    id<FBAHChannel> channelForDevice = [self existingChannelForDeviceIdentifier:device.deviceIdentifier];

    void (^handleConnectedDeviceBlock)(id<FBAHChannel>) = ^(id<FBAHChannel> channel) {
      // Request info for the device
      [channel sendFrameOfType:diamond::FBAHFrameTypeInfoRequestMessage
                           tag:0
                   withPayload:nil
                      callback:^(NSError *error) {
                        if (error) {
                          DECReportMustFix(@"Error attempting to request device info. %@", error);
                        } else {
                          DCLogVerbose(@"Sent request for device info to: %@", device.discoveryData);
                        }
                      }];
    };

    if (channelForDevice) {
      handleConnectedDeviceBlock(channelForDevice);
      continue;
    }

    // Attempt to connect to this device
    [self _doConnectDevice:device
                 onConnect:handleConnectedDeviceBlock
              onDisconnect:^(id<FBAHChannel> channel, NSError *error) {
                DCLogVerbose(@"Device was disconnected");
              }];
  }

  [self _enqueueNextDevicePing];
}

#pragma mark - Channels

- (void)setDisconnect:(void (^)(id<FBAHChannel> channel, NSError *))disconnectBlock
           forChannel:(id<FBAHChannel>)ahChannel
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  if (disconnectBlock) {
    [self->_onDisconnectForChannels setObject:disconnectBlock forKey:ahChannel];
  }
}

- (void)addConnectedChannel:(id<FBAHChannel>)ahChannel forDevice:(FBAHDevice *)device
{
  [_channels addObject:ahChannel];
}

- (id<FBAHChannel>)existingChannelForDeviceIdentifier:(NSString *)identifier
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  for (id<FBAHChannel> chan in _channels) {
    if ([chan.device.deviceIdentifier isEqualToString:identifier]) {
      return chan;
    }
  }
  return nil;
}

#pragma mark - Connect

- (void)_doConnectDevice:(FBAHDevice *)device
               onConnect:(void (^)(id<FBAHChannel>))didConnect
            onDisconnect:(void (^)(id<FBAHChannel> channel, NSError *))disconnect
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  dispatch_queue_t callbackQueue = self.callbackQueue;
  dispatch_queue_t consistencyQueue = self.consistencyQueue;
  uint32_t remotePort = self.remotePortNumber;
  auto __weak weakSelf = self;

  // Do we already have a channel for this device?
  id<FBAHChannel> ahChannel = [self existingChannelForDeviceIdentifier:device.deviceIdentifier];
  if (ahChannel) {
    [self setDisconnect:disconnect forChannel:ahChannel];
    dispatch_async(callbackQueue, ^{
      didConnect(ahChannel);
    });
  } else {
    // This is a real device connection, so add it to the list of connected channels afterwards
    [self _requestConnect:device
                   onPort:remotePort
                onConnect:^(id<FBAHChannel> channel, NSError *error) {
                  FBAHDiscoveryBase *strongSelf = weakSelf;
                  if (!strongSelf) {
                    return;
                  }

                  DCLogVerbose(@"Attempting to connect device: %@", device);

                  if (channel) {
                    [strongSelf addConnectedChannel:channel forDevice:device];
                    [strongSelf setDisconnect:disconnect forChannel:ahChannel];
                    dispatch_async(callbackQueue, ^{
                      didConnect(channel);
                    });
                  } else {
                    if ([strongSelf->_devicesScheduledForReconnect containsObject:device.deviceIdentifier]) {
                      DCLogVerbose(@"Connection failed; retry already scheduled: %@", error);
                      return; // There is already a retry scheduled. Don't schedule another one
                    }
                    [strongSelf->_devicesScheduledForReconnect addObject:device.deviceIdentifier];

                    // This can be noisy because it is used for the simulator which will fail when not running.
                    DCLogVerbose(@"Connection failed; retrying: %@", error);

                    // Enqueue reconnect if there is an error in connection
                    dispatch_after(
                      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDEReconnectTime * NSEC_PER_SEC)), consistencyQueue, ^{
                        [weakSelf _tryDeviceReconnect:device onConnect:didConnect onDisconnect:disconnect];
                      });
                  }
                }];
  }
}

- (void)_tryDeviceReconnect:(FBAHDevice *)device
                  onConnect:(void (^)(id<FBAHChannel>))didConnect
               onDisconnect:(void (^)(id<FBAHChannel> channel, NSError *))disconnect
{
  [_devicesScheduledForReconnect removeObject:device.deviceIdentifier];

  // If this device has disappeared, stop trying to connect to it.
  if (![_discoveredDevices containsObject:device]) {
    DCLogVerbose(@"No longer retrying connection to device: %@", device);
    return;
  }

  [self _doConnectDevice:device onConnect:didConnect onDisconnect:disconnect];
}

- (void)connectDevice:(FBAHDevice *)device
            onConnect:(void (^)(id<FBAHChannel>))didConnect
         onDisconnect:(void (^)(id<FBAHChannel> channel, NSError *))disconnect
{
  auto __weak weakSelf = self;
  dispatch_async(self.consistencyQueue, ^{
    [weakSelf _doConnectDevice:device onConnect:didConnect onDisconnect:disconnect];
  });
}

+ (NSDictionary *)decodeDeviceInfo:(NSData *)data
{
  NSError *jsonError;
  NSDictionary *jsonDict = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
  if (!jsonDict) {
    DEReportMustFix(@"Couldn't deserialize JSON from device: %@", jsonError);
  }

  return jsonDict;
}

- (void)updateInfoOnMarkedQueue:(FBAHDeviceInfo *)deviceInfo
                         status:(FBAHDeviceStatus)status
                      forDevice:(FBAHDevice *)device
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    [strongSelf updateInfo:deviceInfo status:status forDevice:device];
  });
}

- (void)receivedMessageOnMarkedQueueType:(uint32_t)type
                                     tag:(uint32_t)tag
                                    data:(std::unique_ptr<folly::IOBuf>)data
                                 channel:(id<FBAHChannel>)channel
{
  __block std::unique_ptr<folly::IOBuf> localDataCopy(std::move(data));
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    dispatch_async(strongSelf->_callbackQueue, ^{
      for (id<FBAHChannelReceiver> receiver in [channel receiversForFrameType:type]) {
        [receiver channel:channel
          receivedMessage:type
                      tag:tag
                     data:(unsigned char *)localDataCopy->data()
                   length:localDataCopy->length()];
      }
    });
  });
}

#pragma mark - PTChannelDelegate

- (void)ioFrameChannel:(PTChannel *)ptChannel
  didReceiveFrameOfType:(uint32_t)type
                    tag:(uint32_t)tag
                payload:(PTData *)payload
{
  // Find the AHChannel
  FBAHPeertalkChannel *channel = ptChannel.ahChannel;

  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    if (type == diamond::FBAHFrameTypeInfoRequestMessage) {
      NSDictionary *deviceInfo =
        [strongSelf.class decodeDeviceInfo:[NSData dataWithContentsOfDispatchData:payload.dispatchData]];

      [strongSelf updateInfo:[FBAHDeviceInfo fromJSONDictionary:deviceInfo]
                      status:FBAHDeviceStatusAvailable
                   forDevice:channel.device];
    } else {
      // Send to the AHChannel's delegate
      dispatch_async(strongSelf->_callbackQueue, ^{
        for (id<FBAHChannelReceiver> receiver in [channel receiversForFrameType:type]) {
          [receiver channel:channel
            receivedMessage:type
                        tag:tag
                       data:static_cast<unsigned char *>(payload.data)
                     length:payload.length];
        }
      });
    }
  });
}

- (void)ioFrameChannel:(PTChannel *)channel didEndWithError:(NSError *)error
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    FBAHPeertalkChannel *ahChannel = channel.ahChannel;
    channel.ahChannel = nil;

    [weakSelf _disconnectChannel:ahChannel withError:error];
  });
}

- (void)channelDidEnd:(id<FBAHChannel>)channel
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _disconnectChannel:channel withError:nil];
  });
}

- (void)_disconnectChannel:(id<FBAHChannel>)channel withError:(NSError *)error
{
  void (^onDisconnect)(id<FBAHChannel> channel, NSError *) = [_onDisconnectForChannels objectForKey:channel];
  [_onDisconnectForChannels removeObjectForKey:channel];

  if (onDisconnect) {
    dispatch_async(_callbackQueue, ^{
      onDisconnect(channel, error);
    });

    onDisconnect = nil;
  }

  [_channels removeObject:channel];
  [_deviceInfoChannels removeObject:channel];

  if (channel != nil) {
    FBAHDevice *const device = channel.device;
    [self updateInfoOnMarkedQueue:device.deviceInfo status:FBAHDeviceStatusUnknown forDevice:device];
  }
}

@end
