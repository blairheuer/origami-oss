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

#import "FBAHDevice.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/LiveSocket/FBAHConstant.h>
#import <diamond/utils/hash.h>

#import "FBAHDiscovery.h"

NSString *NSStringFromFBAHDeviceStatus(FBAHDeviceStatus status)
{
  switch (status) {
    case FBAHDeviceStatusAvailable:
      return @"available";
    case FBAHDeviceStatusOffline:
      return @"offline";
    case FBAHDeviceStatusUnknown:
      return @"unknown";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(FBAHDeviceStatus, status);
  }
}

@implementation FBAHDevice

+ (FBAHDevice *)deviceWithIdentifier:(NSString *)identifier
                          deviceInfo:(FBAHDeviceInfo *)deviceInfo
                           discovery:(id<FBAHDiscovery>)discovery
                        deviceStatus:(FBAHDeviceStatus)status
                       discoveryData:(id<NSObject>)discoveryData
{
  FBAHDevice *d = [[self alloc] init];
  if (!d) {
    return nil;
  }

  d->_deviceIdentifier = [identifier copy];
  d->_deviceInfo = deviceInfo;
  d->_discovery = discovery;
  d->_discoveryData = discoveryData;
  d->_status = status;

  return d;
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[FBAHDevice class]] && [self isEqualToDevice:object];
}

- (BOOL)isEqualToDevice:(FBAHDevice *)device
{
  return _status == device.status &&
    (_deviceInfo == device->_deviceInfo || [_deviceInfo isEqualTo:device.deviceInfo]) &&
    _discovery == device->_discovery &&
    (_discoveryData == device->_discoveryData || [_discoveryData isEqual:device->_discoveryData]) &&
    (_deviceIdentifier == device->_deviceIdentifier || [_deviceIdentifier isEqual:device->_deviceIdentifier]);
}

- (NSComparisonResult)compare:(FBAHDevice *)device
{
  return [self.name localizedStandardCompare:device.name];
}

- (NSUInteger)hash
{
  NSUInteger subhashes[] = {static_cast<NSUInteger>(_status),
                            _deviceInfo.hash,
                            (NSUInteger)_discovery,
                            ((NSObject *)_discoveryData).hash,
                            _deviceIdentifier.hash};

  size_t hash = 0;

  for (NSUInteger i = 0; i < sizeof(subhashes) / sizeof(subhashes[0]); i++) {
    diamond::hash_combine(hash, subhashes[i]);
  }

  return static_cast<NSUInteger>(hash);
}

using namespace diamond;

- (NSString *)name
{
  NSString *name = _deviceInfo.name;
  if ([name isEqualToString:@"localhost"]) {
    name = nil;
  }

  if (!name) {
    name = _deviceInfo.modelName;
  }

  if (!name) {
    name = [_discovery nameForUnnamedDevice];
  }

  if (!name) {
    name = NSLocalizedString(@"Unknown Device", @"Name for devices without names");
  }
  return name;
}

- (NSInteger)apiVersion
{
  return [_deviceInfo.apiVersion longLongValue];
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p %@:%@ info:%@ discoveryData:%@>",
                                    self.class,
                                    self,
                                    _discovery.discoveryName,
                                    _deviceIdentifier,
                                    _deviceInfo,
                                    _discoveryData];
}

@end
