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

#import "DEPreferencesObservationManager.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DiamondPreferences/DEPreferences.h>

@implementation DEPreferencesObservationManager {
  NSMutableDictionary<NSString *, NSPointerArray *> *_keyToObserversMap;
  NSMutableDictionary<NSString *, id> *_previous;
  BOOL _observingNotification;
}

+ (instancetype)sharedInstance
{
  static DEPreferencesObservationManager *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [DEPreferencesObservationManager new];
    sharedInstance->_keyToObserversMap = [NSMutableDictionary new];
  });
  return sharedInstance;
}

- (void)dealloc
{
  _keyToObserversMap = nil;
  [self _updateNotificationObservation];
}

- (void)_preferencesDidUpdate
{
  // The NSNotificationCenter observation might be called on a background thread. We are main-thread only
  if ([NSThread isMainThread]) {
    [self _preferencesDidUpdateMainThread];
  } else {
    dispatch_async(dispatch_get_main_queue(), ^{
      [self _preferencesDidUpdateMainThread];
    });
  }
}

- (void)_preferencesDidUpdateMainThread
{
  DEReportMustFixIfNotMainThread();
  [_keyToObserversMap enumerateKeysAndObjectsUsingBlock:^(
                        NSString *_Nonnull key, NSPointerArray *_Nonnull observersPointerArray, BOOL *_Nonnull stop) {
    // Compute whether the value for the key has changed, cache, and update.
    const id previousValue = _previous[key];
    const id currentValue = [DEPreferences valueForKey:key];
    const BOOL changed = (previousValue != currentValue && ![previousValue isEqual:currentValue]);
    if (!changed) {
      // If not changed, then nothing to do for this preference.
      return;
    }

    // Store current value as previous for detecting subsequent changes.
    _previous[key] = currentValue;

    // Not get all the observers for this key and let them know that we updated.
    [observersPointerArray compact];
    NSArray<id<DEPreferencesObserver>> *observers = observersPointerArray.allObjects;
    for (id<DEPreferencesObserver> observer in observers) {
      // Value changed for the observed key, so add observer to set.
      [observer preferenceDidUpdate:key];
    }
  }];
}

- (void)addObserver:(id<DEPreferencesObserver>)observer
{
  if ([NSThread isMainThread]) {
    [self _addObserverMainThread:observer];
  } else {
    dispatch_async(dispatch_get_main_queue(), ^{
      [self _addObserverMainThread:observer];
    });
  }
}

- (void)_addObserverMainThread:(id<DEPreferencesObserver>)observer
{
  DEReportMustFixIfNotMainThread();
  for (NSString *const key in observer.preferenceKeysToObserve) {
    NSPointerArray *observersPointerArray = _keyToObserversMap[key];
    if (!observersPointerArray) {
      observersPointerArray = [NSPointerArray weakObjectsPointerArray];
      _keyToObserversMap[key] = observersPointerArray;
    }
    [observersPointerArray addPointer:(void *)observer];
  }

  [self _updateNotificationObservation];
}

- (void)removeObserver:(id<DEPreferencesObserver>)observer
{
  if ([NSThread isMainThread]) {
    [self _removeObserverMainThread:observer];
  } else {
    dispatch_async(dispatch_get_main_queue(), ^{
      [self _removeObserverMainThread:observer];
    });
  }
}

- (void)_removeObserverMainThread:(id<DEPreferencesObserver>)observer
{
  DEReportMustFixIfNotMainThread();
  for (NSString *const key in observer.preferenceKeysToObserve) {
    NSPointerArray *const observersPointerArray = _keyToObserversMap[key];
    // Find the index to remove.
    NSUInteger removeIdx = NSNotFound;
    for (NSUInteger idx = 0; idx < observersPointerArray.count; ++idx) {
      if ([observersPointerArray pointerAtIndex:idx] == (__bridge void *_Nullable)(observer)) {
        removeIdx = idx;
        break;
      }
    }
    if (removeIdx == NSNotFound) {
      continue;
    }
    // Remove observer, compact, and remove from map if now empty.
    [observersPointerArray removePointerAtIndex:removeIdx];
    [observersPointerArray compact];
    if (observersPointerArray.count == 0) {
      [_keyToObserversMap removeObjectForKey:key];
    }
  }

  [self _updateNotificationObservation];
}

#pragma mark - NSNotificationCenter

- (void)_updateNotificationObservation
{
  const BOOL hasObservers = _keyToObserversMap.count != 0;
  if (hasObservers) {
    if (!_observingNotification) {
      // Has observers, but not currently observing the notification, so set that up.
      _observingNotification = YES;

      // NOTE: This observation key will fire whenever any user default changes for the app, which includes
      // lower level items that we won't care about. You can technically supply the key you want to observe,
      // but I have not found that to reliably fire. So instead we observe all changes and then determine
      // ourselves which keys changed and which observers need notifying.
      [[NSNotificationCenter defaultCenter] addObserver:self
                                               selector:@selector(_preferencesDidUpdate)
                                                   name:NSUserDefaultsDidChangeNotification
                                                 object:nil];
    }

    // Grab the current values for all observed keys
    _previous = [NSMutableDictionary new];
    [_keyToObserversMap enumerateKeysAndObjectsUsingBlock:^(
                          NSString *_Nonnull key, NSPointerArray *_Nonnull observersPointerArray, BOOL *_Nonnull stop) {
      _previous[key] = [DEPreferences valueForKey:key];
    }];
  } else if (!hasObservers && _observingNotification) {
    // Has no observers, but currently observing the notification, so tear that down.
    _observingNotification = NO;

    [[NSNotificationCenter defaultCenter] removeObserver:self];

    _previous = nil;
  }
}

@end
