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

#include <optional>
#include <string_view>

#include "IBTObserver.h"

#include <diamond/foundation/BluetoothEnums_generated.h>
#include <diamond/foundation/Bluetooth_generated.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>

namespace diamond::bluetooth {

/// Interface that specifies the functionality expected to be implemented for
/// a Bluetooth Manager that would handle the specific connectivity API to use
/// in Origami.
class IBTManager {
 public:
  virtual ~IBTManager() = default;

  /// Adds an observer to receive notifications from BT Manager.
  virtual void addObserver(std::weak_ptr<IBTObserver> observer) = 0;
  virtual void removeObserver(std::weak_ptr<IBTObserver> observer) = 0;

  /// Returns the status of the bluetooth service. For example if permission
  /// hasn't been granted or is turned off.
  virtual engine::BTServiceStatus status() = 0;

  /// Observers will get notifications when the BTManager has new data available
  /// to read for a given characteristic. First time this is called it would
  /// attempt to read whatever is available on the characteristic and
  /// immediately notify the current observers. If characteristic cannot be read
  /// for any reason (doesn't exist for example) the observer would be notified
  /// with an error.
  /// - Parameters:
  ///   - deviceUUID: The UUID corresponding to the Bluetooth Peripheral that is
  ///   connected.
  ///   - characteristicUUID: The UUID corresponding
  virtual void subscribe(
      std::string_view deviceUUID,
      std::string_view characteristicUUID) = 0;

  /// This method is similar to subscribe, and the value would be notified via
  /// the observer. But unlike subscribe there won't be any more updates when
  /// the Peripheral has new data.
  /// - Parameters:
  ///   - deviceUUID: The UUID corresponding to the Bluetooth Peripheral that is
  ///   connected.
  ///   - characteristicUUID: The UUID corresponding
  virtual void read(
      std::string_view deviceUUID,
      std::string_view characteristicUUID) = 0;

  /// Writes data into a Bluetooth peripheral
  /// - Parameters:
  ///   - data: data to write.
  ///   - deviceUUID: The UUID corresponding to the Bluetooth Peripheral that is
  ///   connected.
  ///   - characteristicUUID: The UUID corresponding
  virtual void write(
      engine::RawData data,
      std::string_view deviceUUID,
      std::string_view characteristicUUID) = 0;

  /// Start scanning for Bluetooth peripherals.
  /// This would populate its inner list of peripherals with its advertisement
  /// data.
  virtual void startPeripheralsScan() = 0;

  /// Stops scanning for Bluetooth peripherals.
  virtual void stopPeripheralsScan() = 0;

  /// Returns whether the manager is scanning for peripherals or not.
  virtual bool isScanning() = 0;

  /// Attemps to establish a connection with a Bluetooth peripheral.
  /// - Parameters:
  ///   - deviceUUID: The UUID corresponding to the Bluetooth Peripheral that
  ///   wants to establish a connection.
  virtual void connectPeripheral(std::string_view deviceUUID) = 0;

  /// Disconnects a peripheral (if it's already connected)
  /// - Parameters:
  ///   - deviceUUID: The UUID corresponding to the Bluetooth Peripheral that is
  ///   connected.
  virtual void disconnectPeripheral(std::string_view deviceUUID) = 0;

  /// Returns a list of all peripherals with its updated advertisement data
  /// information In order to have this list, users need to call first
  /// `startPeripheralsScan()`
  virtual std::vector<engine::BTPeripheral> peripherals() = 0;

  /// Finds in the list of peripherals the one matching with the UUID, but if
  /// nothing is found returns nullopt
  virtual std::optional<engine::BTPeripheral> peripheralWithUUID(
      std::string_view deviceUUID) = 0;
};
} // namespace diamond::bluetooth
