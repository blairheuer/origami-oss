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
#include <diamond/foundation/IFBGraphAccessTokenProvider.h>

#include <diamond/analytics/IAnalyticsManager.h>
#include "client/IWebSocketClient.h"
#include "client/IWebSocketClientDelegate.h"

namespace diamond::dataChannel {

enum WebSocketStatus : u_short {
  Created = 0,
  Connecting,
  Disconnecting,
  Connected,
  Disconnected
};


class WebSocketDataChannel
    : public IDataChannel,
      public diamond::client::IFBGraphAccessTokenProvider,
      public IWebSocketClientDelegate {
 public:
  WebSocketDataChannel(
      ConnectionID connectionID,
      std::weak_ptr<IDataChannelDelegate> delegate,
      std::shared_ptr<diamond::client::analytics::IAnalyticsManager>
          analyticsManager = nullptr);
  WebSocketDataChannel(const WebSocketDataChannel& other) = delete;
  WebSocketDataChannel(WebSocketDataChannel&& other) = default;
  WebSocketDataChannel& operator=(const WebSocketDataChannel& other) = delete;
  WebSocketDataChannel& operator=(WebSocketDataChannel&& other) = default;
  ~WebSocketDataChannel() override;

  void connect(const diamond::engine::DataChannelRequest& request) override;
  void disconnect(void) override;
  bool connected(void) const override;
  void sendRequest(const diamond::engine::DataChannelRequest& request) override;
  void subscribeRequest(
      const diamond::engine::DataChannelRequest& request) override;

#pragma mark - IWebSocketClientDelegate

  void connectionOpenHandler(void) override;
  void connectionMessageHandler(
      const WebSocketMessageType type,
      const std::string& payload) override;
  void connectionFailHandler(const std::string& error) override;
  void connectionCloseHandler(const std::string& reason) override;

#pragma mark IFBGraphAccessTokenProvider

  const std::string& fbGraphAccessToken(void) const override;

 private:
  /// Helper to send connection/disconnection response with possible error.
  void sendConnectionResponse(
      const diamond::engine::DataChannelConnectionStatus status,
      std::string error = "");

  std::unique_ptr<IWebSocketClient> client_;
  std::shared_ptr<diamond::client::analytics::IAnalyticsManager>
      analyticsManager_;
  std::string url_; // Store the URL for analytics logging

  WebSocketStatus status_ = WebSocketStatus::Created;

};

} // namespace diamond::dataChannel
