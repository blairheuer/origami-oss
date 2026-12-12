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

#import "DECodeEditorJavaScriptLanguageService.h"

#import <ViewUtils/DECodeEditorRegexSyntaxTokenGenerator.h>

@implementation DECodeEditorJavaScriptLanguageService

NS_INLINE NSArray<NSString *> *DEJavaScriptKeywords()
{
  static NSArray<NSString *> *keywords = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    keywords = @[
      @"abstract", @"arguments",  @"await",        @"boolean",   @"break",    @"byte",    @"case",       @"catch",
      @"char",     @"class",      @"const",        @"continue",  @"debugger", @"default", @"delete",     @"do",
      @"double",   @"else",       @"enum",         @"eval",      @"export",   @"extends", @"false",      @"final",
      @"finally",  @"float",      @"for",          @"function",  @"goto",     @"if",      @"implements", @"import",
      @"in",       @"instanceof", @"int",          @"interface", @"let",      @"long",    @"native",     @"new",
      @"null",     @"package",    @"private",      @"protected", @"public",   @"return",  @"short",      @"static",
      @"super",    @"switch",     @"synchronized", @"this",      @"throw",    @"throws",  @"transient",  @"true",
      @"try",      @"typeof",     @"var",          @"void",      @"volatile", @"while",   @"with",       @"yield"
    ];
  });
  return keywords;
}

NS_INLINE NSArray<NSString *> *DEJavaScriptBuiltinGlobals()
{
  static NSArray<NSString *> *globals = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    globals = @[
      @"Array",        @"ArrayBuffer",    @"Boolean",    @"DataView",
      @"Date",         @"Error",          @"EvalError",  @"Float32Array",
      @"Float64Array", @"Function",       @"Int8Array",  @"Int16Array",
      @"Int32Array",   @"JSON",           @"Map",        @"Math",
      @"Number",       @"Object",         @"Promise",    @"Proxy",
      @"RangeError",   @"ReferenceError", @"Reflect",    @"RegExp",
      @"Set",          @"String",         @"Symbol",     @"SyntaxError",
      @"TypeError",    @"URIError",       @"Uint8Array", @"Uint8ClampedArray",
      @"Uint16Array",  @"Uint32Array",    @"WeakMap",    @"WeakSet",
      @"console"
    ];
  });
  return globals;
}

- (NSArray<id<DECodeEditorSyntaxTokenGenerator>> *)syntaxTokenGenerators
{
  NSString *const keywordRegex =
    [NSString stringWithFormat:@"\\b(%@)\\b", [DEJavaScriptKeywords() componentsJoinedByString:@"|"]];
  NSString *const builtinGlobalsRegex =
    [NSString stringWithFormat:@"\\b(%@)\\b", [DEJavaScriptBuiltinGlobals() componentsJoinedByString:@"|"]];
  return @[
    // Keywords
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:keywordRegex
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeKeyword}],
    // Values
    [[DECodeEditorRegexSyntaxTokenGenerator alloc]
      initWithRegex:@R"(("[^"]*"|'[^']*'|\b\d*\.?\d+\b|\btrue\b|\bfalse\b))"
      semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeValue}],
    // Strings
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"\"(.*?)\""
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeValue}],
    // Function names
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"\\b[a-zA-Z_][a-zA-Z0-9_]*(?=\\()"
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeFunction}],
    // Built-in globals (Promise, Array, Math, JSON, etc.)
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:builtinGlobalsRegex
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal}],
    // Comments. We do these last so even if it's also a keyword, value etc. it will color correctly
    // Use negative lookbehind (?<!:) so :// in URLs inside strings doesn't match as a comment.
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"(?<!:)//.*|/\\*.*?\\*/"
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeComment}],
  ];
}

@end
