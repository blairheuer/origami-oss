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

#import "DECanvasMeasurementStyle.h"

#import <OrigamiStyles/NSColor+DEColors.h>

namespace canvas::measurements::style {
NSColor *lineColor()
{
  return [NSColor fbeCanvasMeasurementsColor];
}

NSColor *labelBackground()
{
  return [NSColor fbeCanvasMeasurementsColor];
}

NSColor *labelForeground()
{
  return [NSColor whiteColor];
}

NSDictionary<NSAttributedStringKey, id> *labelAttributes(CGFloat zoomScale)
{
  NSFont *font = [NSFont systemFontOfSize:ceilf(11.f / zoomScale)];
  NSMutableParagraphStyle *style = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
  style.alignment = NSTextAlignmentCenter;
  return @ {
    NSParagraphStyleAttributeName : style,
    NSFontAttributeName : font,
    NSForegroundColorAttributeName : labelForeground()
  };
}
} // namespace canvas::measurements::style
