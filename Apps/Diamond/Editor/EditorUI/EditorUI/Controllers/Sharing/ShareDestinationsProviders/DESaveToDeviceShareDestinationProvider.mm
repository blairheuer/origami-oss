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

#import "DESaveToDeviceShareDestinationProvider.h"

#import <Devices/FBAHDevice.h>

#import "DEShareDestination.h"

@implementation DESaveToDeviceShareDestinationProvider

@synthesize handler = _handler;
@synthesize realDevices = _realDevices;
@synthesize ownedDevice = _ownedDevice;

- (NSArray<DEShareDestination *> *)provideShareDestinationsForShareController:(DEShareController *)controller
{
  const auto destinations = [NSMutableArray<DEShareDestination *> new];
  for (FBAHDevice *device in _realDevices) {
    DEShareDestination *destination = [DEShareDestination newWithShareController:controller
                                                                           title:device.name
                                                                          target:self
                                                                          action:@selector(shareToDevice:)];
    destination.representedObject = device;
    destination.selected = [_ownedDevice.deviceIdentifier isEqualToString:device.deviceIdentifier];
    [destinations addObject:destination];
  }

  return destinations;
}

- (nullable NSString *)titleForShareController:(nonnull DEShareController *)controller
{
  return @"Save to";
}

- (void)shareToDevice:(DEShareDestination *)destination
{
  [_handler saveToDeviceShareDestinationProvider:self didSaveToDestination:destination];
}

@end
