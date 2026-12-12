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

#import "FBAHDeviceManager.h"

#import <DEReportObjC/DEReportObjC.h>

#import "NSObject+CollectionProxy.h"

@interface FBAHDeviceManager () <FBAHDiscoveryDelegate>
@end

@implementation FBAHDeviceManager {
  NSMutableArray<id<FBAHDiscovery>> *_discoveryServices;
  NSHashTable<id<FBAHDeviceManagerObserver>> *_deviceObservers;
  NSMutableArray<FBAHDevice *> *_discoveredDevices;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _discoveryServices = [NSMutableArray new];
  _discoveredDevices = [NSMutableArray new];
  _deviceObservers = [NSHashTable weakObjectsHashTable];

  return self;
}

- (NSArray<FBAHDevice *> *)allDiscoveredDevices
{
  return [_discoveredDevices copy];
}

- (void)addDiscoveryService:(id<FBAHDiscovery>)discovery
{
  [_discoveryServices addObject:discovery];
  discovery.delegate = self;
  [discovery startDiscoveringDevices];
}

- (id<FBAHDeviceManagerObserver>)notify
{
  DEReportMustFixIfNotMainThread();

  return [_deviceObservers proxyForProtocol:@protocol(FBAHDeviceManagerObserver)];
}

- (void)addDeviceObserver:(id<FBAHDeviceManagerObserver>)observer
{
  [_deviceObservers addObject:observer];
}

- (void)removeDeviceObserver:(id<FBAHDeviceManagerObserver>)observer
{
  [_deviceObservers removeObject:observer];
}

- (void)connectDevice:(FBAHDevice *)device
            onConnect:(void (^)(id<FBAHChannel>))didConnect
         onDisconnect:(void (^)(id<FBAHChannel> channel, NSError *))disconnect
{
  [device.discovery connectDevice:device onConnect:didConnect onDisconnect:disconnect];
}

#pragma mark -

- (void)discovery:(id<FBAHDiscovery>)discovery
    updatedDevice:(FBAHDevice *)updatedDevice
      staleDevice:(FBAHDevice *)staleDevice
{
  NSMutableArray *updatedDevices = [_discoveredDevices mutableCopy];
  [_discoveredDevices enumerateObjectsUsingBlock:^(FBAHDevice *existing, NSUInteger idx, BOOL *stop) {
    if ([existing.deviceIdentifier isEqualToString:updatedDevice.deviceIdentifier]) {
      [updatedDevices replaceObjectAtIndex:idx withObject:updatedDevice];
      *stop = YES;
    }
  }];
  _discoveredDevices = updatedDevices;
  [_discoveredDevices sortUsingSelector:@selector(compare:)];

  [self.notify discovery:discovery updatedDevice:updatedDevice staleDevice:staleDevice];
}

- (void)discovery:(id<FBAHDiscovery>)discovery discoveredDevice:(FBAHDevice *)device
{
  NSInteger insertionIndex =
    [_discoveredDevices indexOfObject:device
                        inSortedRange:NSMakeRange(0, _discoveredDevices.count)
                              options:NSBinarySearchingInsertionIndex
                      usingComparator:^NSComparisonResult(FBAHDevice *device1, FBAHDevice *device2) {
                        return [device1 compare:device2];
                      }];
  [_discoveredDevices insertObject:device atIndex:insertionIndex];
  [self.notify discovery:discovery discoveredDevice:device];
}

- (void)discovery:(id<FBAHDiscovery>)discovery lostDevice:(FBAHDevice *)device
{
  [_discoveredDevices removeObject:device];
  [self.notify discovery:discovery lostDevice:device];
}

- (void)discovery:(id<FBAHDiscovery>)discovery updatedStatus:(FBAHDiscoveryStatus)status
{
  [self.notify discovery:discovery updatedStatus:status];
}

- (void)discovery:(id<FBAHDiscovery>)discovery
  viewerAppForegroundedForDevice:(FBAHDevice *)device
                         channel:(id<FBAHChannel>)channel
{
  [self.notify discovery:discovery viewerAppForegroundedForDevice:device channel:channel];
}

@end
