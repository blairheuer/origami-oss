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

#include <cstddef>
#include <memory>
#include <string>

#include <diamond/foundation/unstructured.h>

#include "IWebSocketClientDelegate.h"

namespace diamond::dataChannel {

/// This is the interface that different WebSocket clients need to
/// implement to be able to be called from WebSocketDataChannel.
class IWebSocketClient {
 public:
  virtual ~IWebSocketClient() = default;

  /// Starts connecting; the delegate later receives open or fail. Returns
  /// false if the connection could not be started.
  virtual bool connect(
      IWebSocketClientDelegate* const delegate,
      const std::string& url,
      const diamond::engine::Unstructured::Map& headers) = 0;
  /// Closes the connection. The delegate receives no more callbacks.
  virtual void disconnect(void) = 0;

  virtual bool send(
      void const* payload,
      const size_t len,
      const WebSocketMessageType type) = 0;
};

/// Returns the WebSocket client for the current platform.
std::unique_ptr<IWebSocketClient> makeWebSocketClient(void);

} // namespace diamond::dataChannel
