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

#include "BluetoothDataChannelFactory.h"

#include <diamond/Bluetooth/BluetoothDataChannel.h>

namespace diamond::dataChannel {

BluetoothDataChannelFactory::BluetoothDataChannelFactory(
    folly::not_null_shared_ptr<bluetooth::IBTManager> btManager)
    : btManager_(std::move(btManager)) {}

diamond::engine::DataChannelService BluetoothDataChannelFactory::service(
    void) const {
  return diamond::engine::DataChannelService::BLUETOOTH;
}

std::shared_ptr<IDataChannel> BluetoothDataChannelFactory::create(
    ConnectionID connectionID,
    std::weak_ptr<IDataChannelDelegate> delegate) const {
  return BluetoothDataChannel::create(
      std::move(connectionID), std::move(delegate), btManager_);
}

} // namespace diamond::dataChannel
