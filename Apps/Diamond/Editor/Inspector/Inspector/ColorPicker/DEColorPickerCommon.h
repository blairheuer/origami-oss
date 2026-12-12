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

#import <AppKit/AppKit.h>
#import <diamond/foundation/color_utils.h>

@protocol DERGBAChange <NSObject>

- (void)colorChanged:(diamond::engine::hsva)color;

@end

/// convenience method to convert rgba to NSColor
/// @param ignoreAlpha when set to yes, it always returns the opaque version of the color.
NSColor *colorFromRGBA(const diamond::engine::rgba &color, BOOL ignoreAlpha);

/// convenience method to convert hsva to NSColor
/// @param ignoreAlpha when set to yes, it always returns the opaque version of the color.
NSColor *colorFromHSVA(const diamond::engine::hsva &color, BOOL ignoreAlpha);
