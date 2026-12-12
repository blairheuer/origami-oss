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

#include <DeviceClient/gps/ILocationManager.h>

namespace diamond::client::apple {
class LocationManagerImpl final : public diamond::client::ILocationManager,
                                  public diamond::client::ILocationObserver,
                                  public std::enable_shared_from_this<LocationManagerImpl> {
public:
  void onLocationUpdate(const diamond::engine::LocationInfo &locationInfo) override;

protected:
  void startImp() override;
  void stopImp() override;
};
} // namespace diamond::client::apple
