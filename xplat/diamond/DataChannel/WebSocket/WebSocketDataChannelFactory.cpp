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

#include "WebSocketDataChannelFactory.h"

#include <diamond/WebSocket/WebSocketDataChannel.h>

namespace diamond::dataChannel {

WebSocketDataChannelFactory::WebSocketDataChannelFactory(
    std::shared_ptr<diamond::client::analytics::IAnalyticsManager>
        analyticsManager)
    : analyticsManager_(std::move(analyticsManager)) {}

diamond::engine::DataChannelService WebSocketDataChannelFactory::service(
    void) const {
  return diamond::engine::DataChannelService::WEBSOCKET;
}

std::shared_ptr<IDataChannel> WebSocketDataChannelFactory::create(
    ConnectionID connectionID,
    std::weak_ptr<IDataChannelDelegate> delegate) const {
  return std::make_shared<WebSocketDataChannel>(
      std::move(connectionID), std::move(delegate), analyticsManager_);
}

} // namespace diamond::dataChannel
