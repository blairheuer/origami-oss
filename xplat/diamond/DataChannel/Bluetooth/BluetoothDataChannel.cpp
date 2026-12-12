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

#include "BluetoothDataChannel.h"

#include <diamond/DEReport/DEReport.h>

using namespace diamond::engine;
using namespace diamond::bluetooth;

namespace diamond::dataChannel {

class BluetoothDataChannel::PrivateKey {};

BluetoothDataChannel::BluetoothDataChannel(
    BluetoothDataChannel::PrivateKey,
    ConnectionID connectionID,
    std::weak_ptr<IDataChannelDelegate> delegate,
    folly::not_null_shared_ptr<bluetooth::IBTManager> btManager)
    : IDataChannel(std::move(connectionID), std::move(delegate)),
      btManager_(std::move(btManager)) {}

void BluetoothDataChannel::_setup(BluetoothDataChannel::PrivateKey) {
  btManager_->addObserver(weak_from_this());
}

std::shared_ptr<BluetoothDataChannel> BluetoothDataChannel::create(
    const ConnectionID& connectionID,
    std::weak_ptr<IDataChannelDelegate> delegate,
    folly::not_null_shared_ptr<bluetooth::IBTManager> btManager) {
  auto pk = BluetoothDataChannel::PrivateKey();
  auto btChannel = std::make_shared<BluetoothDataChannel>(
      pk, connectionID, std::move(delegate), std::move(btManager));

  // Finish the initialization by subscribing to BT notifications.
  btChannel->_setup(pk);
  return btChannel;
}

BluetoothDataChannel::~BluetoothDataChannel() {
  disconnect();
}

static std::string BTErrorFromStatus(const BTServiceStatus status) {
  switch (status) {
    case engine::BTServiceStatus::UNKNOWN:
      return "Unknown error.";
    case engine::BTServiceStatus::UNSUPPORTED:
      return "This device does not support Bluetooth.";
    case engine::BTServiceStatus::UNAUTHORIZED:
      return "You need to grant Origami permission to access Bluetooth.";
    case BTServiceStatus::DISABLED:
      return "Bluetooth is turned off.";
    case engine::BTServiceStatus::ENABLED:
      return "";
  }
}

#pragma mark - IDataChannel
#pragma region IDataChannel

void BluetoothDataChannel::connect(
    const diamond::engine::DataChannelRequest& request) {
  if (btManager_->status() != BTServiceStatus::ENABLED) {
    sendConnectionResponse(
        diamond::engine::DataChannelConnectionStatus::DISCONNECTED,
        BTErrorFromStatus(btManager_->status()));
    return;
  }
  deviceUUID_ = request.connection.address;
  btManager_->connectPeripheral(request.connection.address);
}

void BluetoothDataChannel::disconnect(void) {
  btManager_->disconnectPeripheral(deviceUUID_);
  deviceUUID_ = "";
  sendConnectionResponse(
      diamond::engine::DataChannelConnectionStatus::DISCONNECTED, "");
}

bool BluetoothDataChannel::connected(void) const {
  auto peripheral = btManager_->peripheralWithUUID(deviceUUID_);
  if (peripheral.has_value()) {
    return peripheral->isConnected;
  }
  return false;
}

void BluetoothDataChannel::sendRequest(
    const diamond::engine::DataChannelRequest& request) {
  // Ignore if not connected. Should have sent back an error higher up already
  // and not reached here.
  if (!connected()) {
    return;
  }

  const std::string kCharacteristicUUIDKey =
      EnumNameBTMapKeys(BTMapKeys::kCharacteristicUUID);

  const auto& jsonMap = request.channelSpecificInfo.asMap();
  if (!jsonMap.contains(kCharacteristicUUIDKey)) {
    DEReportMustFix(
        "Malformed request, all send request must have a characteristicUUID to write");
    return;
  }

  auto characteristicUUID = jsonMap.at(kCharacteristicUUIDKey).asString();

  RawData data;

  switch (request.send.content.type) {
    case engine::DataChannelContentType::UNKNOWN:
      DEReportMustFix("Attempted to send data with UNKNOWN content type.");
      return;
    case engine::DataChannelContentType::JSON:
      DEReportMustFix("Bluetooth does not support sending JSON (yet)");
      return;
    case engine::DataChannelContentType::TEXT:
      // we always send/receive RawData, TEXT is just a convenience where we do
      // the conversion.
      data = RawData(
          folly::IOBuf::copyBuffer(
              request.send.content.text.data(),
              request.send.content.text.size()));
      break;
    case engine::DataChannelContentType::RAW_DATA:
      data = request.send.content.rawData;
      break;
  }

  btManager_->write(data, deviceUUID_, characteristicUUID);
}

void BluetoothDataChannel::subscribeRequest(
    const diamond::engine::DataChannelRequest& request) {
  const std::string kCharacteristicUUIDKey =
      EnumNameBTMapKeys(BTMapKeys::kCharacteristicUUID);
  const auto& jsonMap = request.channelSpecificInfo.asMap();
  if (!jsonMap.contains(kCharacteristicUUIDKey)) {
    DEReportMustFix(
        "Malformed request, all send request must have a characteristicUUID to write");
    return;
  }

  auto characteristicUUID = jsonMap.at(kCharacteristicUUIDKey).asString();
  // Schedule the subscription even if it's not connected yet.
  btManager_->subscribe(deviceUUID_, characteristicUUID);
  if (connected()) {
    // read any value that is already there.
    btManager_->read(deviceUUID_, characteristicUUID);
  }
}

#pragma endregion

void BluetoothDataChannel::sendConnectionResponse(
    const diamond::engine::DataChannelConnectionStatus status,
    std::string error) {
  addResponse({
      .context =
          {
              .connectionID = connectionID(),
              .event = diamond::engine::DataChannelEvent::CONNECTION,
          },
      .error = std::move(error),
      .connection =
          {
              .status = status,
          },
  });
}

#pragma mark - IBTObserver
#pragma region IBTObserver

void BluetoothDataChannel::peripheralConnected(const engine::BTPeripheral& p) {
  if (deviceUUID_ != p.identifier) {
    return;
  }
  sendConnectionResponse(
      diamond::engine::DataChannelConnectionStatus::CONNECTED);
}

void BluetoothDataChannel::peripheralDisconnected(
    std::string_view deviceUUID,
    std::string_view error) {
  if (deviceUUID_ != deviceUUID) {
    return;
  }
  deviceUUID_ = "";
  sendConnectionResponse(
      diamond::engine::DataChannelConnectionStatus::DISCONNECTED,
      std::string{error});
}

void BluetoothDataChannel::peripheralDiscovered(const engine::BTPeripheral&) {}

void BluetoothDataChannel::serviceStatusChanged(const engine::BTServiceStatus) {
  // If BT state is not valid anymore, means that we are not connected to
  // anything.
  if (btManager_->status() != BTServiceStatus::ENABLED) {
    deviceUUID_.clear();
  }
}

void BluetoothDataChannel::valueReadForCharacteristic(
    engine::RawData data,
    const engine::BTPeripheral& peripheral,
    std::string_view characteristicUUID,
    std::string_view error) {
  if (!error.empty()) {
    addResponse({
        .context =
            {
                .connectionID = connectionID(),
                .event = diamond::engine::DataChannelEvent::RECEIVE,
            },
        .error = std::string{error},
    });
    return;
  }

  if (peripheral.identifier != deviceUUID_) {
    return;
  }
  const std::string kDeviceUUIDKey = EnumNameBTMapKeys(BTMapKeys::kDeviceUUID);
  const std::string kCharacteristicUUIDKey =
      EnumNameBTMapKeys(BTMapKeys::kCharacteristicUUID);
  diamond::engine::DataChannelContent content;
  // always send raw data and let the receiver do the type conversion if needed.
  content.type = DataChannelContentType::RAW_DATA;
  content.rawData = std::move(data);
  addResponse({
      .context =
          {
              .connectionID = connectionID(),
              .event = diamond::engine::DataChannelEvent::RECEIVE,
          },
      .channelSpecificInfo =
          Unstructured::Map{
              {kDeviceUUIDKey, deviceUUID_},
              {kCharacteristicUUIDKey, std::string{characteristicUUID}},
          },
      .receive =
          {
              .content = std::move(content),
          },
  });
}

void BluetoothDataChannel::valueWrittenForCharacteristic(
    const engine::BTPeripheral&,
    std::string_view,
    std::string_view error) {
  if (!error.empty()) {
    addResponse({
        .context =
            {
                .connectionID = connectionID(),
                .event = diamond::engine::DataChannelEvent::SEND,
            },
        .error = std::string{error},
    });
    return;
  }
}

#pragma endregion

} // namespace diamond::dataChannel
