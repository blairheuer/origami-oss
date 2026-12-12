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

#import "DRLocationManager.h"

#import <CoreLocation/CoreLocation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/foundation/dmath.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRLocationManager () <CLLocationManagerDelegate>
@end

using namespace diamond::client;
@implementation DRLocationManager {
  CLLocationManager *_locationManager;
  CLGeocoder *_geocoder;

  NSHashTable<id<DRLocationManagerObserver>> *_observerHashTable;

  diamond::engine::LocationInfo _locationInfo;
  bool _isUpdatingLocation;

  std::vector<std::weak_ptr<ILocationObserver>> _observers;
}

+ (instancetype)sharedInstance
{
  static DRLocationManager *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[DRLocationManager alloc] init];
  });
  return sharedInstance;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _locationManager = [CLLocationManager new];
  _locationManager.delegate = self;

  _geocoder = [CLGeocoder new];

  _observerHashTable = [NSHashTable weakObjectsHashTable];

  _isUpdatingLocation = NO;

  return self;
}

#pragma mark - Location Fetching

- (void)_startUpdatingLocation
{
  // Already updating, nothing to do.
  if (_isUpdatingLocation) {
    return;
  }

  if (_locationInfo.authorized) {
    // Authorized, so make sure that we are requesting location.
    [_locationManager startUpdatingLocation];
    _isUpdatingLocation = YES;
  } else {
    // Not authorized, so request authorization and then we will start updating.
#if TARGET_OS_IPHONE
    [_locationManager requestWhenInUseAuthorization];
#else
    // macOS only supports querying for Authorized (vs. when in use).
    [_locationManager requestAlwaysAuthorization];
#endif
  }
}

- (void)_stopUpdatingLocation
{
  // Not updating, nothing to do.
  if (!_isUpdatingLocation) {
    return;
  }

  [_locationManager stopUpdatingLocation];
  _isUpdatingLocation = NO;
}

#pragma mark - CLLocationManagerDelegate

- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)manager
{
  // macOS only supports querying for Authorized (vs. when in use).
#if TARGET_OS_IPHONE
  _locationInfo.authorized = (manager.authorizationStatus == kCLAuthorizationStatusAuthorizedWhenInUse);
#else
  _locationInfo.authorized = (manager.authorizationStatus == kCLAuthorizationStatusAuthorizedAlways);
#endif

  if (_locationInfo.authorized) {
    // Start updating now that we are authorized.
    [self _startUpdatingLocation];
  } else {
    // Authorization failed, so not updating.
    _isUpdatingLocation = NO;
  }
}

- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray<CLLocation *> *)locations
{
  [self updateLocation:locations.firstObject];
}

- (void)updateLocation:(nullable CLLocation *)currentLocation
{
  if (currentLocation == nil) {
    _locationInfo.longitude = 0.0f;
    _locationInfo.latitude = 0.0f;
    _locationInfo.currentLocationName = "";
  } else {
    _locationInfo.longitude = diamond::engine::killNaNs(currentLocation.coordinate.longitude);
    _locationInfo.latitude = diamond::engine::killNaNs(currentLocation.coordinate.latitude);

    // If we get a location, try to find its name as well using CLGeocoder.
    auto __weak weakSelf = self;
    [_geocoder reverseGeocodeLocation:currentLocation
                    completionHandler:^(NSArray<CLPlacemark *> *_Nullable placemarks, NSError *_Nullable error) {
                      auto strongSelf = weakSelf;
                      if (strongSelf == nil) {
                        return;
                      }

                      CLPlacemark *currentPlacemark = placemarks.firstObject;
                      if (currentPlacemark != nil) {
                        strongSelf->_locationInfo.currentLocationName = diamond::fromNSString(currentPlacemark.name);
                      } else {
                        DECReportWarning(@"Unable to geocode location: %@. Error: %@", currentLocation, error);
                        strongSelf->_locationInfo.currentLocationName = "";
                      }

                      [strongSelf _notifyLocationInfoChanged];
                    }];
  }

  [self _notifyLocationInfoChanged];
}

- (void)locationManagerDidPauseLocationUpdates:(CLLocationManager *)manager
{
  // If we are paused, make sure that we try to start again.
  _isUpdatingLocation = NO;
}

- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error
{
  DEReportWarning(@"Unable to get current location. Error: %@", error);
}

#pragma mark - Observers

- (void)addObserver:(id<DRLocationManagerObserver>)observer
{
  [_observerHashTable addObject:observer];

  // Make sure that observer gets current location info
  [observer locationManager:self locationInfoHasBeenUpdated:_locationInfo];

  // Start updating location if observers
  [self _maybeStartUpdatingLocation];
}

- (void)_maybeStopUpdatingLocation
{
  if (_observers.empty() && _observerHashTable.allObjects.count == 0) {
    [self _stopUpdatingLocation];
  }
}

- (void)_maybeStartUpdatingLocation
{
  if (!_observers.empty() || _observerHashTable.allObjects.count > 0) {
    [self _startUpdatingLocation];
  }
}

- (void)addCppObserver:(std::weak_ptr<ILocationObserver>)observer
{
  _observers.push_back(observer);
  if (auto obs = observer.lock()) {
    obs->onLocationUpdate(_locationInfo);
  }

  [self _maybeStartUpdatingLocation];
}

- (void)removeObserver:(id<DRLocationManagerObserver>)observer
{
  [_observerHashTable removeObject:observer];

  // Stop updating location if no more observers
  [self _maybeStopUpdatingLocation];
}

- (void)removeCppObserver:(std::weak_ptr<ILocationObserver>)observer
{
  _observers.erase(std::remove_if(_observers.begin(),
                                  _observers.end(),
                                  [observer](std::weak_ptr<ILocationObserver> p) {
                                    std::shared_ptr<ILocationObserver> obs = observer.lock();
                                    std::shared_ptr<ILocationObserver> item = p.lock();
                                    if (obs && item) {
                                      return obs == item;
                                    }
                                    return false;
                                  }),
                   _observers.end());
  [self _maybeStopUpdatingLocation];
}

- (void)_notifyLocationInfoChanged
{
  [_observerHashTable.allObjects
    enumerateObjectsUsingBlock:^(id<DRLocationManagerObserver> observer, NSUInteger idx, BOOL *stop) {
      [observer locationManager:self locationInfoHasBeenUpdated:self->_locationInfo];
    }];

  for (auto &observer : _observers) {
    if (auto obs = observer.lock()) {
      obs->onLocationUpdate(_locationInfo);
    }
  }
}

@end

NS_ASSUME_NONNULL_END
