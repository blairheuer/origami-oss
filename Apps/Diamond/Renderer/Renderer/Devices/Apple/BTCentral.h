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

@interface BTCentral : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)sharedInstance;

@property (atomic, readonly) diamond::engine::BTServiceStatus status;
@property (nonatomic, readonly) BOOL isScanning;

- (void)addObserver:(std::weak_ptr<diamond::bluetooth::IBTObserver>)obs;

- (void)removeObserver:(std::weak_ptr<diamond::bluetooth::IBTObserver>)obs;

- (void)startPeripheralScan;

- (void)stopPeripheralScan;

- (void)subscribeToCharacteristic:(NSString *)characteristic forPeripheral:(NSString *)device;

- (void)readCharacteristic:(NSString *)characteristic forPeripheral:(NSString *)device;

- (void)writeData:(NSData *)data toCharacteristic:(NSString *)characteristic forPeripheral:(NSString *)device;

- (void)connectPeripheral:(NSString *)device;

- (void)disconnectPeripheral:(NSString *)device;

- (std::vector<diamond::engine::BTPeripheral>)peripherals;

- (std::optional<diamond::engine::BTPeripheral>)peripheralWithUUID:(NSString *)uuid;

@end

NS_ASSUME_NONNULL_END
