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

#import "FBAHiOSSimulatorDiscovery.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Devices/FBAHDeviceInfo.h>
#import <Devices/FBAHDeviceInfoBuilder.h>
#import <Devices/FBAHDiscoveryBase-Private.h>
#import <Devices/FBAHPeertalkChannel.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <diamond/LiveSocket/FBAHConstant.h>
#import <peertalk/PTChannel.h>

static CGSize FBAHSizeFromJSONArray(NSArray *a)
{
  CGSize sz;
  sz.width = a.count > 0 ? [a[0] doubleValue] : 0.0;
  sz.height = a.count > 1 ? [a[1] doubleValue] : 0.0;
  return sz;
}

@interface FBAHiOSSimulatorDiscovery ()
@property (nonatomic, readonly, strong) FBAHDevice *simulatorDevice;
@end

@implementation FBAHiOSSimulatorDiscovery
@synthesize delegate = _delegate;

using namespace diamond;

- (instancetype)initWithLocalPortNumber:(uint32_t)portNumber
{
  return [super initWithRemotePortNumber:portNumber];
}

- (NSString *)discoveryName
{
  return @"iOS Simulator";
}

- (NSString *)nameForUnnamedDevice
{
  return NSLocalizedString(
    @"iOS Simulator",
    @"Name in device picker list when there is an iOS simulator available but we don't know it's name or model");
}

- (FBAHDevice *)simulatorDevice
{
  static FBAHDevice *simulatorDevice = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    // Hide the device until it's known ok
    simulatorDevice = [FBAHDevice deviceWithIdentifier:@"ios-simulator-local"
                                            deviceInfo:nil
                                             discovery:self
                                          deviceStatus:FBAHDeviceStatusOffline
                                         discoveryData:@"ios-simulator-local"];
  });
  return simulatorDevice;
}

- (void)startDiscoveringDevices
{
  self.status = FBAHDiscoveryStatusRunning;

  NSSet<FBAHDevice *> *devices = [NSSet setWithObject:self.simulatorDevice];

  auto __weak weakSelf = self;
  dispatch_async(self.consistencyQueue, ^{
    [weakSelf addDevices:devices];
  });

  [super startDiscoveringDevices];
}

- (void)stopDiscoveringDevices
{
  self.status = FBAHDiscoveryStatusStopped;

  NSSet<FBAHDevice *> *devices = [NSSet setWithObject:self.simulatorDevice];

  auto __weak weakSelf = self;
  dispatch_async(self.consistencyQueue, ^{
    [weakSelf removeDevices:devices];
  });

  [super stopDiscoveringDevices];
}

+ (NSString *)simulatorModelFromScreenHeight:(CGFloat)screenHeight
{
  if (screenHeight == 736) {
    return @"iPhone 6 Plus Simulator";
  } else if (screenHeight == 667) {
    return @"iPhone 6 Simulator";
  } else if (screenHeight == 568) {
    return @"iPhone 5S Simulator";
  } else if (screenHeight == 480) {
    return @"iPhone 4S Simulator";
  } else {
    return @"iPhone Simulator";
  }
}

// @override
- (void)updateInfo:(FBAHDeviceInfo *)deviceInfo status:(FBAHDeviceStatus)status forDevice:(FBAHDevice *)device
{
  DEReportMustFixIfNotOnMarkedQueue(self.consistencyQueue);

  DLogVerbose(@"Device with status (%@) checked in: %@.", NSStringFromFBAHDeviceStatus(status), device.discoveryData);

  // Try to map back from screenSize and other info back into proper device types, name, etc

  CGSize screenSize = FBAHSizeFromJSONArray(deviceInfo.screenSize);
  if (!CGSizeEqualToSize(screenSize, CGSizeZero)) {
    NSString *modelName = [self.class simulatorModelFromScreenHeight:screenSize.height];
    deviceInfo = [[[[FBAHDeviceInfoBuilder deviceInfoFromExistingDeviceInfo:deviceInfo] withName:modelName]
      withModelName:modelName] build];
  }

  FBAHDevice *updatedDevice = [FBAHDevice deviceWithIdentifier:device.deviceIdentifier
                                                    deviceInfo:deviceInfo
                                                     discovery:device.discovery
                                                  deviceStatus:status
                                                 discoveryData:device.discoveryData];

  [self updateDevices:[NSSet setWithArray:@[ updatedDevice ]]];
}

- (void)_requestConnect:(FBAHDevice *)device
                 onPort:(uint32_t)remotePort
              onConnect:(void (^)(id<FBAHChannel>, NSError *))didConnect
{
  dispatch_queue_t consistencyQueue = self.consistencyQueue;

  DLogVerbose(@"Attempting to connect iOS Simulator device: %@", device);

  // Use this method instead of -sharedProtocolForQueue: as that seems to not always have a valid queue
  PTChannel *ptChannel =
    [[PTChannel alloc] initWithProtocol:[[PTProtocol alloc] initWithDispatchQueue:dispatch_get_main_queue()]
                               delegate:self];
  FBAHPeertalkChannel *ahChannel = [[FBAHPeertalkChannel alloc] initWithPeertalkChannel:ptChannel device:device];

  [ptChannel connectToPort:remotePort
               IPv4Address:INADDR_LOOPBACK
                  callback:^(NSError *error, PTAddress *address) {
                    dispatch_async(consistencyQueue, ^{
                      didConnect(error ? nil : ahChannel, error);
                    });
                  }];
}

@end
