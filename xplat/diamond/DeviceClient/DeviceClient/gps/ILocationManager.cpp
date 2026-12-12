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

#include "ILocationManager.h"

namespace diamond::client {
using namespace diamond::engine;

void ILocationManager::start() {
  if (isStarted_) {
    return;
  }

  isStarted_ = true;
  this->startImp();
  this->notifyObserversUpdatedLocation();
}

void ILocationManager::stop() {
  if (!isStarted_) {
    return;
  }

  isStarted_ = false;
  this->stopImp();
}

void ILocationManager::stopIfNoObservers() {
  for (auto& item : observers_) {
    if (auto obs = item.second.lock()) {
      // Has an observer
      return;
    }
  }

  this->stopImp();
}

bool ILocationManager::isStarted() {
  return isStarted_;
}

void ILocationManager::addObserver(std::weak_ptr<ILocationObserver> observer) {
  if (auto obs = observer.lock()) {
    if (observers_.find(obs->getHash()) == observers_.end()) {
      // Add observer only if it doesn't exist
      observers_[obs->getHash()] = obs;
      obs->onLocationUpdate(locationInfo_);
    }
  }
}

const diamond::engine::LocationInfo& ILocationManager::locationInfo() {
  return locationInfo_;
}

void ILocationManager::updateLocationInfo(
    diamond::engine::LocationInfo locationInfo) {
  if (locationInfo_ == locationInfo) {
    return;
  }

  locationInfo_ = std::move(locationInfo);

  notifyObserversUpdatedLocation();
}

void ILocationManager::removeObserver(
    std::weak_ptr<ILocationObserver> observer) {
  if (auto obs = observer.lock()) {
    observers_.erase(obs->getHash());
  }
}

void ILocationManager::notifyObserversUpdatedLocation(void) {
  if (!isStarted_) {
    return;
  }

  for (auto& item : observers_) {
    if (auto obs = item.second.lock()) {
      obs->onLocationUpdate(locationInfo_);
    }
  }
}
} // namespace diamond::client
