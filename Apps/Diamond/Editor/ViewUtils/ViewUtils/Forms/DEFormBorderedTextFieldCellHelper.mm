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

#import "DEFormBorderedTextFieldCellHelper.h"

#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

@implementation DEFormBorderedTextFieldCellHelper

+ (CGRect)rectForRect:(CGRect)rect withFont:(NSFont *)font
{
  return [DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:font verticalPadding:-1];
}

+ (CGRect)rectForRect:(CGRect)rect withFont:(NSFont *)font verticalPadding:(CGFloat)verticalPadding
{
  NSLayoutManager *manager = [NSLayoutManager new];
  // Adds padding and vertically aligns text!
  rect = CGRectInset(rect, 4, 0);
  rect.origin.y = (rect.size.height / 2) - ([manager defaultLineHeightForFont:font] / 2) + verticalPadding;
  return rect;
}

+ (void)drawCustomHairlineInView:(NSView *)controlView
{
  const CGFloat width = 1.f / controlView.de_backingScaleFactor;
  NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:CGRectInset(controlView.bounds, width, width)
                                                       xRadius:4
                                                       yRadius:4];
  path.lineWidth = width;
  [[NSColor deUIBlack25] setStroke];
  [path stroke];
}

@end
