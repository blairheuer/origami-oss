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

#import <TargetConditionals.h>

#import <Foundation/Foundation.h>

#if TARGET_OS_OSX

#import <AppKit/AppKit.h>

@interface NSImage (DEAdditions)

/// Scales the image size up/down based on the scale.
- (NSImage *)imageScaled:(CGFloat)scale;

/// Resizes the image to the given pixel (not point) size.
- (NSImage *)withSize:(CGSize)size;

/// Returns the image after calling setTemplate: on it.
- (NSImage *)withTemplate:(BOOL)isTemplate;

@end

#endif
