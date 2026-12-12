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

#include "IDeviceClientFactory.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/utils/xlog.h>
#define LOG_TAG "DeviceClientFactory"
#define ENABLE_DLOG 1

namespace diamond::client {
std::shared_ptr<IDeviceClientFactory> IDeviceClientFactory::sharedInstance_ =
    nullptr;
bool IDeviceClientFactory::is_test = false;

void IDeviceClientFactory::setSharedInstance(
    std::shared_ptr<IDeviceClientFactory> sharedInstance) {
  // This should only be assigned once
  if (!IDeviceClientFactory::is_test) {
    if (sharedInstance_ != nullptr) {
      DLOGWTF("shared instance already exists");
    }
    DEReportMustFixIf(
        sharedInstance_ != nullptr,
        "IDeviceClientFactory can only have it's shared istance set once");
  }
  sharedInstance_ = std::move(sharedInstance);
};

std::shared_ptr<DeviceClient> IDeviceClientFactory::_createDeviceClient(
    const DeviceClientType type,
    std::shared_ptr<analytics::IAnalyticsManager> analyticsManager) {
  DEReportMustFix(
      "Must override IDeviceClientFactory::_createDeviceClient in subclasses.");
  return nullptr;
}

std::shared_ptr<DeviceClient> IDeviceClientFactory::createDeviceClient(
    const DeviceClientType type,
    std::shared_ptr<analytics::IAnalyticsManager> analyticsManager) {
  DEReportMustFixIf(
      sharedInstance_ == nullptr,
      "IDeviceClientFactory::setSharedInstance was never called to setup the default IDeviceClientFactory, so cannot create a device client");
  return sharedInstance_->_createDeviceClient(
      type, std::move(analyticsManager));
}
} // namespace diamond::client
