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

#include <diamond/DataChannel/IDataChannelFactory.h>
#include <diamond/analytics/IAnalyticsManager.h>

namespace diamond::dataChannel {

class WebSocketDataChannelFactory : public IDataChannelFactory {
 public:
  WebSocketDataChannelFactory() = default;
  explicit WebSocketDataChannelFactory(
      std::shared_ptr<diamond::client::analytics::IAnalyticsManager>
          analyticsManager);
  ~WebSocketDataChannelFactory() override = default;

  diamond::engine::DataChannelService service(void) const override;
  std::shared_ptr<IDataChannel> create(
      ConnectionID connectionID,
      std::weak_ptr<IDataChannelDelegate> delegate) const override;

 private:
  std::shared_ptr<diamond::client::analytics::IAnalyticsManager>
      analyticsManager_;
};

} // namespace diamond::dataChannel
