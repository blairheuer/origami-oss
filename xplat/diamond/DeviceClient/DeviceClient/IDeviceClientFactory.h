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

#include <DeviceClient/DeviceClient.h>
#include <diamond/analytics/IAnalyticsManager.h>

namespace diamond::client {
enum class DeviceClientType : uint8_t {
  Viewer,
  Preview,
  Canvas,
  Test,
};

class IDeviceClientFactory {
 public:
  static void setSharedInstance(
      std::shared_ptr<IDeviceClientFactory> sharedInstance);
  static std::shared_ptr<DeviceClient> createDeviceClient(
      const DeviceClientType type,
      std::shared_ptr<analytics::IAnalyticsManager> analyticsManager);
  static bool is_test;

 protected:
  virtual std::shared_ptr<DeviceClient> _createDeviceClient(
      const DeviceClientType type,
      std::shared_ptr<analytics::IAnalyticsManager> analyticsManager);

 private:
  static std::shared_ptr<IDeviceClientFactory> sharedInstance_;
};
} // namespace diamond::client
