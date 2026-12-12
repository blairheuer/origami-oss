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

@class DEJNode;

NS_ASSUME_NONNULL_BEGIN

/**
 * Protocol for custom JSON type plugins.
 *
 * Plugins allow extending the editor with custom value types (e.g., Date, Color, URL).
 * Each plugin handles a specific type and provides custom editing UI.
 *
 * Example: A Date plugin could:
 * - Recognize ISO 8601 date strings
 * - Display them as formatted dates
 * - Provide a date picker for editing
 */
@protocol DEJTypePlugin <NSObject>

/// Unique identifier for this plugin (e.g., "com.meta.visualjsoneditor.date")
@property (nonatomic, readonly, copy) NSString *pluginIdentifier;

/// Display name shown in the Type dropdown (e.g., "Date")
@property (nonatomic, readonly, copy) NSString *typeName;

/// The underlying JSON type this plugin handles (typically String or Number)
@property (nonatomic, readonly) NSInteger underlyingJsonType;

/**
 * Returns YES if this plugin can handle the given value.
 *
 * @param value The JSON value to check (NSString, NSNumber, etc.)
 * @return YES if this plugin should handle displaying/editing this value
 */
- (BOOL)canHandleValue:(id)value;

/**
 * Returns a custom editor view for the given node.
 *
 * The returned view will be used in the Value column of the outline view.
 *
 * @param node The node to create an editor for
 * @return A view configured to edit this node's value, or nil to use default
 */
- (nullable NSView *)editorViewForNode:(DEJNode *)node;

/**
 * Returns a default value when creating a new node of this type.
 *
 * @return A valid JSON value (NSString, NSNumber, NSArray, NSDictionary, or NSNull)
 */
- (id)defaultValue;

/**
 * Parses a string representation into a value.
 *
 * @param string The string to parse
 * @return The parsed value, or nil if parsing fails
 */
- (nullable id)parseFromString:(NSString *)string;

/**
 * Converts a value to its string representation.
 *
 * @param value The value to convert
 * @return The string representation
 */
- (NSString *)stringFromValue:(id)value;

/**
 * Returns a display string for the value (may differ from stringFromValue:).
 *
 * For example, a Date plugin might store ISO 8601 but display "Jan 1, 2024".
 *
 * @param value The value to format
 * @return A user-friendly display string
 */
- (NSString *)displayStringForValue:(id)value;

/**
 * Returns the icon to show in the Type column.
 *
 * @return An SF Symbol name or nil to use default type icon
 */
- (nullable NSString *)typeIconSymbolName;

/**
 * Returns a validation error message if the value is invalid.
 *
 * @param value The value to validate
 * @return An error message, or nil if valid
 */
- (nullable NSString *)validationErrorForValue:(id)value;

@end

NS_ASSUME_NONNULL_END
