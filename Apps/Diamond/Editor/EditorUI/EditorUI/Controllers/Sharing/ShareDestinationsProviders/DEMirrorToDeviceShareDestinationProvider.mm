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

#import "DEMirrorToDeviceShareDestinationProvider.h"

#import <AppKit/NSMenuItem.h>
#import <Devices/FBAHDevice.h>
#import <Devices/FBAHDiscovery.h>
#import <EditorLib/FBAHDevice+DEAdditions.h>
#import <EngineAPI/wire_version.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <DiamondPreferences/DEPreferences.h>
#import <diamond/LiveSocket/FBAHConstant.h>

#import "DEShareDestination.h"
using namespace diamond;

@implementation DEMirrorToDeviceShareDestinationProvider

@synthesize handler = _handler;
@synthesize realDevices = _realDevices;
@synthesize ownedDevice = _ownedDevice;

#pragma mark - DEShareDestinationProvider

- (NSString *)titleForShareController:(DEShareController *)controller
{
  return @"Mirror to";
}

- (NSArray<DEShareDestination *> *)provideShareDestinationsForShareController:(DEShareController *)controller
{
  const auto destinations = [NSMutableArray<DEShareDestination *> new];
  for (FBAHDevice *device in _realDevices) {
    DEShareDestination *destination = [DEShareDestination newWithShareController:controller
                                                                           title:device.name
                                                                          target:self
                                                                          action:@selector(mirrorToDevice:)];
    destination.representedObject = device;
    destination.selected = [_ownedDevice.deviceIdentifier isEqualToString:device.deviceIdentifier];

    if (![_handler isFloatingViewerOpened]) {
      destination.toolTip = @"Open Viewer in Studio to mirror";
    }

    if (device.status == FBAHDeviceStatusAvailable) {
      destination.enabled = device.isCompatible;
      if (!device.isCompatible) {
        if (device.apiVersion < diamond::WireAPIVersion) {
          destination.title = [destination.title stringByAppendingString:@" (Incompatible: Viewer Needs Upgrade)"];
        } else { // device.apiVersion > diamond::WireAPIVersion
          destination.title = [destination.title stringByAppendingString:@" (Incompatible: Studio Needs Upgrade)"];
        }
      }
    }


    [destinations addObject:destination];
  }

  return destinations;
}

- (void)mirrorToDevice:(DEShareDestination *)destination
{
  [_handler mirrorToDevice:destination];
}

#pragma mark - NSMenu

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  return menuItem.enabled;
}

@end
