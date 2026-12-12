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

#include <diamond/core/didentifier.h>
#include <diamond/foundation/BluetoothEnums_generated.h>
#include <diamond/foundation/Bluetooth_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::bluetooth {
/// Objects that implement this interface can receive notifications about
/// bluetooth state from IBTManager.
class IBTObserver {
 public:
  virtual DIdentifier identifier() const {
    return identifier_;
  }

  virtual ~IBTObserver() = default;

  /// Notifies when a peripheral has been connected.
  virtual void peripheralConnected(const engine::BTPeripheral&) = 0;

  /// Notifies when a peripheral has been disconnected.
  /// This could also be a failure to connect and the error field might have
  /// information about it.
  virtual void peripheralDisconnected(
      std::string_view deviceUUID,
      std::string_view error) = 0;

  /// While scanning, this method will be called for each new peripheral that
  /// has been discovered. This method can send the same peripheral multiple
  /// times as it also updates its advertisement data.
  virtual void peripheralDiscovered(const engine::BTPeripheral&) = 0;

  /// Notifies when bluetooth status changes, for example from enabled to
  /// disabled.
  virtual void serviceStatusChanged(const engine::BTServiceStatus) = 0;

  /// Bluetooth peripherals can "send" data at any time.
  /// When this method is called notifies the observers of new data that has
  /// been send by the peripheral. However callers first need to subscribe or
  /// attempt to read from a specific characteristic to activate this method.
  /// - Parameters:
  ///   - data: bytes that have been read.
  ///   - BTPeripheral: the peripheral that corresponds with t
  ///   - characteristicUUID: the corresponding characteristic.
  ///   - error: if there was an error reading the data.
  virtual void valueReadForCharacteristic(
      engine::RawData data,
      const engine::BTPeripheral&,
      std::string_view characteristicUUID,
      std::string_view error) = 0;

  /// When callers write information, the system can notify if the data was
  /// written or if there was an error
  virtual void valueWrittenForCharacteristic(
      const engine::BTPeripheral&,
      std::string_view characteristicUUID,
      std::string_view error) = 0;

 private:
  DIdentifier identifier_{DIdentifierCreate()};
};
} // namespace diamond::bluetooth
