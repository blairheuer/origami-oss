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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

@interface DECharacterToOpacityFormatter : NSObject

- (BOOL)characterIsValidDigit:(unichar)character;

/* This method accepts a digit (0-9) and formats it as opacity based on the following:
 * If no digit has been pressed for a certain amount of time the opacity will = digit * 10
 *   - (e.g. 10, 20, 30). If 0 is pressed the opacity will be 100%.
 * If another digit is passed in within the time window then the value of this digit is added to the result:
 *   - (e.g. 10 + 6 = 16). If 0 is pressed again then the opacity will go to 0%.
 *
 * Finally the result is converted to floating point (0-1) and returned.
 */
- (CGFloat)appendCharacterAndFormatAsOpacity:(unichar)character;

@end
