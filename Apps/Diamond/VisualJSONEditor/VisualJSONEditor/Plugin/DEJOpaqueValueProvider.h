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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Protocol for providing display information for opaque (non-JSON) values
 * in the Visual JSON Editor.
 *
 * The Visual JSON Editor is framework-agnostic and does not know about specific
 * types like DResourceReference. This protocol allows the host application
 * (e.g., Origami) to provide rendering information for opaque values without
 * introducing dependencies on engine-specific types.
 *
 * Implementors should check the value's type and return appropriate display
 * information. For example, Origami's implementation checks for DResourceReference
 * and returns thumbnails for IMAGE resources.
 */
@protocol DEJOpaqueValueProvider <NSObject>

/// Returns YES if this provider can display the given opaque value.
- (BOOL)canProvideDisplayForValue:(id)value;

/// Returns a human-readable label for the value (e.g., "Image", "Sound", "Video").
- (NSString *)displayLabelForValue:(id)value;

/// Returns an SF Symbol name for the value's type (e.g., "photo", "waveform", "film").
/// Used as a fallback icon when thumbnailForValue: returns nil.
- (nullable NSString *)sfSymbolNameForValue:(id)value;

/// Returns a small thumbnail image for the outline row cell, or nil if not available.
- (nullable NSImage *)thumbnailForValue:(id)value;

/// Returns a full-size image for the popover on click, or nil if not available.
- (nullable NSImage *)fullImageForValue:(id)value;

@end

NS_ASSUME_NONNULL_END
