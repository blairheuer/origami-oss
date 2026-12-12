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

#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DDefines.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface TextGenericPatch : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)newPatchText:(NSString *)text startsWith:(NSString *)param withTest:(XCTestCase *)test;

+ (instancetype)newPatchText:(NSString *)text endsWith:(NSString *)param withTest:(XCTestCase *)test;

// Each call on this method steps the engine.
- (nullable DEValue *)getResult;

- (instancetype)initWithTest:(XCTestCase *)test
                   prototype:(NSString *)prototype
                        text:(NSString *)text
                    andParam:(NSString *)param NS_DESIGNATED_INITIALIZER;

@end

@implementation TextGenericPatch {
  __weak XCTestCase *_test;
  DETestEditor *_testEditor;
  DEPatchInstance *_patch;
}

+ (instancetype)newPatchText:(NSString *)text startsWith:(NSString *)param withTest:(XCTestCase *)test
{
  return [[self.class alloc] initWithTest:test prototype:@"builtin.textPrefix" text:text andParam:param];
}

+ (instancetype)newPatchText:(NSString *)text endsWith:(NSString *)param withTest:(XCTestCase *)test
{
  return [[self.class alloc] initWithTest:test prototype:@"builtin.textSuffix" text:text andParam:param];
}

- (instancetype)initWithTest:(XCTestCase *)test
                   prototype:(NSString *)prototype
                        text:(NSString *)text
                    andParam:(NSString *)param
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _test = test;

  const ID patchID = DEIdentifierCreate();
  DTComposition c =
    DTComposition().child(DTBuiltinPatch(Type::STRING, "Test", diamond::fromNSString(prototype), patchID)
                            .inputByIndex(0, [DEValue valueWithString:text].engineValue)
                            .inputByIndex(1, [DEValue valueWithString:param].engineValue));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c settings:{.stepFirstFrame = NO} test:test error:&error];
  if (error) {
    return nil;
  }

  _patch = [_testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:patchID];

  return self;
}

- (nullable DEValue *)getResult
{
  const DEIdentifier patchOutputPortID = _patch.outputs.firstObject.identifier;
  [_testEditor evaluateAndWaitEditorUpdate:_test]; // step a frame
  return [_testEditor.modelController.portValuesManager
    readValueForPortIgnoringDefaultsComponentsAndAttributes:patchOutputPortID];
}

@end

@interface TextPrefixSuffixTests : XCTestCase
@end

@implementation TextPrefixSuffixTests

- (void)testStartsWithSimpleText
{
  DEValue *expected = [DEValue valueWithBool:YES];

  auto *startWithTest = [TextGenericPatch newPatchText:@"Saturday night plans" startsWith:@"Sat" withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testStartsSameText
{
  DEValue *expected = [DEValue valueWithBool:YES];

  auto *startWithTest = [TextGenericPatch newPatchText:@"Saturday night plans"
                                            startsWith:@"Saturday night plans"
                                              withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testDoesNotStartWithSimpleText
{
  DEValue *expected = [DEValue valueWithBool:NO];

  auto *startWithTest = [TextGenericPatch newPatchText:@"Saturday night plans" startsWith:@"sat" withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testStartsWithEmptyText
{
  DEValue *expected = [DEValue valueWithBool:NO];

  auto *startWithTest = [TextGenericPatch newPatchText:@"" startsWith:@"" withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testStartsWithDiactritics
{
  DEValue *expected = [DEValue valueWithBool:YES];

  auto *startWithTest = [TextGenericPatch newPatchText:@"Ĺo͂řȩm̅" startsWith:@"Ĺo͂ř" withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testStartsWithEmojis
{
  DEValue *expected = [DEValue valueWithBool:YES];

  // We have a list of 3 emojis: man feeding baby + baby bottle + man feeding baby
  NSString *text = @"\U0001F468\u200D\U0001F37C\U0001F37C\U0001F468\u200D\U0001F37C";
  // man feeding baby
  NSString *param = @"\U0001F468\u200D\U0001F37C";

  auto *startWithTest = [TextGenericPatch newPatchText:text startsWith:param withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testStartsWithTextAndEmoji
{
  DEValue *expected = [DEValue valueWithBool:YES];

  // Mexico's Flag + México
  NSString *text = @"\U0001F1F2\U0001F1FD M\u00E9xico";
  // Mexico's Flag
  NSString *param = @"\U0001F1F2\U0001F1FD";
  auto *startWithTest = [TextGenericPatch newPatchText:text startsWith:param withTest:self];
  XCTAssertNotNil(startWithTest);
  DEValue *result = [startWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testEndsWithSimpleText
{
  DEValue *expected = [DEValue valueWithBool:YES];

  auto *endWithTest = [TextGenericPatch newPatchText:@"Cats are the best" endsWith:@"best" withTest:self];
  XCTAssertNotNil(endWithTest);
  DEValue *result = [endWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testEndsSameText
{
  DEValue *expected = [DEValue valueWithBool:YES];

  auto *endWithTest = [TextGenericPatch newPatchText:@"Cats are the best" endsWith:@"Cats are the best" withTest:self];
  XCTAssertNotNil(endWithTest);
  DEValue *result = [endWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testDoesNotEndWithSimpleText
{
  DEValue *expected = [DEValue valueWithBool:NO];

  auto *endWithTest = [TextGenericPatch newPatchText:@"Is this a question" endsWith:@"?" withTest:self];
  XCTAssertNotNil(endWithTest);
  DEValue *result = [endWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testEndsWithEmptyText
{
  DEValue *expected = [DEValue valueWithBool:NO];

  auto *endWithTest = [TextGenericPatch newPatchText:@"" endsWith:@"" withTest:self];
  XCTAssertNotNil(endWithTest);
  DEValue *result = [endWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testEndsWithEmojis
{
  DEValue *expected = [DEValue valueWithBool:YES];

  // We have a list of 3 emojis: man feeding baby + baby bottle + man feeding baby
  NSString *text = @"\U0001F468\u200D\U0001F37C\U0001F37C\U0001F468\u200D\U0001F37C";
  // baby bottle + man feeding baby
  NSString *param = @"\U0001F37C\U0001F468\u200D\U0001F37C";

  auto *endWithTest = [TextGenericPatch newPatchText:text endsWith:param withTest:self];
  XCTAssertNotNil(endWithTest);
  DEValue *result = [endWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

- (void)testEndsWithTextAndEmoji
{
  DEValue *expected = [DEValue valueWithBool:YES];

  // Mexico's Flag + México
  NSString *text = @"\U0001F1F2\U0001F1FD M\u00E9xico";
  // The explicit diacritic or the unicode flavor should be equivalent.
  auto *endWithTest = [TextGenericPatch newPatchText:text endsWith:@"México" withTest:self];
  XCTAssertNotNil(endWithTest);
  DEValue *result = [endWithTest getResult];
  XCTAssertEqualObjects(result, expected);
}

@end

NS_ASSUME_NONNULL_END
