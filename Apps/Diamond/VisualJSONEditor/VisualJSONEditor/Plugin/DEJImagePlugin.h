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

#import "DEJTypePlugin.h"

NS_ASSUME_NONNULL_BEGIN

/// Recognized image formats for base64-encoded image strings.
typedef NS_ENUM(NSInteger, DEJImageFormat) {
  DEJImageFormatUnknown = 0,
  DEJImageFormatPNG,
  DEJImageFormatJPEG,
  DEJImageFormatWebP,
};

/**
 * Plugin for displaying base64-encoded image values.
 *
 * Detects PNG, JPEG, and WebP images by inspecting the first few bytes of the
 * decoded base64 data. Displays a small thumbnail in the cell and a larger
 * preview in a popover when the user double-clicks.
 *
 * Image decoding happens on a background queue to keep the outline view
 * responsive for large files (classic table-view-with-images pattern).
 */
@interface DEJImagePlugin : NSObject <DEJTypePlugin>

/// Detects the image format from a base64-encoded string by decoding a prefix
/// and inspecting magic bytes. Returns DEJImageFormatUnknown if not an image.
+ (DEJImageFormat)imageFormatForBase64String:(NSString *)base64String;

/// Returns a human-readable name for the given format (e.g. "PNG", "JPEG").
+ (NSString *)nameForImageFormat:(DEJImageFormat)format;

@end

NS_ASSUME_NONNULL_END
