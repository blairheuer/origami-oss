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

#include "remote_channel.h"

#define LOG_TAG "remote_channel"
#define ENABLE_DLOG 0

namespace diamond {
using namespace diamond;

FBAHRemoteChannelReceiver::FBAHRemoteChannelReceiver(
    std::shared_ptr<FBAHChannel> channel)
    : channel_(std::move(channel)) {}

void FBAHRemoteChannelReceiver::sendData(unsigned char* data, size_t length) {
  if (!channel_) {
    return;
  }

  channel_->sendData(
      FBAHFrameTypeSendMirroringBytes, channel_->newTag(), data, length);
}

void FBAHRemoteChannelReceiver::disconnect() {
  channel_->disconnect();
  cppChannel_ = nullptr;
}

void FBAHRemoteChannelReceiver::setCPPChannel(
    std::shared_ptr<diamond::IRemoteChannel> cppChannel) {
  cppChannel_ = std::move(cppChannel);
}

void FBAHRemoteChannelReceiver::channelReceivedMessage(
    uint32_t,
    uint32_t,
    unsigned char* payload,
    size_t length) {
  if (cppChannel_) {
    cppChannel_->receiveWire(payload, length);
  }
}
} // namespace diamond
