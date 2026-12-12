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

#import "DRColor+MainColorSpace.h"

#import "DRMainColorSpace.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DRColor (MainColorSpace)

+ (DRColor *)colorWithMainColorSpaceRed:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue alpha:(CGFloat)alpha
{
#if TARGET_OS_IPHONE
  return [DRColor colorWithDisplayP3Red:red green:green blue:blue alpha:alpha];
#else
  CGFloat sRGBComponents[4] = {red, green, blue, alpha};
  NSColorSpace *colorSpace = [[DRMainColorSpace deviceColorSpace] colorSpace];
  return [DRColor colorWithColorSpace:colorSpace components:sRGBComponents count:4];
#endif
}

#if !TARGET_OS_IPHONE

+ (DRColor *)convertToRGBGeneric:(DRColor *)color
{
  NSColor *convertedColor;

  // Making this initial conversion makes sure that we have a NSColorTypeComponentBased type of color
  // And not having exceptions thrown when trying to access the components or the color space.
  convertedColor = [color colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];

  // However is possible for some type of colors (NSColorTypeCatalog) cannot be converted to a RGB colorSpace
  // If that's the case then fallback to a clear color.
  if (!convertedColor) {
    convertedColor = [NSColor clearColor];
  }

  // Make sure to save this values as generic RGB to be able to do the proper color conversions later.
  CGFloat sRGBComponents[4];
  [convertedColor getComponents:(CGFloat *)&sRGBComponents];
  return [NSColor colorWithColorSpace:[NSColorSpace genericRGBColorSpace] components:sRGBComponents count:4];
}

+ (DRColor *)colorWithMainColorSpace:(DRColor *)color
{
  NSColor *convertedColor = [DRColor convertToRGBGeneric:color];
  CGFloat r, g, b, a;
  [convertedColor getRed:&r green:&g blue:&b alpha:&a];
  return [DRColor colorWithMainColorSpaceRed:r green:g blue:b alpha:a];
}

#endif

@end

NS_ASSUME_NONNULL_END
