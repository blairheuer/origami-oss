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

#include "DataChannelUtils.h"

namespace diamond::engine {

ConnectionResponseInfo connectionResponseInfo(
    const std::vector<DataChannelResponse>& responses) {
  ConnectionResponseInfo connectionInfo;
  if (!responses.empty()) {
    // We should only have one connection response at a time, but handle as if
    // there could be multiple just in case.
    for (const auto& response : responses) {
      if (!response.error.empty()) {
        // If we have an error, assume the connection is broken and stop
        // processing any other responses.
        connectionInfo.error = response.error;
        connectionInfo.connected = false;
        break;
      } else {
        switch (response.connection.status) {
          case DataChannelConnectionStatus::UNKNOWN:
            // Ignore, we shouldn't get this and should be an error elsewhere
            // if we could.
            break;
          case DataChannelConnectionStatus::CONNECTED:
            // Note that we have connected, but do not stop processing
            // responses in case an error is in another response.
            connectionInfo.connected = true;
            // Make sure the error is cleared if not already set.
            if (!connectionInfo.error.has_value()) {
              connectionInfo.error = "";
            }
            break;
          case DataChannelConnectionStatus::DISCONNECTED:
            // Note that we have disconnected and ignore everything else.
            connectionInfo.connected = false;
            // Make sure the error is cleared if not already set.
            if (!connectionInfo.error.has_value()) {
              connectionInfo.error = "";
            }
            break;
          case DataChannelConnectionStatus::ERROR:
            // This is just sending an error, we don't know about the state of
            // the connection.
            connectionInfo.error = response.error;
            break;
        }
      }
    }
  }
  return connectionInfo;
}

} // namespace diamond::engine
