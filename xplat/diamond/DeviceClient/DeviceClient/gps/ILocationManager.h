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

#include <DeviceClient/gps/ILocationObserver.h>
#include <folly/container/F14Map.h>

namespace diamond::client {
class ILocationManager {
 public:
  ~ILocationManager() = default;
  void start();
  void stop();
  bool isStarted();

  void stopIfNoObservers();
  void addObserver(std::weak_ptr<ILocationObserver> observer);
  void removeObserver(std::weak_ptr<ILocationObserver> observer);
  void updateLocationInfo(diamond::engine::LocationInfo locationInfo);
  const diamond::engine::LocationInfo& locationInfo();

 protected:
  virtual void startImp() = 0;
  virtual void stopImp() = 0;

 private:
  bool isStarted_{false};
  diamond::engine::LocationInfo locationInfo_;

  void notifyObserversUpdatedLocation(void);

  folly::F14FastMap<DIdentifier, std::weak_ptr<ILocationObserver>> observers_;
};
} // namespace diamond::client
