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

#import <vector>

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Semantic types are a way to map to specific theme attributes while remaining agnostic.
 These are designed around most programming languages but anything could be added here to do
 custom coloring based on regex etc.
 */
typedef NS_ENUM(NSUInteger, DECodeEditorSyntaxTokenSemanticType) {
  // This is just regular text, no styling
  DECodeEditorSyntaxTokenSemanticTypeStandardContent,

  DECodeEditorSyntaxTokenSemanticTypeKeyword,
  DECodeEditorSyntaxTokenSemanticTypeValue,
  DECodeEditorSyntaxTokenSemanticTypeFunction,
  DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal,
  DECodeEditorSyntaxTokenSemanticTypeComment,

  // This can be stacked to create multiple font sizes
  DECodeEditorSyntaxTokenSemanticTypeLargerFont,
  DECodeEditorSyntaxTokenSemanticTypeLargerFontX2,
  DECodeEditorSyntaxTokenSemanticTypeLargerFontX3,
};

/**
 Represents a range and attributes to apply to a token in text.
 This is a struct so there's less overhead of making NSObjects
 since we will likely have a long list of tokens to apply as formatting
 */
struct DECodeEditorSyntaxToken {
  NSRange tokenRange = {NSNotFound, 0};
  std::vector<DECodeEditorSyntaxTokenSemanticType> types = {};
};

NS_ASSUME_NONNULL_END
