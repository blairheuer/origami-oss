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

#import <Common/DPlatformDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRColor (MainColorSpace)

// Get the color using the user's main display color profile
+ (DRColor *)colorWithMainColorSpaceRed:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue alpha:(CGFloat)alpha;

#if !TARGET_OS_IPHONE

// Converts the color to generic RGB regardless if the color comes from a non-rgb type, this is the proper way to save a color
+ (DRColor *)convertToRGBGeneric:(DRColor *)color;

// Converts a proper generic RGB color to the user's main display color profile.
+ (DRColor *)colorWithMainColorSpace:(DRColor *)color;

#endif

@end

NS_ASSUME_NONNULL_END
