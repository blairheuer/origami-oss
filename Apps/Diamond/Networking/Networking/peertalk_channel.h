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

#import <memory>

#import <Foundation/Foundation.h>

#import <Devices/FBAHChannel.h>
#import <Utils/DDefines.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <EngineAPI/message_channel.h>
#import <EngineAPI/rendererapi.h>
#import <EngineAPI/wire_transaction_serialization.h>
#import <diamond/LiveSocket/FBAHConstant.h>
#import <diamond/dispatch/IQueue.h>
#import <diamond/foundation/wire_editor_generated.h>
#import <diamond/foundation/wire_renderer_generated.h>
#import <peertalk/PTChannel.h>

#pragma clang diagnostic pop

namespace diamond {
class IHasWireType {
public:
  virtual ~IHasWireType() = default;
  virtual void receiveWire(unsigned char *data, size_t length) = 0;
};

class IRemoteChannel : public IChannelBase, public IHasWireType { };
}

@interface FBAHRemoteChannelReceiver : NSObject <FBAHChannelReceiver>

D_INIT_AND_NEW_UNAVAILABLE;

- (instancetype)initWithChannel:(id<FBAHChannel>)channel NS_DESIGNATED_INITIALIZER;

- (void)send:(unsigned char *)data length:(size_t)length;

- (void)disconnect;

- (void)setCPPChannel:(diamond::IRemoteChannel *)cppChannel;

@end

namespace diamond {
using namespace engine;

template <class SendType, class ReceiveType>
class RemoteChannel : public IRemoteChannel,
                      public IChannel<SendType, ReceiveType>,
                      public std::enable_shared_from_this<RemoteChannel<SendType, ReceiveType>> {
public:
  using Ptr = std::shared_ptr<RemoteChannel>;

  RemoteChannel(id<FBAHChannel> channel, std::shared_ptr<diamond::dispatch::IQueue> callbackQueue = nullptr)
  {
    this->callbackQueue_ = callbackQueue;

    FBAHRemoteChannelReceiver *impl = [[FBAHRemoteChannelReceiver alloc] initWithChannel:channel];
    [impl setCPPChannel:this];
    impl_ = (__bridge_retained void *)impl;
  }

  ~RemoteChannel() override
  {
    FBAHRemoteChannelReceiver *implGoAway = (__bridge_transfer FBAHRemoteChannelReceiver *)impl_;
    [implGoAway disconnect];
    [implGoAway setCPPChannel:nullptr];
    implGoAway = nil;
  }

  void send(const typename RemoteChannel::SendPtr &sent) override
  {
    unsigned char *buffer = nullptr;
    size_t length = 0;
    serialize(*sent, length, buffer);

    if (buffer && length > 0) {
      [(__bridge FBAHRemoteChannelReceiver *)impl_ send:buffer length:length];
    }
    if (buffer) {
      free(buffer);
    }
  }

  void receive(const typename RemoteChannel::ReceivePtr &received) override
  {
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

  bool canAcceptPointers() const override
  {
    // Remote, so pointers on both ends would be in different memory.
    return false;
  }

  void disconnect() override
  {
    [(__bridge FBAHRemoteChannelReceiver *)impl_ disconnect];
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

  void receiveWire(unsigned char *data, size_t length) override
  {
    ReceiveType received = {};
    if (deserialize(received, length, data)) {
      this->receive(std::make_shared<const ReceiveType>(std::move(received)));
    }
  }

  void processMessageResponse(id<FBAHChannel> channel, uint32_t type, uint32_t tag, PTData *data)
  {
    [(__bridge FBAHRemoteChannelReceiver *)impl_ channel:channel
                                         receivedMessage:type
                                                     tag:tag
                                                    data:static_cast<unsigned char *>(data.data)
                                                  length:data.length];
  }

private:
  void *impl_;
  bool disconnected_ = false;
};

using RemoteEngineClientChannel = RemoteChannel<WireTransactionRequest, WireTransactionResponse>;
using RemoteEngineServerChannel = RemoteChannel<WireTransactionResponse, WireTransactionRequest>;
using RemoteRendererClientChannel = RemoteChannel<WireRendererRequest, WireRendererResponse>;
using RemoteRendererServerChannel = RemoteChannel<WireRendererResponse, WireRendererRequest>;
} // namespace diamond
