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
#include <mutex>
#include <vector>

#include <diamond/DataChannel/IDataChannelDelegate.h>
#include <diamond/foundation/DataChannel_generated.h>

namespace diamond::dataChannel {

using ConnectionID = diamond::engine::PatchIndexPath;

class IDataChannel {
 public:
  IDataChannel(
      ConnectionID connectionID,
      std::weak_ptr<IDataChannelDelegate> delegate);
  virtual ~IDataChannel() = default;

  /// Returns the connection identifier for this data channel.
  const ConnectionID& connectionID(void) const;

  /// Process a request to connect to/disconnect from this channel.
  virtual void connect(const diamond::engine::DataChannelRequest& request) = 0;

  /// Disconnect from the data channel.
  virtual void disconnect(void) = 0;

  /// Whether the channel is connected.
  virtual bool connected(void) const = 0;

  /// Process requests to send to this channel. This is what will be called to
  /// send requests to your channel, but you do not need to implement this
  /// unless you want to handle multiple requests together. Otherwise, you can
  /// just implement sendRequest() which this will call for each request by
  /// default.
  virtual void sendRequests(
      const std::vector<diamond::engine::DataChannelRequest>& requests);

  /// Process the request to subscribe to a service/characteristic from this
  /// channel.
  virtual void subscribeRequest(
      const diamond::engine::DataChannelRequest& request) = 0;

 protected:
  /// Process a request to send to this channel. If you handle everything in
  /// sendRequests(), then you can just have this method be a no-op.
  virtual void sendRequest(
      const diamond::engine::DataChannelRequest& request) = 0;

  /// Adds a response for the channel.
  void addResponse(diamond::engine::DataChannelResponse response);

  /// Adds responses for the channel.
  void addResponses(std::vector<diamond::engine::DataChannelResponse> response);

  /// The delegate to notify of responses or errors.
  std::weak_ptr<IDataChannelDelegate> delegate_;

 private:
  /// The identifier for this connection.
  ConnectionID connectionID_;
};

} // namespace diamond::dataChannel
