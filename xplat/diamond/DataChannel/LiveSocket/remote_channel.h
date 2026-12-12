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

#include <EngineAPI/message_channel.h>
#include <EngineAPI/rendererapi.h>
#include <diamond/dispatch/IQueue.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include "FBAHChannel.h"
#include "FBAHConstant.h"

namespace diamond {

class IHasWireType {
 public:
  virtual ~IHasWireType() = default;
  virtual void receiveWire(unsigned char* data, size_t length) = 0;
};

class IRemoteChannel : public IChannelBase, public IHasWireType {};

class FBAHRemoteChannelReceiver : public FBAHChannelReceiver {
 public:
  explicit FBAHRemoteChannelReceiver(std::shared_ptr<FBAHChannel> channel);
  void sendData(unsigned char* data, size_t length);
  void disconnect();
  void setCPPChannel(std::shared_ptr<diamond::IRemoteChannel> cppChannel);
  void channelReceivedMessage(
      uint32_t type,
      uint32_t tag,
      unsigned char* payload,
      size_t length) override;

 private:
  std::shared_ptr<FBAHChannel> channel_;
  std::shared_ptr<diamond::IRemoteChannel> cppChannel_;
};

template <class SendType, class ReceiveType>
class RemoteChannel : public IRemoteChannel,
                      public IChannel<SendType, ReceiveType>,
                      public std::enable_shared_from_this<
                          RemoteChannel<SendType, ReceiveType>> {
 public:
  using Ptr = std::shared_ptr<RemoteChannel>;

  explicit RemoteChannel(
      std::shared_ptr<FBAHChannel> channel,
      std::shared_ptr<diamond::dispatch::IQueue> callbackQueue = nullptr) {
    this->callbackQueue_ = callbackQueue;
    impl_ = std::make_shared<FBAHRemoteChannelReceiver>(channel);
    channel->addReceiver(impl_, FBAHFrameTypeSendMirroringBytes);
  }

  ~RemoteChannel() {
    impl_->disconnect();
    impl_->setCPPChannel(nullptr);
    impl_ = nullptr;
  }

  RemoteChannel(const RemoteChannel&) = default;
  RemoteChannel& operator=(const RemoteChannel&) = default;
  RemoteChannel(RemoteChannel&&) noexcept = default;
  RemoteChannel& operator=(RemoteChannel&&) noexcept = default;

  void send(const typename RemoteChannel::SendPtr& sent) override {
    impl_->setCPPChannel(this->shared_from_this());

    unsigned char* buffer = nullptr;
    size_t length = 0;
    serialize(*sent, length, buffer);

    if (buffer && length > 0) {
      impl_->sendData(buffer, length);
    }

    if (buffer) {
      free(buffer);
    }
  }

  void receive(const typename RemoteChannel::ReceivePtr& received) override {
    if (auto handler = this->receiveHandler_) {
      if (this->callbackQueue_) {
        Ptr captureThis = this->shared_from_this();
        this->callbackQueue_->async([captureThis, handler, received] {
          if (!captureThis->disconnected_) {
            handler(received);
          }
        });
      } else if (!disconnected_) {
        handler(received);
      }
    }
  }

  bool canAcceptPointers() const override {
    // Remote, so pointers on both ends would be in different memory.
    return false;
  }

  void disconnect() override {
    impl_->disconnect();
    if (auto handler = this->disconnectHandler_) {
      if (this->callbackQueue_) {
        Ptr captureThis = this->shared_from_this();
        this->callbackQueue_->async([captureThis, handler] {
          captureThis->disconnected_ = true;
          handler();
        });
      } else {
        disconnected_ = true;
        handler();
      }
    }
  }

  void receiveWire(unsigned char* data, size_t length) override {
    if (data == nullptr || length == 0) {
      return;
    }

    ReceiveType received = {};
    if (deserialize(received, length, data)) {
      this->receive(std::make_shared<const ReceiveType>(std::move(received)));
    }
  }

  void processMessageResponse(
      std::shared_ptr<FBAHChannel>,
      uint32_t type,
      uint32_t tag,
      unsigned char* payload,
      size_t length) {
    impl_->channelReceivedMessage(type, tag, payload, length);
  }

 private:
  std::shared_ptr<FBAHRemoteChannelReceiver> impl_;
  bool disconnected_ = false;
};

using RemoteRendererClientChannel =
    RemoteChannel<engine::WireRendererRequest, engine::WireRendererResponse>;
using RemoteRendererServerChannel =
    RemoteChannel<engine::WireRendererResponse, engine::WireRendererRequest>;
} // namespace diamond
