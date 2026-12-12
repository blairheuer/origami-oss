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

#import "BTCentral.h"

#import <CoreBluetooth/CoreBluetooth.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DPair.h>
#import <folly/container/F14Map.h>

#import "BTPeripheralModel.h"

using namespace diamond::engine;

@interface BTCentral () <CBCentralManagerDelegate, CBPeripheralDelegate>
@end

@implementation BTCentral {
  CBCentralManager *_centralManager;
  NSMutableDictionary<NSString *, BTPeripheralModel *> *_peripherals;
  folly::F14FastMap<DIdentifier, std::weak_ptr<diamond::bluetooth::IBTObserver>> _observers;
  dispatch_queue_t _queue;
  std::vector<diamond::engine::BTPeripheral> _finalPeripherals;
  NSMutableSet<DPair<NSString *, NSString *> *> *_scheduledCharacteristicSubscriptions;
}

+ (instancetype)sharedInstance
{
  static BTCentral *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[BTCentral alloc] init];
  });
  return sharedInstance;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _peripherals = [NSMutableDictionary dictionary];
  _scheduledCharacteristicSubscriptions = [NSMutableSet set];
  _queue = dispatch_queue_create("com.origami.btcentral", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_queue);
  return self;
}

- (void)addObserver:(std::weak_ptr<diamond::bluetooth::IBTObserver>)observer
{
  if (auto obs = observer.lock()) {
    if (!_observers.contains(obs->identifier())) {
      // Add observer only if it doesn't exist
      _observers[obs->identifier()] = obs;
    }
  }
}

- (void)removeObserver:(std::weak_ptr<diamond::bluetooth::IBTObserver>)observer
{
  if (auto obs = observer.lock()) {
    _observers.erase(obs->identifier());
  }
}

- (BOOL)_checkIfCanScan
{
  _status = CBManagerStateToStatus(_centralManager.state);
  if (_centralManager.state != CBManagerStatePoweredOn) {
    return NO;
  }
  return YES;
}

- (void)startPeripheralScan
{
  // If Central manager doesn't exist, initialize it now.
  if (!_centralManager) {
    _centralManager = [[CBCentralManager alloc] initWithDelegate:self queue:_queue];
  }

  if (self._checkIfCanScan) {
    NSDictionary *scanOptions = @{CBCentralManagerScanOptionAllowDuplicatesKey : @YES};
    [_centralManager scanForPeripheralsWithServices:nil options:scanOptions];
  }
}

- (BOOL)isScanning
{
  return [_centralManager isScanning];
}

- (void)stopPeripheralScan
{
  [_centralManager stopScan];
  __block std::vector<BTPeripheral> p;
  dispatch_sync(_queue, ^{
    NSArray<BTPeripheralModel *> *all = [_peripherals.allValues copy];
    p = diamond::NSArrayReader<BTPeripheral>(
      all, [](BTPeripheralModel *pModel) -> BTPeripheral { return {pModel.enginePeripheral}; });
  });
  _finalPeripherals = std::move(p);
}

- (void)subscribeToCharacteristic:(NSString *)characteristic forPeripheral:(NSString *)device
{
  auto peripheralModel = _peripherals[device];
  if (!peripheralModel) {
    [_scheduledCharacteristicSubscriptions addObject:[[DPair alloc] initWithFirst:device second:characteristic]];
    return;
  }
  auto cbCharacteristic = [peripheralModel characteristicForId:characteristic];
  if (!cbCharacteristic) {
    [_scheduledCharacteristicSubscriptions addObject:[[DPair alloc] initWithFirst:device second:characteristic]];
    return;
  }
  [peripheralModel.peripheral setNotifyValue:YES forCharacteristic:cbCharacteristic];
}

- (void)readCharacteristic:(NSString *)characteristic forPeripheral:(NSString *)device
{
  auto peripheralModel = _peripherals[device];
  if (!peripheralModel) {
    return;
  }
  auto cbCharacteristic = [peripheralModel characteristicForId:characteristic];
  if (!cbCharacteristic) {
    return;
  }
  [peripheralModel.peripheral readValueForCharacteristic:cbCharacteristic];
}

- (void)writeData:(NSData *)data toCharacteristic:(NSString *)characteristic forPeripheral:(NSString *)device
{
  auto peripheralModel = _peripherals[device];
  if (!peripheralModel) {
    return;
  }
  auto cbCharacteristic = [peripheralModel characteristicForId:characteristic];
  if (!cbCharacteristic) {
    return;
  }

  [peripheralModel.peripheral writeValue:data
                       forCharacteristic:cbCharacteristic
                                    type:CBCharacteristicWriteWithoutResponse];
}

- (void)connectPeripheral:(NSString *)device
{
  if (auto peripheral = _peripherals[device]) {
    // Stop scanning when connecting to a peripheral.
    if (self.isScanning) {
      [self stopPeripheralScan];
    }

    NSDictionary *options = @{
      CBConnectPeripheralOptionNotifyOnConnectionKey : @YES,
      CBConnectPeripheralOptionNotifyOnDisconnectionKey : @YES,
    };

    [_centralManager connectPeripheral:peripheral.peripheral options:options];
  }
}

- (void)disconnectPeripheral:(NSString *)device
{
  if (auto peripheral = _peripherals[device]) {
    [_centralManager cancelPeripheralConnection:peripheral.peripheral];
  }
}

- (std::vector<diamond::engine::BTPeripheral>)peripherals
{
  if (self.isScanning) {
    __block std::vector<BTPeripheral> p;
    dispatch_sync(_queue, ^{
      NSArray<BTPeripheralModel *> *all = [_peripherals.allValues copy];
      p = diamond::NSArrayReader<BTPeripheral>(
        all, [](BTPeripheralModel *pModel) -> BTPeripheral { return {pModel.enginePeripheral}; });
    });
    return p;
  }
  return _finalPeripherals;
}

- (std::optional<diamond::engine::BTPeripheral>)peripheralWithUUID:(NSString *)uuid
{
  __block std::optional<BTPeripheral> p = std::nullopt;
  if (self.isScanning) {
    dispatch_sync(_queue, ^{
      if (auto peripheral = _peripherals[uuid]) {
        p = peripheral.enginePeripheral;
      }
    });
    return p;
  } else {
    if (auto peripheral = _peripherals[uuid]) {
      p = peripheral.enginePeripheral;
    }
    return p;
  }
}

NS_INLINE BTServiceStatus CBManagerStateToStatus(const CBManagerState state)
{
  switch (state) {
    case CBManagerStateUnknown:
    default:
      return BTServiceStatus::UNKNOWN;
    case CBManagerStateResetting:
      return BTServiceStatus::UNKNOWN;
    case CBManagerStateUnsupported:
      return BTServiceStatus::UNSUPPORTED;
    case CBManagerStateUnauthorized:
      return BTServiceStatus::UNAUTHORIZED;
    case CBManagerStatePoweredOff:
      return BTServiceStatus::DISABLED;
    case CBManagerStatePoweredOn:
      return BTServiceStatus::ENABLED;
  }
}

- (void)enumerateObservers:(void(NS_NOESCAPE ^ _Nonnull)(std::shared_ptr<diamond::bluetooth::IBTObserver> obs))enumBlock
{
  for (auto &item : _observers) {
    if (auto observer = item.second.lock()) {
      enumBlock(observer);
    }
  }
}

#pragma mark - CBCentralManager Delegate

- (void)centralManagerDidUpdateState:(nonnull CBCentralManager *)central
{
  DEReportMustFixIfNotOnMarkedQueue(_queue);
  const auto st = CBManagerStateToStatus(central.state);
  _status = st;
  [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
    obs->serviceStatusChanged(st);
  }];
}

- (void)centralManager:(CBCentralManager *)central
  didDiscoverPeripheral:(CBPeripheral *)peripheral
      advertisementData:(NSDictionary *)advertisementData
                   RSSI:(NSNumber *)RSSI
{
  DEReportMustFixIfNotOnMarkedQueue(_queue);
  if (peripheral.identifier == nil) {
    return;
  }

  peripheral.delegate = self;
  auto peripheralModel = [[BTPeripheralModel alloc] initWithPeripheral:peripheral
                                                     advertisementData:advertisementData
                                                                  RSSI:RSSI];
  _peripherals[peripheral.identifier.UUIDString] = peripheralModel;

  [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
    obs->peripheralDiscovered(peripheralModel.enginePeripheral);
  }];
}

- (void)centralManager:(CBCentralManager *)central didConnectPeripheral:(CBPeripheral *)peripheral
{
  [peripheral discoverServices:nil]; // Discover all services without filter
  if (auto peripheralModel = _peripherals[peripheral.identifier.UUIDString]) {
    [peripheralModel updatePeripheral:peripheral];
    const auto p = peripheralModel.enginePeripheral;
    [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
      obs->peripheralConnected(p);
    }];
  }
}

- (void)centralManager:(CBCentralManager *)central
  didFailToConnectPeripheral:(CBPeripheral *)peripheral
                       error:(nullable NSError *)error
{
  if (auto peripheralModel = _peripherals[peripheral.identifier.UUIDString]) {
    [peripheralModel updatePeripheral:peripheral];
    const auto deviceUUID = diamond::fromNSString(peripheral.identifier.UUIDString);
    const auto err = diamond::fromNSString(error.description);
    [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
      obs->peripheralDisconnected(deviceUUID, err);
    }];
  }
}

- (void)centralManager:(CBCentralManager *)central
  didDisconnectPeripheral:(CBPeripheral *)peripheral
                    error:(nullable NSError *)error
{
  if (auto peripheralModel = _peripherals[peripheral.identifier.UUIDString]) {
    [peripheralModel updatePeripheral:peripheral];
    const auto deviceUUID = diamond::fromNSString(peripheral.identifier.UUIDString);
    const auto err = diamond::fromNSString(error.description);
    [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
      obs->peripheralDisconnected(deviceUUID, err);
    }];
  }
}

#pragma mark - CBPeripheral Delegate

- (void)peripheral:(CBPeripheral *)peripheral
  didUpdateValueForCharacteristic:(CBCharacteristic *)characteristic
                            error:(nullable NSError *)error
{
  if (auto device = _peripherals[peripheral.identifier.UUIDString]) {
    const auto deviceUUID = diamond::fromNSString(peripheral.identifier.UUIDString);
    const auto characteristicUUID = diamond::fromNSString(characteristic.UUID.UUIDString);
    const auto err = diamond::fromNSString(error.description);
    const auto rawData = diamond::fromNSData(characteristic.value);
    [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
      obs->valueReadForCharacteristic(rawData, device.enginePeripheral, characteristicUUID, err);
    }];
  }
}

- (void)peripheral:(CBPeripheral *)peripheral
  didWriteValueForCharacteristic:(CBCharacteristic *)characteristic
                           error:(nullable NSError *)error
{
  if (auto device = _peripherals[peripheral.identifier.UUIDString]) {
    const auto deviceUUID = diamond::fromNSString(peripheral.identifier.UUIDString);
    const auto characteristicUUID = diamond::fromNSString(characteristic.UUID.UUIDString);
    const auto err = diamond::fromNSString(error.description);
    const auto rawData = diamond::fromNSData(characteristic.value);
    [self enumerateObservers:^(std::shared_ptr<diamond::bluetooth::IBTObserver> obs) {
      obs->valueWrittenForCharacteristic(device.enginePeripheral, characteristicUUID, err);
    }];
  }
}

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverServices:(NSError *)error
{
  if (error) {
    return;
  }
  for (CBService *service in peripheral.services) {
    [peripheral discoverCharacteristics:nil forService:service];
  }
}

- (void)peripheral:(CBPeripheral *)peripheral
  didDiscoverCharacteristicsForService:(CBService *)service
                                 error:(NSError *)error
{
  if (error) {
    return;
  }

  // When we get a characteristic we need to find it on the scheduled characteristics
  if (auto peripheralModel = _peripherals[peripheral.identifier.UUIDString]) {
    [peripheralModel updateService:service];

    NSSet<DPair<NSString *, NSString *> *> *scheduledSubscriptions = [_scheduledCharacteristicSubscriptions copy];
    for (DPair<NSString * /* Device */, NSString * /* Characteristic */> *pair in scheduledSubscriptions) {
      if ([peripheralModel.identifier isEqualToString:pair.first]) {
        auto cbCharacteristic = [peripheralModel characteristicForId:pair.second];
        if (cbCharacteristic) {
          [peripheralModel.peripheral setNotifyValue:YES forCharacteristic:cbCharacteristic];
          [peripheralModel.peripheral readValueForCharacteristic:cbCharacteristic];
          // Remove it from the scheduled subscriptions
          [_scheduledCharacteristicSubscriptions removeObject:pair];
        }
      }
    }
  }
}

@end
