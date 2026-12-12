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
#include <vector>

#include <diamond/DataChannel/IDataChannel.h>
#include <diamond/DataChannel/IDataChannelDelegate.h>
#include <diamond/DataChannel/IDataChannelFactory.h>
#include <diamond/dispatch/IQueue.h>
#include <diamond/foundation/DataChannelMap.h>
#include <diamond/foundation/DataChannel_generated.h>
#include <diamond/foundation/IFBGraphAccessTokenProvider.h>
#include <folly/container/F14Map.h>
#include <folly/memory/not_null.h>

namespace diamond::dataChannel {

using diamond::client::IFBGraphAccessTokenProvider;

/// This handles all requests and responses for DataChannels. You must
/// create this and register a factory for every type of service you
/// expect to handle. Then you pass requests to it and get any responses
/// back from it on every frame.
class DataChannelManager
    : public IDataChannelDelegate,
      public std::enable_shared_from_this<DataChannelManager> {
  // Mechanism to avoid people creating this except through our static helper.
  class PrivateKey;

 public:
  /// Create a DataChannelManager with this so that you can always be sure it
  /// is a shared_ptr and thus can be passed as a weak_ptr<IDataChannelDelegate>
  /// to IDataChannels that it owns.
  static std::shared_ptr<DataChannelManager> create(void);

  explicit DataChannelManager(
      PrivateKey,
      std::shared_ptr<diamond::dispatch::IQueue> workQueue);
  ~DataChannelManager() override = default;

  /// Registers a factory to handle a service. You cannot have multiple
  /// factories provide channels for the same service.
  void registerFactory(std::unique_ptr<IDataChannelFactory> factory);

  /// Handles all the requests. This can involve spinning up new channels
  /// using the registered factories for the services or sending messages
  /// to existing channels.
  void handleRequests(const diamond::engine::DataChannelRequestMap& requests);

  /// Returns all the pending responses since the last time this was called.
  /// This will clear out the responses and return them to the caller.
  diamond::engine::DataChannelResponseMap getResponses(void);

  /// Resets the requests/responses, but does not clear factories.
  void restart(void);

  /// Sets the Facebook Graph access token provider to use if needed for
  /// injecting.
  void setFBGraphAccessTokenProvider(
      std::weak_ptr<IFBGraphAccessTokenProvider> fbGraphAccessTokenProvider);

#pragma mark - IDataChannelDelegate

  /// Adds responses to return the next time responses are read.
  void addResponses(
      std::vector<diamond::engine::DataChannelResponse> responses) override;

  /// Returns the Facebook Graph access token.
  const std::string& fbGraphAccessToken(void) const override;

 private:
  folly::not_null_shared_ptr<diamond::dispatch::IQueue> workQueue_;

  /// Handles a CONNECTION request.
  void handleConnectionRequest(
      const diamond::engine::DataChannelRequest& request);

  /// Handles SEND requests for the same connectionID.
  void handleSendRequests(
      const diamond::dataChannel::ConnectionID& connectionID,
      const std::vector<diamond::engine::DataChannelRequest>& requests);

  /// Handles SUBSCRIBE request.
  void handleSubscribeRequest(
      const diamond::dataChannel::ConnectionID& connectionID,
      const diamond::engine::DataChannelRequest& request);

  /// Adds a response to return the next time responses are read.
  void addResponse(diamond::engine::DataChannelResponse response);

  /// Returns the factory for the service, if one exists.
  const std::unique_ptr<IDataChannelFactory>& factoryForService(
      const diamond::engine::DataChannelService service);

  /// All the registered factories to handle requests for difference services.
  folly::F14FastMap<
      diamond::engine::DataChannelService,
      std::unique_ptr<IDataChannelFactory>>
      factories_;

  /// Returns the channel for the connectionID, if one exists.
  const std::shared_ptr<IDataChannel>& channelForConnectionID(
      const diamond::dataChannel::ConnectionID& connectionID);

  /// All the channels that are actively handling requests/responses.
  folly::F14FastMap<ConnectionID, std::shared_ptr<IDataChannel>> channels_;

  /// Mutex to guard touching the responses.
  mutable std::mutex responseMutex_;

  /// All the pending responses.
  diamond::engine::DataChannelResponseMap responses_;

  /// Delegate to ask for the Facebook Graph access token if needed for
  /// injection.
  std::weak_ptr<IFBGraphAccessTokenProvider> fbGraphAccessTokenProvider_;
};

} // namespace diamond::dataChannel
