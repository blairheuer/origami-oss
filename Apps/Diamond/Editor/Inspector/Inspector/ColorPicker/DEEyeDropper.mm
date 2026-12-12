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

#import "DEEyeDropper.h"

#import <Common/DRColor+MainColorSpace.h>
#import <diamond/foundation/color_utils.h>

@implementation DEEyeDropper {
  NSColorSampler *_colorSampler;
}
+ (instancetype)eyeDropper
{
  return [DEEyeDropper new];
}

- (void)open
{
  _colorSampler = [NSColorSampler new];
  auto __weak weakSelf = self;
  [_colorSampler showSamplerWithSelectionHandler:^(NSColor *_Nullable selectedColor) {
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }
    if (selectedColor) {
      CGFloat r = 0, g = 0, b = 0, a = 0;
      NSColor *rgbColor = [DRColor convertToRGBGeneric:selectedColor];
      [rgbColor getRed:&r green:&g blue:&b alpha:&a];
      diamond::engine::rgba color = {
        .r = static_cast<diamond::engine::Float>(r),
        .g = static_cast<diamond::engine::Float>(g),
        .b = static_cast<diamond::engine::Float>(b),
        .a = static_cast<diamond::engine::Float>(a),
      };
      [strongSelf->_delegate colorChanged:diamond::engine::RGBATOHSVA(color)];
    }
    strongSelf->_colorSampler = nil;
  }];
}

@end
