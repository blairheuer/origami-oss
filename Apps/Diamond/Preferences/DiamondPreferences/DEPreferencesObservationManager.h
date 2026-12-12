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

#import <DiamondPreferences/DEPreferencesObserver.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPreferencesObservationManager : NSObject

/**
 A shared instance of DEPreferencesObservationManager to handle all observerations.
 @return The shared instance.
 */
+ (instancetype)sharedInstance;

/**
 Adds preference change observer. The id<DEPreferencesObserver> specifies which keys to observe.
 @param observer The observer to add.
 */
- (void)addObserver:(id<DEPreferencesObserver>)observer;

/**
 Remove preference change observer.
 @param observer The observer to remove.
 */
- (void)removeObserver:(id<DEPreferencesObserver>)observer;

@end

NS_ASSUME_NONNULL_END
