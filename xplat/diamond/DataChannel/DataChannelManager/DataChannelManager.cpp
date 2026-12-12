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

#include "DataChannelManager.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/dispatch/Queue.h>
#include <folly/MapUtil.h>

namespace diamond::dataChannel {

using namespace diamond::engine;

class DataChannelManager::PrivateKey {};

DataChannelManager::DataChannelManager(
    DataChannelManager::PrivateKey,
    std::shared_ptr<diamond::dispatch::IQueue> workQueue)
    : workQueue_(std::move(workQueue)) {};

std::shared_ptr<DataChannelManager> DataChannelManager::create(void) {
  auto pk = DataChannelManager::PrivateKey();
  return std::make_shared<DataChannelManager>(
      pk,
      diamond::dispatch::Queue::global(
          diamond::dispatch::IQueue::QoS::Background));
}

void DataChannelManager::registerFactory(
    std::unique_ptr<IDataChannelFactory> factory) {
  const auto service = factory->service();
  if (factories_.contains(service)) {
    DEReportMustFix(
        "Attempted to register factory for service %s that was already registered.",
        EnumNameDataChannelService(service));
    return;
  }
  factories_[service] = std::move(factory);
}

void DataChannelManager::handleRequests(
    const diamond::engine::DataChannelRequestMap& requestsMap) {
  if (requestsMap.empty()) {
    return;
  }

  workQueue_->async([this, requestsMap = requestsMap] {
    for (const auto& [connectionID, eventToRequestsMap] : requestsMap) {
      for (const auto& [event, requests] : eventToRequestsMap) {
        switch (event) {
          case engine::DataChannelEvent::UNKNOWN:
            DEReportMustFix(
                "Unexpected UNKNOWN request(s). The request(s) is not well formed.");
            break;
          case engine::DataChannelEvent::CONNECTION:
            for (const auto& request : requests) {
              this->handleConnectionRequest(request);
            }
            break;
          case engine::DataChannelEvent::SEND:
            this->handleSendRequests(connectionID, requests);
            break;
          case engine::DataChannelEvent::RECEIVE:
            DEReportMustFix(
                "You should not be able to make a RECEIVE request; only as a response.");
            break;
          case engine::DataChannelEvent::SUBSCRIBE:
            for (const auto& request : requests) {
              this->handleSubscribeRequest(connectionID, request);
            }
            break;
        }
      }
    }
  });
}

void DataChannelManager::handleConnectionRequest(
    const diamond::engine::DataChannelRequest& request) {
  // Helper to respond with an error message when failed.
  const auto failWithResponse = [this, &request](std::string error) {
    addResponse({
        .context = request.context,
        .error = std::move(error),
        .connection =
            {
                .status =
                    diamond::engine::DataChannelConnectionStatus::DISCONNECTED,
            },
    });
  };

  const auto& channel = channelForConnectionID(request.context.connectionID);
  if (request.connection.action == DataChannelConnectionAction::CONNECT) {
    // Request to connect to a channel.
    if (channel) {
      DEReportMustFix(
          "Should not send a CONNECT request to connect when already connected.");
      failWithResponse("Already connected.");
      return;
    }

    const auto& factory = factoryForService(request.connection.service);
    if (!factory) {
      DEReportMustFix(
          "No factory registered for service %s to handle connection request.",
          EnumNameDataChannelService(request.connection.service));
      failWithResponse("Service not supported.");
      return;
    }

    auto newChannel =
        factory->create(request.context.connectionID, weak_from_this());
    if (!newChannel) {
      DEReportMustFix(
          "Failed CONNECT request because factory did not return a new channel.");
      failWithResponse("Connection failed.");
      return;
    }

    // Tell the channel to connect; it is responsible for responding at this
    // point.
    newChannel->connect(request);

    // Store the channel.
    channels_[request.context.connectionID] = std::move(newChannel);
  } else if (
      request.connection.action == DataChannelConnectionAction::DISCONNECT) {
    // Request to disconnect from a channel.
    if (!channel) {
      DEReportMustFix(
          "Should not send a CONNECT request to disconnect when not connected.");
      failWithResponse("Already disconnected.");
      return;
    }

    // Tell the channel to disconnect. It is responsible for responding at this
    // point.
    channel->disconnect();

    // Remove the channel
    channels_.erase(request.context.connectionID);
  } else {
    DEReportMustFix(
        "Unknown connection action %s for connection request.",
        EnumNameDataChannelConnectionAction(request.connection.action));
  }
}

void DataChannelManager::handleSendRequests(
    const diamond::dataChannel::ConnectionID& connectionID,
    const std::vector<diamond::engine::DataChannelRequest>& requests) {
  // Make sure we actually have requests.
  if (requests.empty()) {
    return;
  }

  // Find the channel
  const auto& channel = channelForConnectionID(connectionID);
  if (!channel || !channel->connected()) {
    // Attempted to send to a channel that does not exist or is not connected.
    addResponse({
        .context =
            {
                .connectionID = connectionID,
                .event = diamond::engine::DataChannelEvent::CONNECTION,
            },
        .error = "Sent to a closed connection.",
        .connection =
            {
                .status = diamond::engine::DataChannelConnectionStatus::ERROR,
            },
    });
    return;
  }

  // Send the requests. It is responsible for returning a response if there is
  // an issue.
  channel->sendRequests(requests);
}

void DataChannelManager::handleSubscribeRequest(
    const diamond::dataChannel::ConnectionID& connectionID,
    const diamond::engine::DataChannelRequest& request) {
  // Find the channel
  const auto& channel = channelForConnectionID(connectionID);
  if (!channel || !channel->connected()) {
    // Attempted to send to a channel that does not exist or is not connected.
    addResponse({
        .context =
            {
                .connectionID = connectionID,
                .event = diamond::engine::DataChannelEvent::CONNECTION,
            },
        .error = "Subscribe to a closed connection.",
        .connection =
            {
                .status = diamond::engine::DataChannelConnectionStatus::ERROR,
            },
    });
    return;
  }

  channel->subscribeRequest(request);
}

diamond::engine::DataChannelResponseMap DataChannelManager::getResponses(void) {
  std::lock_guard<std::mutex> l(responseMutex_);

  // Swap to clear out the stored responses and return them.
  diamond::engine::DataChannelResponseMap responses;
  std::swap(responses, responses_);
  return responses;
}

void DataChannelManager::restart(void) {
  // First, make sure that we disconnect all channels before clearing them.
  // They should call disconnect in their destructors, but we cannot trust them.
  // This may trigger responses, but we will clear those below afterwards.
  for (auto& [_, channel] : channels_) {
    channel->disconnect();
  }
  channels_.clear();

  // Now clear out any responses that we had before or generated while
  // disconnecting.
  std::lock_guard<std::mutex> l(responseMutex_);
  responses_.clear();
}

void DataChannelManager::setFBGraphAccessTokenProvider(
    std::weak_ptr<IFBGraphAccessTokenProvider> fbGraphAccessTokenProvider) {
  fbGraphAccessTokenProvider_ = std::move(fbGraphAccessTokenProvider);
}

const std::string& DataChannelManager::fbGraphAccessToken(void) const {
  static std::string emptyAccessToken;
  if (auto fbGraphAccessTokenProvider = fbGraphAccessTokenProvider_.lock()) {
    return fbGraphAccessTokenProvider->fbGraphAccessToken();
  }
  return emptyAccessToken;
}

void DataChannelManager::addResponse(
    diamond::engine::DataChannelResponse response) {
  addResponses({std::move(response)});
}

void DataChannelManager::addResponses(
    std::vector<diamond::engine::DataChannelResponse> responses) {
  std::lock_guard<std::mutex> l(responseMutex_);

  for (auto&& response : responses) {
    DataChannelMapInsert(responses_, std::move(response));
  }
}

const std::unique_ptr<IDataChannelFactory>&
DataChannelManager::factoryForService(
    diamond::engine::DataChannelService service) {
  static std::unique_ptr<IDataChannelFactory> nullDataChannelFactory = nullptr;
  return folly::get_ref_default(factories_, service, nullDataChannelFactory);
}

const std::shared_ptr<IDataChannel>& DataChannelManager::channelForConnectionID(
    const diamond::dataChannel::ConnectionID& connectionID) {
  static std::shared_ptr<IDataChannel> nullDataChannel = nullptr;
  return folly::get_ref_default(channels_, connectionID, nullDataChannel);
}

} // namespace diamond::dataChannel
