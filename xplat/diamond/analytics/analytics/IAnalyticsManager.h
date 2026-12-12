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

#include <string>

namespace diamond::client::analytics {

/// Interface for analytics logging Data Channel events.
class IAnalyticsManager {
 public:
  virtual ~IAnalyticsManager() = default;

  virtual void logWebSocketConnected(
      const std::string& endpoint,
      const std::string& connectionID) = 0;
  virtual void logWebSocketDisconnected(
      const std::string& endpoint,
      const std::string& connectionID,
      const std::string& error) = 0;
};

} // namespace diamond::client::analytics
