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

#include "IDataChannel.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/utils/xlog.h>

#define LOG_TAG "IDataChannel"
#define ENABLE_DLOG 1

namespace diamond::dataChannel {

IDataChannel::IDataChannel(
    ConnectionID connectionID,
    std::weak_ptr<IDataChannelDelegate> delegate)
    : delegate_(std::move(delegate)), connectionID_(std::move(connectionID)) {}

const ConnectionID& IDataChannel::connectionID(void) const {
  return connectionID_;
}

void IDataChannel::sendRequests(
    const std::vector<diamond::engine::DataChannelRequest>& requests) {
  // Default implementation just calls the single sendRequest() method that has
  // to be overridden.
  for (const auto& request : requests) {
    sendRequest(request);
  }
}

void IDataChannel::addResponse(diamond::engine::DataChannelResponse response) {
  addResponses({std::move(response)});
}

void IDataChannel::addResponses(
    std::vector<diamond::engine::DataChannelResponse> responses) {
  if (auto delegate = delegate_.lock()) {
    delegate->addResponses(std::move(responses));
  } else {
    DEReportMustFix(
        "Unable to add responses for DataChannel because no delegate found.");
  }
}
} // namespace diamond::dataChannel
