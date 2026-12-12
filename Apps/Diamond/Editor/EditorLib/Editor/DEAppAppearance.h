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

#import <Utils/DDefines.h>

typedef NS_ENUM(NSUInteger, DEAppAppearance) {
  DEAppAppearanceLightMode = 0,
  DEAppAppearanceDarkMode = 1,
  DEAppAppearanceSystemDefault = 2,
};

NS_ASSUME_NONNULL_BEGIN

@protocol DEAppAppearanceObserver;

#pragma mark - DEAppAppearanceManager

/// Monitors and updates the app whenever appearance should change based on preference or system.
@interface DEAppAppearanceManager : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)sharedInstance;

/// Call to begin monitoring of app and system preferences.
- (void)beginMonitoring;

/// Call to begin monitoring of app and system preferences.
- (void)endMonitoring;

/// Register to get callbacks whenever app apperance is updated. Will be called back on main thread.
- (void)addObserver:(id<DEAppAppearanceObserver>)observer;

/// Unregister from getting callbacks whenever app appearance is updated. Will be called back on main thread.
- (void)removeObserver:(id<DEAppAppearanceObserver>)observer;

@end

#pragma mark - DEAppAppearanceObserver

/// Observes updates to the apps appearance.
@protocol DEAppAppearanceObserver <NSObject>

- (void)appAppearanceDidChange;

@end

NS_ASSUME_NONNULL_END
