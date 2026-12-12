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

#include <cstdint>
#include <string>

namespace diamond::dataChannel {

enum class WebSocketMessageType : uint8_t {
  Text,
  Binary,
};

/// This is the interface for WebSocketDataChannel to implement so that the
/// different clients can report events back to it. Callbacks may arrive on
/// any thread.
class IWebSocketClientDelegate {
 public:
  virtual ~IWebSocketClientDelegate() = default;

  virtual void connectionOpenHandler(void) = 0;
  virtual void connectionMessageHandler(
      const WebSocketMessageType type,
      const std::string& payload) = 0;
  virtual void connectionFailHandler(const std::string& error) = 0;
  virtual void connectionCloseHandler(const std::string& reason) = 0;
};

} // namespace diamond::dataChannel
