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

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"
#include <DeviceClient/IDeviceClientFactory.h>
#pragma clang diagnostic pop

namespace diamond::client::apple {
class DeviceClientFactoryImpl final : public IDeviceClientFactory {
public:
  static void registerFactory();

protected:
  std::shared_ptr<DeviceClient>
  _createDeviceClient(const diamond::client::DeviceClientType type,
                      std::shared_ptr<analytics::IAnalyticsManager> analyticsManager) override;

private:
  static std::shared_ptr<ILocationManager> sharedLocationManager_;
};
} // namespace diamond::client::apple
