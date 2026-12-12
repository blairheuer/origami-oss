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

NS_ASSUME_NONNULL_BEGIN

/// Process-wide setup for playing prototypes, and the player settings shown in Settings.
@interface DVPlayerEnvironment : NSObject

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// Call once at launch: registers the device sensors and outputs prototypes use, and lets
/// prototypes play audio.
+ (void)configure;

/// Shaking the device opens the prototype options menu.
@property (class, nonatomic) BOOL shakeOpensMenu;

/// Tapping with several fingers opens the prototype options menu.
@property (class, nonatomic) BOOL multiFingerTapOpensMenu;

/// The number of fingers for the tap (2 to 5).
@property (class, nonatomic) NSUInteger numberOfFingersToOpenMenu;

/// Show the exit gesture tip when a prototype opens.
@property (class, nonatomic) BOOL showsExitTip;

@end

NS_ASSUME_NONNULL_END
