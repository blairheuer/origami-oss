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

#import "FBAHiOSUSBDiscovery.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <peertalk/PTChannel.h>
#import <peertalk/PTUSBHub.h>

#import "FBAHDiscoveryBase-Private.h"
#import "FBAHPeertalkChannel.h"

@interface FBAHiOSUSBDiscovery () <PTChannelDelegate>
@end

@implementation FBAHiOSUSBDiscovery {
  PTUSBHub *_hub;
  dispatch_queue_t _listenQueue;
}

- (NSString *)discoveryName
{
  return @"iOS USB";
}

- (void)startDiscoveringDevices
{
  if (!_listenQueue) {
    _listenQueue = dispatch_queue_create("com.facebook.FBAHiOSUSBDiscovery", DISPATCH_QUEUE_SERIAL);
  }

  if (!_hub) {
    _hub = [PTUSBHub new];

    auto __weak weakSelf = self;
    [_hub listenOnQueue:_listenQueue
      onStart:^(NSError *error) {
        if (error && !(error.domain == NSPOSIXErrorDomain && (error.code == ECONNREFUSED || error.code == ETIMEDOUT))) {
          // NSPOSIXErrorDomain ECONNREFUSED and ETIMEDOUT are expected states at some point so we are not logging
          DECReportMustFix(@"Peertalk iOS device discovery unable to start: %@", error);
        }
        if (auto strongSelf = weakSelf) {
          if (error != nil) {
            strongSelf.status = FBAHDiscoveryStatusFailed;
          } else {
            strongSelf.status = FBAHDiscoveryStatusRunning;
          }
        }
      }
      onEnd:^(NSError *error) {
        if (error) {
          DECReportMustFix(@"Peertalk iOS device discovery ended with failure: %@", error);
        }
        if (auto strongSelf = weakSelf) {
          strongSelf.status = FBAHDiscoveryStatusStopped;
        }
      }];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_deviceAttached:)
                                                 name:PTUSBDeviceDidAttachNotification
                                               object:_hub];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_deviceDetached:)
                                                 name:PTUSBDeviceDidDetachNotification
                                               object:_hub];
  }

  [super startDiscoveringDevices];
}

- (void)stopDiscoveringDevices
{
  // TODO(8420888): We need to decide if we need to stop discovering and implement if required

  if (_hub) {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    _hub = nil;
  }

  self.status = FBAHDiscoveryStatusStopped;

  [super stopDiscoveringDevices];
}

- (NSString *)nameForUnnamedDevice
{
  return NSLocalizedString(
    @"iOS Device",
    @"Name in device picker list when there is an iOS device connected but we don't know it's name or model");
}

- (void)_deviceAttached:(NSNotification *)note
{
  auto __weak weakSelf = self;
  dispatch_async(self.consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    NSString *deviceID = [note.userInfo valueForKeyPath:@"DeviceID"];
    NSString *serialNumber = [note.userInfo valueForKeyPath:@"Properties.SerialNumber"];

    DCLogInfo(@"usbmuxd device attached: ID=%@, SERIAL=%@", deviceID, serialNumber);

    FBAHDevice *device = [FBAHDevice deviceWithIdentifier:serialNumber
                                               deviceInfo:nil
                                                discovery:strongSelf
                                             deviceStatus:FBAHDeviceStatusUnknown
                                            discoveryData:deviceID];

    [strongSelf addDevices:[NSSet setWithObject:device]];
  });
}

- (void)_deviceDetached:(NSNotification *)note
{
  auto __weak weakSelf = self;
  dispatch_async(self.consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    NSString *deviceID = [note.userInfo valueForKeyPath:@"DeviceID"];

    DCLogInfo(@"usbmuxd device detached: ID=%@", deviceID);

    FBAHDevice *device = [strongSelf deviceForDiscoveryData:deviceID];
    if (!device) {
      // If someone attaches and detaches a device very quickly, we'll get a detach without an attach and thus
      // have no device here to remove, which will cause a crash below, so just return.
      DCLogWarn(@"Unable to find record of device being removed; likely removed faster than attach could be recorded.");
      return;
    }

    [strongSelf removeDevices:[NSSet setWithObject:device]];
  });
}

- (void)_requestConnect:(FBAHDevice *)device
                 onPort:(uint32_t)remotePort
              onConnect:(void (^)(id<FBAHChannel>, NSError *))didConnect
{
  DEReportMustFixIfNotOnMarkedQueue(self.consistencyQueue);

  dispatch_queue_t consistencyQueue = self.consistencyQueue;

  PTChannel *ptChannel = [PTChannel channelWithDelegate:self];
  FBAHPeertalkChannel *ahChannel = [[FBAHPeertalkChannel alloc] initWithPeertalkChannel:ptChannel device:device];

  [ptChannel connectToPort:remotePort
                overUSBHub:_hub
                  deviceID:(NSNumber *)device.discoveryData
                  callback:^(NSError *error) {
                    dispatch_async(consistencyQueue, ^{
                      didConnect(error ? nil : ahChannel, error);
                    });
                  }];
}

@end
