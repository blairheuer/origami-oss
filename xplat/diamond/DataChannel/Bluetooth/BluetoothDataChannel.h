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

#include <memory>
#include <optional>

#include <diamond/DataChannel/IDataChannel.h>
#include <folly/memory/not_null.h>

#include "IBTManager.h"

namespace diamond::dataChannel {

class BluetoothDataChannel final
    : public IDataChannel,
      public bluetooth::IBTObserver,
      public std::enable_shared_from_this<BluetoothDataChannel> {
  class PrivateKey;

 public:
#pragma mark - Init/Deinit
#pragma region Init/Deinit

  static std::shared_ptr<BluetoothDataChannel> create(
      const ConnectionID& connectionID,
      std::weak_ptr<IDataChannelDelegate> delegate,
      folly::not_null_shared_ptr<bluetooth::IBTManager> btManager);

  BluetoothDataChannel(
      PrivateKey,
      ConnectionID connectionID,
      std::weak_ptr<IDataChannelDelegate> delegate,
      folly::not_null_shared_ptr<bluetooth::IBTManager> btManager);

  void _setup(PrivateKey);

  BluetoothDataChannel(const BluetoothDataChannel& other) = delete;
  BluetoothDataChannel(BluetoothDataChannel&& other) = default;
  BluetoothDataChannel& operator=(const BluetoothDataChannel& other) = delete;
  BluetoothDataChannel& operator=(BluetoothDataChannel&& other) = default;
  ~BluetoothDataChannel() override;

#pragma endregion

#pragma mark - IDataChannel
#pragma region IDataChannel

  void connect(const diamond::engine::DataChannelRequest& request) override;
  void disconnect(void) override;
  bool connected(void) const override;
  void sendRequest(const diamond::engine::DataChannelRequest& request) override;
  void subscribeRequest(
      const diamond::engine::DataChannelRequest& request) override;
#pragma endregion

#pragma mark - IBTObserver
#pragma region IBTObserver

  void peripheralConnected(const engine::BTPeripheral&) override;

  void peripheralDisconnected(
      std::string_view deviceUUID,
      std::string_view error) override;

  void peripheralDiscovered(const engine::BTPeripheral&) override;

  void serviceStatusChanged(const engine::BTServiceStatus) override;

  void valueReadForCharacteristic(
      engine::RawData data,
      const engine::BTPeripheral&,
      std::string_view characteristicUUID,
      std::string_view error) override;

  void valueWrittenForCharacteristic(
      const engine::BTPeripheral&,
      std::string_view characteristicUUID,
      std::string_view error) override;

#pragma endregion

 private:
  folly::not_null_shared_ptr<bluetooth::IBTManager> btManager_;
  std::string deviceUUID_;
  /// Helper to send connection/disconnection response with possible error.
  void sendConnectionResponse(
      const diamond::engine::DataChannelConnectionStatus status,
      std::string error = "");
};

} // namespace diamond::dataChannel
