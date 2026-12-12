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

/**
 * Plugin for editing hex color values (#RRGGBB or #RRGGBBAA format).
 *
 * This plugin recognizes string values that match hex color format and provides
 * a color swatch with an editable hex text field. Clicking the swatch opens the
 * system color panel.
 */
@interface DEJColorPlugin : NSObject <DEJTypePlugin>

/// Converts a hex color string to NSColor. Returns nil if invalid format.
+ (nullable NSColor *)colorFromHexString:(NSString *)hexString;

/// Converts an NSColor to hex string format (#RRGGBB or #RRGGBBAA).
+ (NSString *)hexStringFromColor:(NSColor *)color includeAlpha:(BOOL)includeAlpha;

@end

NS_ASSUME_NONNULL_END
