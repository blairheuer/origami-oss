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

#import "DEOrigamiAIStyles.h"

#import <AppKit/AppKit.h>

#import "NSColor+DEColors.h"

NSColor *DEOrigamiAIGradientBackgroundColor(CGSize size, CGFloat alpha)
{
  NSGradient *const gradient = [[NSGradient alloc] initWithColors:[NSColor deOrigamiAIGradientColorsWithAlpha:alpha]];
  NSImage *const gradientImage = [NSImage imageWithSize:size
                                                flipped:NO
                                         drawingHandler:^BOOL(NSRect dstRect) {
                                           [gradient drawInRect:dstRect angle:45];
                                           return YES;
                                         }];
  return [NSColor colorWithPatternImage:gradientImage];
}
