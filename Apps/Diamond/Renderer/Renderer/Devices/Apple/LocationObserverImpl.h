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

#import <Foundation/Foundation.h>

#import <DeviceClient/gps/ILocationObserver.h>

// This class is a temporary wrapper class to allow
// objective-c to listen to a ILocationManager. This is
// needed because DREvaluator is still in Objective-C.
// Once, we convert DREvaluator is converted to C++
// Then we can just directly ILocationManager::addObserver

@protocol LocationObserverImplDelegate <NSObject>
- (void)onLocationUpdate:(const diamond::engine::LocationInfo &)locationInfo;
@end

namespace diamond::client::apple {
class LocationObserverImpl final : public ILocationObserver {
public:
  explicit LocationObserverImpl(id<LocationObserverImplDelegate>);
  void onLocationUpdate(const diamond::engine::LocationInfo &locationInfo) override;

private:
  __weak id<LocationObserverImplDelegate> delegate_;
};
} // namespace diamond::client::apple
