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

#include <vector>

#import <Renderer/BTCentral.h>
#include <diamond/Bluetooth/IBTManager.h>

namespace diamond::client::apple {
class BTManagerImpl final : public diamond::bluetooth::IBTManager, public std::enable_shared_from_this<BTManagerImpl> {
public:
  BTManagerImpl();
  engine::BTServiceStatus status() override;
  void addObserver(std::weak_ptr<diamond::bluetooth::IBTObserver> observer) override;
  void removeObserver(std::weak_ptr<diamond::bluetooth::IBTObserver>) override;
  void subscribe(std::string_view deviceUUID, std::string_view characteristicUUID) override;
  void read(std::string_view deviceUUID, std::string_view characteristicUUID) override;
  void write(engine::RawData data, std::string_view deviceUUID, std::string_view characteristicUUID) override;
  void startPeripheralsScan() override;
  void stopPeripheralsScan() override;
  bool isScanning() override;
  void connectPeripheral(std::string_view deviceUUID) override;
  void disconnectPeripheral(std::string_view deviceUUID) override;
  std::vector<engine::BTPeripheral> peripherals() override;
  std::optional<engine::BTPeripheral> peripheralWithUUID(std::string_view deviceUUID) override;

private:
  BTCentral *btCentral_;
};
} // namespace diamond::client::apple
