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

#import "DEDeviceDiscoveryServiceMenuManager.h"

#import <Devices/FBAHDiscovery.h>
#import <ViewerEditorLib/DERemoteViewersManager.h>

@interface DEDeviceDiscoveryServiceMenuManager () <DERemoteViewersObserver>
@end

@implementation DEDeviceDiscoveryServiceMenuManager {
  NSMenu *_menu;
}

- (instancetype)initWithMenu:(NSMenu *)menu
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _menu = menu;

  [[DERemoteViewersManager sharedInstance] addObserver:self];

  return self;
}

- (void)dealloc
{
  [[DERemoteViewersManager sharedInstance] removeObserver:self];
}

#pragma mark - DERemoteViewersObserver

// Devices or their statuses changed
- (void)remoteViewersManager:(DERemoteViewersManager *)manager remoteDevicesChanged:(NSArray *)allDevices
{
  // Ignored
}

- (void)remoteViewersManagerOwnersChanged:(DERemoteViewersManager *)manager
{
  // Ignored
}

- (void)remoteViewersManager:(DERemoteViewersManager *)manager remoteDeviceAvailable:(FBAHDevice *)device
{
  // Ignored
}

- (void)remoteViewersManager:(DERemoteViewersManager *)manager didConnectToDevice:(FBAHDevice *)device
{
}

- (void)remoteViewersManagerDiscoveryServicesChanged:(DERemoteViewersManager *)manager
{
  // Builds up the Device Discovery Services debug menu with submenus for each service.

  [_menu removeAllItems];
  [manager.discoveryServices enumerateObjectsUsingBlock:^(id<FBAHDiscovery> service, NSUInteger idx, BOOL *stop) {
    NSMenu *serviceMenu = [NSMenu new];

    NSMenuItem *statusItem = [NSMenuItem new];
    switch (service.status) {
      case FBAHDiscoveryStatusStopped:
        statusItem.title = NSLocalizedString(@"Stopped", @"");
        break;
      case FBAHDiscoveryStatusRunning:
        statusItem.title = NSLocalizedString(@"Running", @"");
        break;
      case FBAHDiscoveryStatusFailed:
        statusItem.title = NSLocalizedString(@"Failed", @"");
        break;
      case FBAHDiscoveryStatusUnknown:
      default:
        statusItem.title = NSLocalizedString(@"Unknown", @"");
        break;
    }
    [serviceMenu addItem:statusItem];

    [serviceMenu addItem:[NSMenuItem separatorItem]];

    NSMenuItem *startItem = [NSMenuItem new];
    startItem.title = NSLocalizedString(@"Start Service", @"");
    if (service.status != FBAHDiscoveryStatusRunning) {
      startItem.target = self;
      startItem.action = @selector(_startDiscoveryService:);
    }
    startItem.representedObject = service;
    [serviceMenu addItem:startItem];

    NSMenuItem *stopItem = [NSMenuItem new];
    stopItem.title = NSLocalizedString(@"Stop Service", @"");
    if (service.status == FBAHDiscoveryStatusRunning) {
      stopItem.target = self;
      stopItem.action = @selector(_stopDiscoveryService:);
    }
    stopItem.representedObject = service;
    [serviceMenu addItem:stopItem];

    NSMenuItem *serviceMenuItem = [NSMenuItem new];
    serviceMenuItem.title = service.discoveryName;
    serviceMenuItem.submenu = serviceMenu;
    [self->_menu addItem:serviceMenuItem];
  }];
}

#pragma mark - Actions

- (void)_startDiscoveryService:(NSMenuItem *)sender
{
  id<FBAHDiscovery> service = (id<FBAHDiscovery>)sender.representedObject;
  [service startDiscoveringDevices];
}

- (void)_stopDiscoveryService:(NSMenuItem *)sender
{
  id<FBAHDiscovery> service = (id<FBAHDiscovery>)sender.representedObject;
  [service stopDiscoveringDevices];
}

@end
