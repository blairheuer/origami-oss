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

#import "NSColor+Hex.h"

#if !TARGET_OS_IPHONE
@implementation NSColor (Hex)

- (NSString *)de_hexStringValue
{
  const BOOL isRgbColor = self.colorSpace.colorSpaceModel == NSColorSpaceModelRGB;
  NSColor *rgbColor = isRgbColor ? self : [self colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
  uint8_t red = round(rgbColor.redComponent * 0xFF);
  uint8_t green = round(rgbColor.greenComponent * 0xFF);
  uint8_t blue = round(rgbColor.blueComponent * 0xFF);
  return [NSString stringWithFormat:@"#%02X%02X%02X", red, green, blue];
}

@end

#endif
