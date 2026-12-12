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

#import "DRMainColorSpace.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DRMainColorSpace

#if !TARGET_OS_IPHONE
// Get the Color Space profile based on the current Main Display.
static NSColorSpace *_Nullable currentColorSpace()
{
  NSScreen *mainScreen = [NSScreen mainScreen];
  return [mainScreen colorSpace];
}

#endif

+ (instancetype)deviceColorSpace
{
  static DRMainColorSpace *mainColorSpace;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    mainColorSpace = [[self alloc] init];
    if (mainColorSpace) {
#if !TARGET_OS_IPHONE
      NSColorSpace *colorSpace = currentColorSpace();
      if (!colorSpace) {
        colorSpace = [NSColorSpace sRGBColorSpace];
      }
      mainColorSpace->_colorSpace = colorSpace;
#endif
    }
  });
  return mainColorSpace;
}

- (void)useScreenColorSpace
{
#if !TARGET_OS_IPHONE
  NSColorSpace *colorSpace = currentColorSpace();
  if (!colorSpace) {
    colorSpace = [NSColorSpace sRGBColorSpace];
  }
  _colorSpace = colorSpace;
#endif
}

- (void)useGenericColorSpace
{
#if !TARGET_OS_IPHONE
  _colorSpace = [NSColorSpace sRGBColorSpace];
#endif
}

@end

NS_ASSUME_NONNULL_END
