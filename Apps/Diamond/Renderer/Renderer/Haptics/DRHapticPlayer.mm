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

#import "DRHapticPlayer.h"

using diamond::engine::HapticType;

#if TARGET_OS_IPHONE

#import <AudioToolbox/AudioToolbox.h>
#import <CoreHaptics/CoreHaptics.h>
#import <UIKit/UIKit.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRHapticPlayer {
  diamond::engine::HapticType _type;
  UIFeedbackGenerator *_Nullable _generator;
  CHHapticEngine *_Nullable _hapticEngine;
  JSONObj *_Nullable _customPattern;
}

- (void)setHapticType:(diamond::engine::HapticType)hapticType
{
  if (_type == hapticType) {
    return;
  }

  _type = hapticType;

  _generator = nil;

  switch (hapticType) {
    case HapticType::iOS_Selection: {
      _generator = [UISelectionFeedbackGenerator new];
      break;
    }
    case HapticType::iOS_ImpactLight: {
      _generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
      break;
    }
    case HapticType::iOS_ImpactMedium: {
      _generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
      break;
    }
    case HapticType::iOS_ImpactHeavy: {
      _generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
      break;
    }
    case HapticType::iOS_NotificationSuccess:
    case HapticType::iOS_NotificationWarning:
    case HapticType::iOS_NotificationError: {
      _generator = [UINotificationFeedbackGenerator new];
      break;
    }
    case HapticType::iOS_CustomHapticPattern: {
      if (!_hapticEngine) {
        NSError *initError = nil;
        NSError *startError = nil;
        _hapticEngine = [[CHHapticEngine alloc] initAndReturnError:&initError];
        if (initError != nil) {
          NSLog(@"CHHapticEngine failed to initialize with error %@", initError);
        }

        [_hapticEngine startAndReturnError:&startError];
        if (startError != nil) {
          NSLog(@"CHHapticEngine failed to start with error %@", startError);
        }
      }
      break;
    }
    case HapticType::Vibrate:
    case HapticType::macOS_Alignment:
    case HapticType::macOS_LevelChange:
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::HapticType, hapticType);
      break;
  }

  [_generator prepare];
}

- (void)setCustomPattern:(diamond::engine::Unstructured)customPattern
{
  _customPattern = DESafeDictionary(diamond::jsonFromUnstructured(customPattern));
}

- (void)playWithFrameNumber:(diamond::engine::FrameNumber)frameNumber
{
  _lastPlayFrameNumber = frameNumber;

  switch (_type) {
    case HapticType::Vibrate: {
      AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
      return;
    }
    case HapticType::iOS_Selection: {
      [(UISelectionFeedbackGenerator *)_generator selectionChanged];
      return;
    }
    case HapticType::iOS_ImpactLight: {
      [(UIImpactFeedbackGenerator *)_generator impactOccurred];
      return;
    }
    case HapticType::iOS_ImpactMedium: {
      [(UIImpactFeedbackGenerator *)_generator impactOccurred];
      return;
    }
    case HapticType::iOS_ImpactHeavy: {
      [(UIImpactFeedbackGenerator *)_generator impactOccurred];
      return;
    }
    case HapticType::iOS_NotificationSuccess: {
      [(UINotificationFeedbackGenerator *)_generator notificationOccurred:UINotificationFeedbackTypeSuccess];
      return;
    }
    case HapticType::iOS_NotificationWarning: {
      [(UINotificationFeedbackGenerator *)_generator notificationOccurred:UINotificationFeedbackTypeWarning];
      return;
    }
    case HapticType::iOS_NotificationError: {
      [(UINotificationFeedbackGenerator *)_generator notificationOccurred:UINotificationFeedbackTypeError];
      return;
    }
    case HapticType::iOS_CustomHapticPattern: {
      if (!_customPattern) {
        return;
      }
      NSError *playError = nil;

      NSData *data = [NSJSONSerialization dataWithJSONObject:_customPattern options:0 error:&playError];
      if (playError != nil || data == nil) {
        NSLog(@"Unable to serialize AHAP data to JSON %@", playError);
        return;
      }
      [_hapticEngine playPatternFromData:data error:&playError];
      if (playError != nil) {
        NSLog(@"CHHapticEngine failed to play custom pattern with error %@", playError);
      }
      return;
    }
    case HapticType::macOS_Alignment:
    case HapticType::macOS_LevelChange:
      return;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::HapticType, _type);
  }
}

@end

NS_ASSUME_NONNULL_END

#elif TARGET_OS_OSX

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRHapticPlayer {
  diamond::engine::HapticType _type;
}

- (void)setHapticType:(diamond::engine::HapticType)hapticType
{
  _type = hapticType;
}

- (void)setCustomPattern:(diamond::engine::Unstructured)customPattern
{
  // Do nothing, not supported in mac
}

- (void)playWithFrameNumber:(diamond::engine::FrameNumber)frameNumber
{
  _lastPlayFrameNumber = frameNumber;

  switch (_type) {
    case HapticType::Vibrate:
    case HapticType::iOS_CustomHapticPattern:
    default:
      break;

    case HapticType::iOS_Selection:
    case HapticType::iOS_NotificationSuccess:
    case HapticType::iOS_NotificationWarning:
    case HapticType::iOS_NotificationError:
    case HapticType::macOS_Alignment:
      [[NSHapticFeedbackManager defaultPerformer] performFeedbackPattern:NSHapticFeedbackPatternAlignment
                                                         performanceTime:NSHapticFeedbackPerformanceTimeDrawCompleted];
      return;

    case HapticType::iOS_ImpactLight:
    case HapticType::iOS_ImpactMedium:
    case HapticType::iOS_ImpactHeavy:
    case HapticType::macOS_LevelChange:
      [[NSHapticFeedbackManager defaultPerformer] performFeedbackPattern:NSHapticFeedbackPatternLevelChange
                                                         performanceTime:NSHapticFeedbackPerformanceTimeDrawCompleted];
      return;
  }
}

@end

NS_ASSUME_NONNULL_END

#else

NS_ASSUME_NONNULL_BEGIN

@implementation DRHapticPlayer

- (void)playWithFrameNumber:(diamond::engine::FrameNumber)frameNumber
{
  _lastPlayFrameNumber = frameNumber;
  // Unimplemented on other platforms
}

@end

NS_ASSUME_NONNULL_END

#endif
