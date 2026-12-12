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

#include <functional>
#include <memory>
#include <vector>

#include <diamond/dispatch/IQueue.h>

namespace diamond {
using Message = std::vector<uint8_t>;

class IChannelBase {
 public:
  using Ptr = std::shared_ptr<IChannelBase>;
  virtual ~IChannelBase() {}

  virtual void disconnect() = 0;
};

/**
 This abstract class exists so we can put different types of channels into
 STL containers.
 */
template <class SendType, class ReceiveType>
class IChannel : public IChannelBase {
 public:
  using Ptr = std::shared_ptr<IChannel>;
  using SendPtr = std::shared_ptr<const SendType>;
  using ReceivePtr = std::shared_ptr<const ReceiveType>;

  virtual void send(const SendPtr& request) = 0;
  virtual void receive(const ReceivePtr& request) = 0;

  /// Whether this channel can accept pointers. This is true only if the memory
  /// is the same on both sides of the channel.
  virtual bool canAcceptPointers() const = 0;

  using ReceiveHandler = std::function<void(const ReceivePtr&)>;
  void onReceive(ReceiveHandler&& handler) {
    receiveHandler_ = std::move(handler);
  }

  using DisconnectHandler = std::function<void()>;
  void onDisconnect(DisconnectHandler&& handler) {
    disconnectHandler_ = std::move(handler);
  }

  void setCallbackQueue(std::shared_ptr<dispatch::IQueue> queue) {
    callbackQueue_ = queue;
  }

 protected:
  ReceiveHandler receiveHandler_ = nullptr;
  DisconnectHandler disconnectHandler_ = nullptr;
  std::shared_ptr<dispatch::IQueue> callbackQueue_ = nullptr;
};
} // namespace diamond
