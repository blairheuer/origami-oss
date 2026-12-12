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

NS_ASSUME_NONNULL_BEGIN

using DECodeEditorAttributes = NSDictionary<NSAttributedStringKey, id>;

/**
 Represents a way to provide colors/fonts in a portable way. Themes should always use semantic colors,
 since the same theme will be applied in both light and dark modes.
 */
@protocol DECodeEditorTheme <NSObject>

#pragma mark - Configuration

/**
 This can be ignored by the theme but can also be used as a base to build other styles on top of
 */
- (void)setSuggestedFont:(NSFont *)font;

#pragma mark - Environment

- (NSColor *)backgroundColor;

#pragma mark - Line Numbers

- (NSColor *)lineNumberBackgroundColor;
- (NSColor *)lineNumberTextColor;

#pragma mark - Attributes

/**
 Returns the style for regular text insertion
 */
- (DECodeEditorAttributes *)typingAttributes;

/**
 Returns the style for values, could be numbers, strings, constants, etc.
 */
- (DECodeEditorAttributes *)valueAttributes;

/**
 Important words (e.g. "var", "const" etc.)
 */
- (DECodeEditorAttributes *)keywordAttributes;

/**
 Functions may mean different things in different languages but this is
 for important names that aren't builtin keywords
 */
- (DECodeEditorAttributes *)functionAttributes;

/**
 Built-in global identifiers (e.g. Promise, Array, Math, JSON, console).
 These get a distinct color from regular function names.
 */
- (DECodeEditorAttributes *)builtinGlobalAttributes;

/**
 Comments, annotations
 */
- (DECodeEditorAttributes *)commentAttributes;

@end

NS_ASSUME_NONNULL_END
