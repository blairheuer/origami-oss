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

#import "DEColorPickerCommon.h"

#import <Common/DRMainColorSpace.h>

NSColor *colorFromRGBA(const diamond::engine::rgba &color, BOOL ignoreAlpha)
{
  CGFloat sRGBComponents[4] = {color.r, color.g, color.b, ignoreAlpha ? 1.0 : color.a};
  NSColorSpace *colorSpace = [[DRMainColorSpace deviceColorSpace] colorSpace];
  return [DRColor colorWithColorSpace:colorSpace components:sRGBComponents count:4];
}

NSColor *colorFromHSVA(const diamond::engine::hsva &color, BOOL ignoreAlpha)
{
  return [NSColor colorWithHue:color.h saturation:color.s brightness:color.v alpha:ignoreAlpha ? 1.0 : color.a];
}
