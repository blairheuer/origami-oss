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

#import <Foundation/Foundation.h>

#import <DeviceClient/gps/ILocationObserver.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/location_info.h>

NS_ASSUME_NONNULL_BEGIN

@class DRLocationManager;

//! Supplies observers with updates when the user's location changes.
@protocol DRLocationManagerObserver <NSObject>

- (void)locationManager:(DRLocationManager *)locationManager
  locationInfoHasBeenUpdated:(diamond::engine::LocationInfo &)locationInfo;

@end

//! Wrapper for CLLocationManager to work on both macOS, this class supplies observers with the current location (as well as a string describing it).
@interface DRLocationManager : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)sharedInstance;

- (void)addObserver:(id<DRLocationManagerObserver>)observer;
- (void)removeObserver:(id<DRLocationManagerObserver>)observer;
- (void)addCppObserver:(std::weak_ptr<diamond::client::ILocationObserver>)observer;
- (void)removeCppObserver:(std::weak_ptr<diamond::client::ILocationObserver>)observer;
@end

NS_ASSUME_NONNULL_END
