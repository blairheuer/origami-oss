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

#import "BTPeripheralModel.h"

#import <CoreBluetooth/CoreBluetooth.h>

#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSDictionary+DAdditions.h>

using namespace diamond::engine;

@implementation BTPeripheralModel {
  BTPeripheral _enginePeripheral;
  CBPeripheral *_peripheral;
  NSDictionary<NSString *, CBCharacteristic *> *_characteristics;
}

- (instancetype)initWithPeripheral:(nonnull CBPeripheral *)peripheral
                 advertisementData:(nullable NSDictionary<NSString *, id> *)advertisementData
                              RSSI:(nullable NSNumber *)RSSI
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _characteristics = [NSDictionary dictionary];
  [self updatePeripheral:peripheral];

  _enginePeripheral.rssi = RSSI != nil ? RSSI.floatValue : 0.;

  {
    NSNumber *num = DESafeNumber(advertisementData[CBAdvertisementDataIsConnectable]);
    _enginePeripheral.isConnectable = num != nil ? static_cast<bool>(num.boolValue) : false;
  }

  {
    NSNumber *num = DESafeNumber(advertisementData[CBAdvertisementDataTxPowerLevelKey]);
    _enginePeripheral.txPower = num != nil ? num.intValue : 0.;
  }

  {
    NSDictionary<CBUUID *, NSData *> *dic = DESafeDictionary(advertisementData[CBAdvertisementDataServiceDataKey]);

    _enginePeripheral.serviceData =
      diamond::NSDictionaryReader<folly::F14FastMap<std::string, diamond::engine::RawData>>(
        dic, [](std::pair<CBUUID *, NSData *> &&pair) {
          return std::make_pair(diamond::fromNSString(pair.first.UUIDString), diamond::fromNSData(pair.second));
        });
  }

  {
    NSData *data = DESafeCastToClass(advertisementData[CBAdvertisementDataManufacturerDataKey], NSData);
    _enginePeripheral.manufacturerData = diamond::fromNSData(data);
  }

  std::vector<diamond::engine::BTService> services;
  {
    NSArray<CBUUID *> *serv1 = DESafeArray(advertisementData[CBAdvertisementDataServiceUUIDsKey]);
    NSArray<CBUUID *> *serv2 = DESafeArray(advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey]);
    NSSet<CBUUID *> *advertisedServices = [NSSet set];
    if (serv1) {
      advertisedServices = [advertisedServices setByAddingObjectsFromArray:serv1];
    }
    if (serv2) {
      advertisedServices = [advertisedServices setByAddingObjectsFromArray:serv2];
    }
    services.reserve(advertisedServices.count);
    for (CBUUID *uuid in advertisedServices) {
      BTService serv = {
        .identifier = diamond::fromNSString(uuid.UUIDString),
      };
      services.push_back(std::move(serv));
    }
  }

  _enginePeripheral.services = std::move(services);

  return self;
}

- (void)updateService:(CBService *)service
{
  NSMutableDictionary<NSString *, CBCharacteristic *> *tmpCharacteristics = [NSMutableDictionary dictionary];
  for (CBCharacteristic *c in service.characteristics) {
    tmpCharacteristics[c.UUID.UUIDString] = c;
  }
  _characteristics = [_characteristics dictionaryByAddingDictionary:tmpCharacteristics];
}

- (void)updatePeripheral:(CBPeripheral *)peripheral
{
  _peripheral = peripheral;

  _enginePeripheral.identifier = diamond::fromNSString(self.identifier);
  _enginePeripheral.name = diamond::fromNSString(peripheral.name);
  _enginePeripheral.isConnected = (peripheral.state == CBPeripheralStateConnected);
  for (CBService *service in peripheral.services) {
    [self updateService:service];
  }
}

- (NSString *)identifier
{
  return _peripheral.identifier.UUIDString;
}

- (diamond::engine::BTPeripheral)enginePeripheral
{
  return _enginePeripheral;
}

- (nullable CBCharacteristic *)characteristicForId:(NSString *)characteristicUUID
{
  return _characteristics[characteristicUUID];
}

@end
