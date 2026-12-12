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

#pragma once

#import <memory>

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/Bluetooth/IBTManager.h>

#pragma clang diagnostic pop

NS_ASSUME_NONNULL_BEGIN

@class CBPeripheral;
@class CBCharacteristic;
@class CBService;

@interface BTPeripheralModel : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPeripheral:(CBPeripheral *)peripheral
                 advertisementData:(nullable NSDictionary<NSString *, id> *)advertisementData
                              RSSI:(nullable NSNumber *)RSSI NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly) CBPeripheral *peripheral;
@property (nonatomic, readonly) NSString *identifier;

- (nullable CBCharacteristic *)characteristicForId:(NSString *)characteristicUUID;

- (void)updateService:(CBService *)service;

- (void)updatePeripheral:(CBPeripheral *)peripheral;

- (diamond::engine::BTPeripheral)enginePeripheral;

@end

NS_ASSUME_NONNULL_END
