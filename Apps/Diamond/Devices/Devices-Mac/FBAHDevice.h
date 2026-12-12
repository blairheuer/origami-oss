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

#import <Devices/FBAHDefines.h>
#import <Devices/FBAHDeviceInfo.h>

@protocol FBAHDiscovery;

typedef NS_ENUM(NSInteger, FBAHDeviceStatus) {
  FBAHDeviceStatusUnknown,
  FBAHDeviceStatusAvailable,
  FBAHDeviceStatusOffline,
};

FBAH_EXTERN NSString *NSStringFromFBAHDeviceStatus(FBAHDeviceStatus status);

@interface FBAHDevice : NSObject

+ (FBAHDevice *)deviceWithIdentifier:(NSString *)identifier
                          deviceInfo:(FBAHDeviceInfo *)deviceInfo
                           discovery:(id<FBAHDiscovery>)discovery
                        deviceStatus:(FBAHDeviceStatus)status
                       discoveryData:(id<NSObject>)discoveryData;

@property (nonatomic, readonly, copy) NSString *name;

// Serial number or other persistently-identifiable string
@property (nonatomic, readonly, copy) NSString *deviceIdentifier;

@property (nonatomic, readonly, copy) FBAHDeviceInfo *deviceInfo;

@property (nonatomic, readonly, weak) id<FBAHDiscovery> discovery;

@property (nonatomic, readonly, assign) FBAHDeviceStatus status;

@property (nonatomic, readonly, assign) NSInteger apiVersion;

// Data for Discovery implementer to use to connect to the device
@property (nonatomic, readonly, strong) id<NSObject> discoveryData;

- (BOOL)isEqualToDevice:(FBAHDevice *)device;
- (NSComparisonResult)compare:(FBAHDevice *)device;

@end
