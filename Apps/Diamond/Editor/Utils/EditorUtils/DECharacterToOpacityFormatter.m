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

#import "DECharacterToOpacityFormatter.h"

#import <Utils/NSTimer+DEWeakTarget.h>

@interface DECharacterToOpacityFormatter () {
  NSTimer *_combineValueThresholdTimer;
  CGFloat _currentDigitOpacityValue;
}
@end

@implementation DECharacterToOpacityFormatter

- (BOOL)characterIsValidDigit:(unichar)character
{
  // Check the ASCII code to ensure the character is a digit (0 - 9)
  return (character >= 48 && character <= 57);
}

- (CGFloat)appendCharacterAndFormatAsOpacity:(unichar)character
{
  // 48 is ASCII for 0 so this will convert ASCII to the range (0 - 9)
  unsigned short digitValue = character - 48;
  if (_combineValueThresholdTimer.isValid) {
    // Map 00 => 0% Opacity
    if (digitValue == 0 && _currentDigitOpacityValue == 100) {
      _currentDigitOpacityValue = 0;
    } else {
      _currentDigitOpacityValue += digitValue;
    }
  } else {
    _combineValueThresholdTimer = [NSTimer scheduledTimerWithTimeInterval:0.3
                                                               weakTarget:nil
                                                                 selector:nil
                                                                 userInfo:nil
                                                                  repeats:NO];
    if (digitValue == 0) {
      // Map 0 => 100% Opacity
      _currentDigitOpacityValue = 100;
    } else {
      _currentDigitOpacityValue = digitValue * 10;
    }
  }
  return _currentDigitOpacityValue / 100.f;
}

@end
