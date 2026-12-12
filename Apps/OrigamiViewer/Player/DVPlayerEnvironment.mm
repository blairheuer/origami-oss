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

#import "DVPlayerEnvironment.h"

#import <algorithm>

#import <AVFoundation/AVFoundation.h>

#import <DiamondPreferences/DEPreferences.h>
#import <Log/DLog.h>
#import <Renderer/DeviceClientFactoryImpl.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DVPlayerEnvironment

+ (void)configure
{
  diamond::client::apple::DeviceClientFactoryImpl::registerFactory();
  NSError *error = nil;
  if (![[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:&error]) {
    DLogDebug(@"Audio playback will not work: %@", error.localizedDescription);
  }
}

+ (BOOL)shakeOpensMenu
{
  return DEPreferences.rageShakeEnabled;
}

+ (void)setShakeOpensMenu:(BOOL)value
{
  DEPreferences.rageShakeEnabled = value;
}

+ (BOOL)multiFingerTapOpensMenu
{
  return DEPreferences.multiFingerTapToExitEnabled;
}

+ (void)setMultiFingerTapOpensMenu:(BOOL)value
{
  DEPreferences.multiFingerTapToExitEnabled = value;
}

+ (NSUInteger)numberOfFingersToOpenMenu
{
  return DEPreferences.numberOfTouchesRequiredToExitPrototype;
}

+ (void)setNumberOfFingersToOpenMenu:(NSUInteger)value
{
  DEPreferences.numberOfTouchesRequiredToExitPrototype = std::clamp<NSUInteger>(value, 2, 5);
}

+ (BOOL)showsExitTip
{
  return DEPreferences.showInformationBeforeOpeningPrototype;
}

+ (void)setShowsExitTip:(BOOL)value
{
  DEPreferences.showInformationBeforeOpeningPrototype = value;
}

@end

NS_ASSUME_NONNULL_END
