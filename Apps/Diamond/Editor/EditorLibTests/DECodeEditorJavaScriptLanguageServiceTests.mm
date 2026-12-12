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

#import <XCTest/XCTest.h>

#import <ViewUtils/DECodeEditorJavaScriptLanguageService.h>
#import <ViewUtils/DECodeEditorSyntaxToken.h>
#import <ViewUtils/DECodeEditorSyntaxTokenGenerator.h>

@interface DECodeEditorJavaScriptLanguageServiceTests : XCTestCase
@end

@implementation DECodeEditorJavaScriptLanguageServiceTests {
  DECodeEditorJavaScriptLanguageService *_service;
  NSArray<id<DECodeEditorSyntaxTokenGenerator>> *_generators;
}

#pragma mark - Setup

- (void)setUp
{
  [super setUp];
  _service = [[DECodeEditorJavaScriptLanguageService alloc] init];
  _generators = [_service syntaxTokenGenerators];
}

- (void)tearDown
{
  _generators = nil;
  _service = nil;
  [super tearDown];
}

#pragma mark - Helpers

/// Applies all generators in order (last match wins for overlapping ranges)
/// and returns the effective semantic type at the given character offset.
- (DECodeEditorSyntaxTokenSemanticType)semanticTypeAtOffset:(NSUInteger)offset inText:(NSString *)text
{
  DECodeEditorSyntaxTokenSemanticType result = DECodeEditorSyntaxTokenSemanticTypeStandardContent;
  for (id<DECodeEditorSyntaxTokenGenerator> generator in _generators) {
    auto tokens = [generator generateTokensFromText:text];
    for (const auto &token : tokens) {
      if (NSLocationInRange(offset, token.tokenRange)) {
        result = token.types.front();
      }
    }
  }
  return result;
}

/// Returns the range of the first occurrence of substring in text.
- (NSRange)rangeOf:(NSString *)substring inText:(NSString *)text
{
  return [text rangeOfString:substring];
}

#pragma mark - Built-in Globals Tests

- (void)testPromiseHighlightedAsFunctionInDotAccess
{
  // Promise.resolve() — Promise is not followed by ( but should still be highlighted
  NSString *text = @"Promise.resolve()";
  NSRange range = [self rangeOf:@"Promise" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

- (void)testArrayHighlightedAsFunctionInDotAccess
{
  // Array.isArray(x) — Array should be highlighted even without (
  NSString *text = @"Array.isArray(x)";
  NSRange range = [self rangeOf:@"Array" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

- (void)testJSONHighlightedAsFunction
{
  NSString *text = @"var obj = JSON.parse(str)";
  NSRange range = [self rangeOf:@"JSON" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

- (void)testMathHighlightedAsFunction
{
  NSString *text = @"var x = Math.floor(3.14)";
  NSRange range = [self rangeOf:@"Math" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

- (void)testConsoleHighlightedAsFunction
{
  NSString *text = @"console.log('hello')";
  NSRange range = [self rangeOf:@"console" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

- (void)testMapHighlightedAsFunction
{
  NSString *text = @"var m = new Map()";
  NSRange range = [self rangeOf:@"Map" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

- (void)testErrorHighlightedAsFunction
{
  NSString *text = @"throw new Error('fail')";
  NSRange range = [self rangeOf:@"Error" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

#pragma mark - Non-builtin Identifiers

- (void)testRegularIdentifierNotHighlighted
{
  // myVariable is not a built-in and not followed by ( so it stays standard
  NSString *text = @"var myVariable = 5";
  NSRange range = [self rangeOf:@"myVariable" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeStandardContent);
}

- (void)testUserFunctionHighlightedOnlyWithParens
{
  // myFunc( should match function name regex
  NSString *text = @"myFunc()";
  NSRange range = [self rangeOf:@"myFunc" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeFunction);
}

#pragma mark - Keywords

- (void)testKeywordHighlighted
{
  NSString *text = @"var x = 5";
  NSRange range = [self rangeOf:@"var" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeKeyword);
}

- (void)testFunctionKeywordHighlighted
{
  NSString *text = @"function foo() {}";
  NSRange range = [self rangeOf:@"function" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeKeyword);
}

#pragma mark - Comments Override

- (void)testCommentOverridesBuiltinGlobal
{
  // Comments should take priority over everything
  NSString *text = @"// Promise.resolve()";
  NSRange range = [self rangeOf:@"Promise" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeComment);
}

- (void)testCommentOverridesKeyword
{
  NSString *text = @"// var x = 5";
  NSRange range = [self rangeOf:@"var" inText:text];
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:range.location inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeComment);
}

#pragma mark - Mixed Scenarios

- (void)testPromiseChainHighlighting
{
  // In a real Promise chain, Promise should be builtin-global-colored
  NSString *text = @"Promise.resolve().then(function() {})";
  NSRange promiseRange = [self rangeOf:@"Promise" inText:text];
  DECodeEditorSyntaxTokenSemanticType promiseType = [self semanticTypeAtOffset:promiseRange.location inText:text];
  XCTAssertEqual(promiseType, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);

  // 'then' is followed by ( so it should also get function highlighting
  NSRange thenRange = [self rangeOf:@"then" inText:text];
  DECodeEditorSyntaxTokenSemanticType thenType = [self semanticTypeAtOffset:thenRange.location inText:text];
  XCTAssertEqual(thenType, DECodeEditorSyntaxTokenSemanticTypeFunction);
}

- (void)testBuiltinGlobalStandaloneOnLine
{
  // Just the identifier by itself, no dot access, no parens
  NSString *text = @"Promise";
  DECodeEditorSyntaxTokenSemanticType type = [self semanticTypeAtOffset:0 inText:text];
  XCTAssertEqual(type, DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal);
}

@end
