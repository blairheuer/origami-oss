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

using namespace diamond::engine;

@interface TextSplitTest : NSObject

- (instancetype)initWithTest:(XCTestCase *)test text:(NSString *)text andToken:(NSString *)token;

// Each call on this method steps the engine.
- (NSArray<DEValue *> *)getResults;

@end

@implementation TextSplitTest {
  XCTestCase *_test;
  DETestEditor *_testEditor;
  DEPatchInstance *_patch;
}

- (instancetype)initWithTest:(XCTestCase *)test text:(NSString *)text andToken:(NSString *)token
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _test = test;

  const ID textSplitID = DEIdentifierCreate();
  DTComposition c =
    DTComposition().child(DTBuiltinPatch(Type::STRING, "SplitText", "builtin.textSplitByToken", textSplitID)
                            .inputByIndex(0, [DEValue valueWithString:text].engineValue)
                            .inputByIndex(1, [DEValue valueWithString:token].engineValue));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c settings:{.stepFirstFrame = NO} test:test error:&error];
  if (error) {
    return nil;
  }

  _patch = [_testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:textSplitID];

  return self;
}

- (NSArray<DEValue *> *)getResults
{
  const DEIdentifier textSplitOutputPortID = _patch.outputs.firstObject.identifier;
  [_testEditor.editor setVisibleLoopPorts:[NSSet setWithObjects:@(textSplitOutputPortID), nil]];

  [_testEditor evaluateAndWaitEditorUpdate:_test]; // step a frame
  const auto results = _testEditor.modelController.fullLoopValues;
  const auto resultsForPort = [results objectForKey:@(textSplitOutputPortID)];
  if (resultsForPort.count == 0) {
    // This could happen because the result is not a loop which totally can happen for this patch.
    // If that's the case we try to get the value directly from the portsValueManager.
    auto singleValue = [_testEditor.modelController.portValuesManager
      readValueForPortIgnoringDefaultsComponentsAndAttributes:textSplitOutputPortID];
    if (singleValue) {
      return @[ singleValue ];
    }
  }

  return resultsForPort;
}

@end

@interface TextSplitTests : XCTestCase
@end

@implementation TextSplitTests

- (void)testBasicSplit
{
  NSArray<DEValue *> *const expected =
    @[ [DEValue valueWithString:@"a"], [DEValue valueWithString:@"b"], [DEValue valueWithString:@"c"] ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"a-b-c" andToken:@"-"];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitEmptyMiddle
{
  NSArray<DEValue *> *const expected =
    @[ [DEValue valueWithString:@"a"], [DEValue valueWithString:@""], [DEValue valueWithString:@"c"] ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"a--c" andToken:@"-"];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitEmptyEntriesBothSides
{
  NSArray<DEValue *> *const expected =
    @[ [DEValue valueWithString:@""], [DEValue valueWithString:@"b"], [DEValue valueWithString:@""] ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"-b-" andToken:@"-"];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitMultipleEmptyEntries
{
  NSArray<DEValue *> *const expected = @[
    [DEValue valueWithString:@""],
    [DEValue valueWithString:@""],
    [DEValue valueWithString:@"c"],
    [DEValue valueWithString:@""],
    [DEValue valueWithString:@""]
  ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"--c--" andToken:@"-"];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitWithNoTokenMatch
{
  NSArray<DEValue *> *const expected = @[ [DEValue valueWithString:@"a"] ];
  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"a" andToken:@"-"];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitEmptyString
{
  NSArray<DEValue *> *const expected = @[ [DEValue valueWithString:@""] ];
  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"" andToken:@"-"];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitTextWithSingleCharacterToken
{
  NSArray<DEValue *> *const expected = @[
    [DEValue valueWithString:@"ant"],
    [DEValue valueWithString:@"bison"],
    [DEValue valueWithString:@"camel"],
    [DEValue valueWithString:@"duck"],
    [DEValue valueWithString:@"elephant"]
  ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self
                                                                text:@"ant,bison,camel,duck,elephant"
                                                            andToken:@","];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)splitTextWithStringToken
{
  NSArray<DEValue *> *const expected = @[
    [DEValue valueWithString:@"uno"],
    [DEValue valueWithString:@"dos"],
    [DEValue valueWithString:@"tres"],
    [DEValue valueWithString:@"cuatro"]
  ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self
                                                                text:@"uno xyz dos xyz tres xyz cuatro"
                                                            andToken:@" xyz "];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitEmojiGood
{
  // Splits a list of "normal" emojis with one of them matching as a token:
  const std::string fullList = "\U0001F337\U0001F381\U0001F4A9\U0001F61C\U0001F44D\U0001F3F3\uFE0F\u200D\U0001F308";
  const std::string firstPart = "\U0001F337\U0001F381";
  const std::string secondPart = "\U0001F61C\U0001F44D\U0001F3F3\uFE0F\u200D\U0001F308";
  const std::string token = "\U0001F4A9";

  NSArray<DEValue *> *const expected = @[
    [DEValue valueWithString:diamond::toNSString(firstPart)],
    [DEValue valueWithString:diamond::toNSString(secondPart)]
  ];
  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self
                                                                text:diamond::toNSString(fullList)
                                                            andToken:diamond::toNSString(token)];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitEmojiBad
{
  // Splits a list of "complex" emojis with one of them matching as a token:
  // We have a list of 3 emojis: man feeding baby + baby bottle + man feeding baby
  // However 'man feeding baby' is a complex emoji in the sense that is built around the man emoji + baby bottle
  // When splitting this We get then ['man',,'man'] Where we should get ['man feeding baby','man feeding baby']
  // This test is based on the first (and IMO wrong) expectation. As it's the way Origami currently works.

  const std::string fullList = "\U0001F468\u200D\U0001F37C\U0001F37C\U0001F468\u200D\U0001F37C";
  const std::string splitText = "\U0001F468\u200D";
  const std::string token = "\U0001F37C";

  NSArray<DEValue *> *const expected = @[
    [DEValue valueWithString:diamond::toNSString(splitText)],
    [DEValue valueWithString:@""],
    [DEValue valueWithString:diamond::toNSString(splitText)],
    [DEValue valueWithString:@""]
  ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self
                                                                text:diamond::toNSString(fullList)
                                                            andToken:diamond::toNSString(token)];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitTextWithRegexToken
{
  NSArray<DEValue *> *const expected = @[ [DEValue valueWithString:@"3"], [DEValue valueWithString:@"1415926"] ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"3.1415926" andToken:@"."];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

- (void)testSplitTextWithEmptyToken
{
  NSArray<DEValue *> *const expected = @[ [DEValue valueWithString:@"1.9"] ];

  TextSplitTest *splitTextTest = [[TextSplitTest alloc] initWithTest:self text:@"1.9" andToken:@""];
  XCTAssertNotNil(splitTextTest, @"Unexpected splitText Test nil");
  NSArray<DEValue *> *const textSplitResult = [splitTextTest getResults];
  XCTAssertEqualObjects(textSplitResult, expected);
}

@end
