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

#include "WebSocketDataChannel.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/unstructured_parser.h>
#include <diamond/utils/string.h>
#include <folly/io/IOBuf.h>


namespace diamond::dataChannel {


WebSocketDataChannel::WebSocketDataChannel(
    ConnectionID connectionID,
    std::weak_ptr<IDataChannelDelegate> delegate,
    std::shared_ptr<diamond::client::analytics::IAnalyticsManager>
        analyticsManager)
    : IDataChannel(std::move(connectionID), std::move(delegate)),
      analyticsManager_(std::move(analyticsManager)) {}

WebSocketDataChannel::~WebSocketDataChannel() {
  disconnect();
}

void WebSocketDataChannel::connect(
    const diamond::engine::DataChannelRequest& request) {
  if (status_ != WebSocketStatus::Created) {
    return;
  }

  status_ = WebSocketStatus::Connecting;

  url_ = request.connection.address;
  client_ = makeWebSocketClient();
  if (!client_ ||
      !client_->connect(this, url_, request.channelSpecificInfo.asMap())) {
    status_ = WebSocketStatus::Disconnected;
    sendConnectionResponse(
        diamond::engine::DataChannelConnectionStatus::DISCONNECTED,
        "Failed to make connection.");
    return;
  }

  // NOTE: We will next send a connection response of success or fail in the
  // handlers.
}

void WebSocketDataChannel::disconnect(void) {
  if (client_ != nullptr) {
    client_->disconnect();
  }

  if (status_ == WebSocketStatus::Connected) {
    sendConnectionResponse(
        diamond::engine::DataChannelConnectionStatus::DISCONNECTED);
  }

  status_ = WebSocketStatus::Disconnected;
}

bool WebSocketDataChannel::connected(void) const {
  return client_ != nullptr && status_ == WebSocketStatus::Connected;
}

void WebSocketDataChannel::sendRequest(
    const diamond::engine::DataChannelRequest& request) {
  // Ignore if not connected. Should have sent back an error higher up already
  // and not reached here.
  if (!connected()) {
    return;
  }

  WebSocketMessageType type = WebSocketMessageType::Text;
  std::string textPayload;
  const void* binaryPayload = nullptr;
  size_t binarySize = 0;

  switch (request.send.content.type) {
    case engine::DataChannelContentType::UNKNOWN:
      DEReportMustFix("Attempted to send data with UNKNOWN content type.");
      return;
    case engine::DataChannelContentType::TEXT:
      type = WebSocketMessageType::Text;
      textPayload = request.send.content.text;
      break;
    case engine::DataChannelContentType::JSON: {
      type = WebSocketMessageType::Text;
      const auto& json = request.send.content.json;
      textPayload = json.asString();
      break;
    }
    case engine::DataChannelContentType::RAW_DATA: {
      type = WebSocketMessageType::Binary;
      const auto& rawData = request.send.content.rawData;
      binaryPayload = rawData.getData();
      binarySize = rawData.getLength();
      break;
    }
  }

  switch (type) {
    case WebSocketMessageType::Text:
      client_->send(textPayload.data(), textPayload.size(), type);
      break;
    case WebSocketMessageType::Binary:
      client_->send(binaryPayload, binarySize, type);
      break;
  }
}

void WebSocketDataChannel::subscribeRequest(
    const diamond::engine::DataChannelRequest& /* request */) {
  DEReportMustFix(
      "WebSocket does not have a subscription event, this must be developer's error");
}

void WebSocketDataChannel::connectionOpenHandler(void) {
  status_ = WebSocketStatus::Connected;

  sendConnectionResponse(
      diamond::engine::DataChannelConnectionStatus::CONNECTED);
}

void WebSocketDataChannel::connectionMessageHandler(
    const WebSocketMessageType type,
    const std::string& payload) {
  diamond::engine::DataChannelContent content;
  switch (type) {
    case WebSocketMessageType::Text: {

      // Assume the content type is text.
      auto contentType = diamond::engine::DataChannelContentType::TEXT;
      // But if it quacks like a duck and looks like a duck, its JSON?
      if (diamond::string::starts_with(payload, "{") &&
          diamond::string::ends_with(payload, "}")) {
        contentType = diamond::engine::DataChannelContentType::JSON;
      }

      // Set the content type and grab the content based on it.
      content.type = contentType;
      switch (contentType) {
        case engine::DataChannelContentType::UNKNOWN:
          DEReportMustFix(
              "Attempted to receive data with UNKNOWN content type.");
          return;
        case engine::DataChannelContentType::TEXT:
          content.text = payload;
          break;
        case engine::DataChannelContentType::JSON: {
          auto parsed = diamond::engine::parseJSONToUnstructured(payload);
          if (parsed.has_value()) {
            content.json = *parsed;
          } else {
            content.json = diamond::engine::Unstructured::emptyMap();
          }
          break;
        }
        case engine::DataChannelContentType::RAW_DATA: {
          auto ioBuf = folly::IOBuf::copyBuffer(payload.data(), payload.size());
          content.rawData = diamond::engine::RawData(std::move(ioBuf));
          break;
        }
      }
      break;
    }
    case WebSocketMessageType::Binary:
      DEReportMustFix("Unhandled binary WebSocket message.");
      return;
  }

  addResponse({
      .context =
          {
              .connectionID = connectionID(),
              .event = diamond::engine::DataChannelEvent::RECEIVE,
          },
      .receive =
          {
              .content = std::move(content),
          },
  });
}

void WebSocketDataChannel::connectionFailHandler(const std::string& error) {
  sendConnectionResponse(
      diamond::engine::DataChannelConnectionStatus::DISCONNECTED,
      error.empty() ? std::string("Connection Failed") : error);

  status_ = WebSocketStatus::Disconnected;
}

void WebSocketDataChannel::connectionCloseHandler(const std::string& reason) {
  if (status_ == WebSocketStatus::Connected) {
    sendConnectionResponse(
        diamond::engine::DataChannelConnectionStatus::DISCONNECTED, reason);
  }

  status_ = WebSocketStatus::Disconnected;
}

void WebSocketDataChannel::sendConnectionResponse(
    const diamond::engine::DataChannelConnectionStatus status,
    std::string error) {
  addResponse({
      .context =
          {
              .connectionID = connectionID(),
              .event = diamond::engine::DataChannelEvent::CONNECTION,
          },
      .error = error,
      .connection =
          {
              .status = status,
          },
  });

  if (analyticsManager_) {
    if (status == diamond::engine::DataChannelConnectionStatus::DISCONNECTED) {
      analyticsManager_->logWebSocketDisconnected(
          url_, to_string(connectionID()), error);
    } else if (
        status == diamond::engine::DataChannelConnectionStatus::CONNECTED) {
      analyticsManager_->logWebSocketConnected(url_, to_string(connectionID()));
    }
  }
}

const std::string& WebSocketDataChannel::fbGraphAccessToken(void) const {
  static std::string emptyAccessToken;
  if (auto delegate = delegate_.lock()) {
    return delegate->fbGraphAccessToken();
  } else {
    DEReportMustFix(
        "Unable to get Facebook Graph access token for WebSocketDataChannel because no delegate found.");
    return emptyAccessToken;
  }
}

} // namespace diamond::dataChannel
