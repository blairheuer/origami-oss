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

#include "BTManagerImpl.h"

#import <EngineTypeAdapter/objc_interop.h>

using namespace diamond::client::apple;
using namespace diamond::engine;

BTManagerImpl::BTManagerImpl()
  : btCentral_([BTCentral sharedInstance])
{
}

void BTManagerImpl::addObserver(std::weak_ptr<diamond::bluetooth::IBTObserver> observer)
{
  [btCentral_ addObserver:observer];
}

void BTManagerImpl::removeObserver(std::weak_ptr<diamond::bluetooth::IBTObserver> observer)
{
  [btCentral_ removeObserver:observer];
}

BTServiceStatus BTManagerImpl::status()
{
  return btCentral_.status;
}

void BTManagerImpl::subscribe(std::string_view deviceUUID, std::string_view characteristicUUID)
{
  [btCentral_ subscribeToCharacteristic:diamond::toNSString(characteristicUUID)
                          forPeripheral:diamond::toNSString(deviceUUID)];
}

void BTManagerImpl::read(std::string_view deviceUUID, std::string_view characteristicUUID)
{
  [btCentral_ readCharacteristic:diamond::toNSString(characteristicUUID) forPeripheral:diamond::toNSString(deviceUUID)];
}

void BTManagerImpl::write(RawData data, std::string_view deviceUUID, std::string_view characteristicUUID)
{
  [btCentral_ writeData:diamond::toNSData(data)
       toCharacteristic:diamond::toNSString(characteristicUUID)
          forPeripheral:diamond::toNSString(deviceUUID)];
}

void BTManagerImpl::startPeripheralsScan()
{
  [btCentral_ startPeripheralScan];
}

void BTManagerImpl::stopPeripheralsScan()
{
  [btCentral_ stopPeripheralScan];
}

bool BTManagerImpl::isScanning()
{
  return btCentral_.isScanning;
}

void BTManagerImpl::connectPeripheral(std::string_view deviceUUID)
{
  [btCentral_ connectPeripheral:diamond::toNSString(deviceUUID)];
}

void BTManagerImpl::disconnectPeripheral(std::string_view deviceUUID)
{
  [btCentral_ disconnectPeripheral:diamond::toNSString(deviceUUID)];
}

std::vector<BTPeripheral> BTManagerImpl::peripherals()
{
  return [btCentral_ peripherals];
}

std::optional<BTPeripheral> BTManagerImpl::peripheralWithUUID(std::string_view deviceUUID)
{
  return [btCentral_ peripheralWithUUID:diamond::toNSString(deviceUUID)];
}
