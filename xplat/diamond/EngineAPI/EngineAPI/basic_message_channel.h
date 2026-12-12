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

#include <queue>

#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include "message_channel.h"

namespace diamond {
using namespace engine;

template <class SendType, class ReceiveType>
class LocalChannel
    : public IChannel<SendType, ReceiveType>,
      public std::enable_shared_from_this<LocalChannel<SendType, ReceiveType>> {
 public:
  using Ptr = std::shared_ptr<LocalChannel>;

  LocalChannel() {}

  LocalChannel(std::shared_ptr<dispatch::IQueue> callbackQueue) {
    this->callbackQueue_ = callbackQueue;
  }

  using OtherPtr = std::shared_ptr<LocalChannel<ReceiveType, SendType>>;
  void connect(const OtherPtr& other) {
    other_ = other;
  }

  void send(const std::shared_ptr<const SendType>& sent) {
    if (other_) {
      other_->receive(sent);
    }
  }

  bool canAcceptPointers() const {
    // Local, so can reference pointers on both ends.
    return true;
  }

  void receive(const std::shared_ptr<const ReceiveType>& received) {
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

  void disconnect() {
    other_ = NULL;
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

 private:
  OtherPtr other_;
  bool disconnected_ = false;
};

using EditorClientChannel =
    LocalChannel<WireTransactionRequest, WireTransactionResponse>;
using EditorServerChannel =
    LocalChannel<WireTransactionResponse, WireTransactionRequest>;
using RendererClientChannel =
    LocalChannel<WireRendererRequest, WireRendererResponse>;
using RendererServerChannel =
    LocalChannel<WireRendererResponse, WireRendererRequest>;
} // namespace diamond
